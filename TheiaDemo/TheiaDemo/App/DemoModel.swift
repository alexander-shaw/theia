import Foundation

/// Which Theia screen is shown while no navigation is active.
enum TheiaPage: Equatable {
    case home
    case destinations
    case confirm(String)
    case listening
    case notUnderstood(String)
}

/// Presenter help: the key that walks the simulated person along Theia's route.
/// Theia's spoken left and right are relative to the way the person faces; the arrow keys are screen directions,
/// so the presenter needs this to walk the route without looking at the map.
enum PresenterKeyHint: Equatable {
    case walk(WalkSimulator.Direction)
    case ride(Connection.Kind)
    case none

    var text: String {
        switch self {
        case .walk(.north): return "Press \u{2191} (Up arrow)"
        case .walk(.south): return "Press \u{2193} (Down arrow)"
        case .walk(.west): return "Press \u{2190} (Left arrow)"
        case .walk(.east): return "Press \u{2192} (Right arrow)"
        case .ride(.elevator): return "Press E to ride the elevator"
        case .ride(.stairs): return "Press E to take the stairs"
        case .none: return ""
        }
    }
}

/// A full-screen emergency screen that takes precedence over navigation and the normal pages.
enum EmergencyScreen: Equatable {
    case help
    case fallAlert
    case phone(reason: String)
}

/// Shared state for the whole demo: the building data, the presenter event log, the walking simulator,
/// the simulated beacons and Theia's location estimate.
///
/// This class is the simulation glue: it may read the simulator's true position to produce radio scans
/// (or, in the simple mode used by older tests, beacon readings). Theia's positioning pipeline and
/// estimator only ever receive those scans and readings.
@MainActor
final class DemoModel: ObservableObject {
    let building: Building
    let log: EventLog
    let simulator: WalkSimulator
    let emitter: BeaconEmitter
    let estimator: LocationEstimator
    let speaker: Speaker
    let navigation: NavigationSession
    let matcher: DestinationMatcher
    let keys: KeyRouter
    let fallAlert = FallAlert()
    /// Where the user's settings are kept: on this device only (NFR-04, NFR-10).
    let settingsStore: SettingsStore
    @Published private(set) var settings: UserSettings
    /// The Settings screens, while they are open.
    private var setupFlow: SetupFlow?
    @Published private(set) var setupStep: SetupFlow.Step?
    @Published private(set) var setupDraft: UserSettings = .firstRun
    /// The disclaimer was opened again from Home after it was acknowledged.
    @Published private(set) var reviewingDisclaimer = false
    private var fallTimer: Timer?

    /// Simulated radio environment. nil means the simple proximity mode (beacon IDs only, no signal strengths).
    private(set) var radio: RadioModel?
    /// Theia's positioning pipeline: Kalman filter, distance, trilateration, radio map matching, proximity.
    let positioner: PositionEstimator
    /// Live processing data for the presenter dashboard.
    let monitor: SignalMonitor
    private var rng = SeededGenerator(seed: 484)
    private var scanTimer: Timer?
    private var lastDeliveredKey: String?
    private var pendingKey: String?
    private var pendingCount = 0
    private var unknownScansLeft = 0
    private var reportedUnknownIDs: Set<String> = []

    @Published private(set) var theiaEstimate: LocationEstimate?
    @Published private(set) var theiaStatus: LocationEstimator.Status = .unknown
    @Published private(set) var activeBeaconIDs: Set<String> = []
    @Published var page: TheiaPage = .home
    @Published private(set) var navState: NavigationSession.State = .idle
    @Published private(set) var lastSpoken: String = ""
    /// When Theia last started a spoken line. Hands-free listening ignores anything heard after this,
    /// so Theia's own voice ("say I'm okay") can never answer the fall alert.
    private(set) var lastSpokenAt = Date.distantPast
    @Published private(set) var navInstruction: String?
    @Published private(set) var navRouteCells: [GridPoint] = []
    @Published private(set) var navObstacle: Obstacle?
    @Published private(set) var navProgress: NavigationSession.Progress?
    @Published private(set) var emergency: EmergencyScreen?
    @Published private(set) var fallSecondsLeft: Int = FallAlert.duration
    @Published private(set) var radioNoise: Double = 0
    /// Presenter only (uses the true position): the next key along Theia's route.
    @Published private(set) var keyHint: PresenterKeyHint = .none

    /// A changed location must be heard on this many scans in a row before Theia acts on it (noisy radio only).
    static let confirmScans = 2
    /// Scans that include the injected unknown beacon (about three seconds at five scans a second).
    static let unknownBeaconScans = 15

    init(
        building: Building,
        log: EventLog = EventLog(),
        speaker: Speaker = RecordingSpeaker(),
        radioProfile: RadioProfile? = nil,
        settingsStore: SettingsStore = InMemorySettingsStore(.configured)
    ) {
        self.building = building
        self.settingsStore = settingsStore
        self.settings = settingsStore.load() ?? .firstRun
        self.log = log
        self.speaker = speaker
        self.navigation = NavigationSession(building: building)
        self.matcher = DestinationMatcher(building: building)
        self.keys = KeyRouter()
        self.simulator = WalkSimulator(building: building, log: log)
        self.emitter = BeaconEmitter(building: building)
        self.estimator = LocationEstimator(building: building)
        let profile = radioProfile ?? .standard
        self.radio = radioProfile.map { RadioModel(building: building, profile: $0) }
        self.positioner = PositionEstimator(building: building, profile: profile)
        self.monitor = SignalMonitor(metersPerCell: profile.metersPerCell)
        self.radioNoise = radioProfile?.noiseSigma ?? 0
        navigation.usesFinePosition = radioProfile != nil
        navigation.units = settings.units
        speaker.setLanguage(settings.language.rawValue)
        navigation.fineSmoothing = (radioProfile?.noiseSigma ?? 0) > 0 ? 3 : 1
        // The closure is created in this main-actor initializer, so it runs on the main actor.
        simulator.onStep = { [weak self] point in
            self?.handleStep(point)
        }
        // Theia learns its starting location from the first reading.
        handleStep(simulator.position)
    }

    static func live() -> DemoModel {
        do {
            let building = try BuildingLoader.load()
            let store = DeviceSettingsStore()
            // Launch with -resetSettings to start from a fresh install (first-run screens).
            if ProcessInfo.processInfo.arguments.contains("-resetSettings") { store.erase() }
            let model = DemoModel(
                building: building,
                speaker: SystemSpeaker(),
                radioProfile: .standard,
                settingsStore: store
            )
            model.keys.onKey = { [weak model] key in model?.handleKey(key) }
            model.keys.start()
            model.startScanning()
            model.log.record(
                .system,
                "Loaded \(building.name): \(building.destinations.count) destinations, \(building.beacons.count) beacons"
            )
            // Unit tests run inside this app; speaking the disclaimer there would only slow them down.
            if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
                model.announceDisclaimerIfNeeded()
            }
            return model
        } catch {
            fatalError("building.json missing or invalid: \(error)")
        }
    }

    // MARK: Settings

    /// Changes the settings, saves them on this device and applies them straight away.
    func updateSettings(_ change: (inout UserSettings) -> Void) {
        var next = settings
        change(&next)
        guard next != settings else { return }
        settings = next
        settingsStore.save(next)
        navigation.units = next.units
        speaker.setLanguage(next.language.rawValue)
    }

    // MARK: Disclaimer

    /// The disclaimer screen is shown on first launch until acknowledged, and whenever it is reopened.
    var showsDisclaimer: Bool {
        !settings.disclaimerAccepted || reviewingDisclaimer
    }

    /// Reads the disclaimer aloud on first launch.
    func announceDisclaimerIfNeeded() {
        guard !settings.disclaimerAccepted else { return }
        log.record(.system, "First launch: showing the privacy and safety disclaimer")
        say(Disclaimer.spoken)
    }

    /// Opens the disclaimer again (Home > Privacy and safety).
    func showDisclaimer() {
        log.record(.user, "Privacy and safety pressed")
        reviewingDisclaimer = true
        say(Disclaimer.spoken)
    }

    func acceptDisclaimer() {
        log.record(.user, "I understand pressed")
        reviewingDisclaimer = false
        updateSettings { $0.disclaimerAccepted = true }
        say(NavigationSession.idleText)
    }

    /// Presenter control: show the first-launch disclaimer again, as on a fresh install.
    func resetDisclaimer() {
        log.record(.system, "Presenter reset: first-launch disclaimer")
        if navState != .idle { perform(navigation.stop()) }
        setupFlow = nil
        performSetup([])
        page = .home
        updateSettings { $0.disclaimerAccepted = false }
        announceDisclaimerIfNeeded()
    }

    // MARK: Settings: language, distances and emergency contact

    /// Opens Settings at the review of the saved settings.
    func openSettings() {
        log.record(.user, "Settings opened")
        let flow = SetupFlow(settings: settings)
        setupFlow = flow
        performSetup([.speak(flow.prompt)])
    }

    func setupLanguage(_ language: AppLanguage) {
        log.record(.user, "Language: \(language.label)")
        performSetup(setupFlow?.chooseLanguage(language) ?? [])
    }

    func setupUnits(_ units: DistanceUnit) {
        log.record(.user, "Units: \(units.label)")
        performSetup(setupFlow?.chooseUnits(units) ?? [])
    }

    func setupContact(name: String, phone: String) {
        log.record(.user, "Save contact pressed")
        performSetup(setupFlow?.saveContact(name: name, phone: phone) ?? [])
    }

    func setupClearContact() {
        log.record(.user, "Remove contact pressed")
        performSetup(setupFlow?.clearContact() ?? [])
    }

    func setupEdit(_ step: SetupFlow.Step) {
        log.record(.user, "Change setting pressed")
        performSetup(setupFlow?.edit(step) ?? [])
    }

    /// Saves the reviewed settings on this device and closes Settings.
    func setupSave() {
        guard let result = setupFlow?.finish() else { return }
        log.record(.user, "Save settings pressed")
        updateSettings { $0 = result }
        setupFlow = nil
        performSetup([.log("Settings saved on this device"), .speak("Settings saved on this device. \(NavigationSession.idleText)")])
    }

    /// Closes Settings without saving.
    func setupCancel() {
        guard setupFlow != nil else { return }
        log.record(.user, "Close settings pressed")
        setupFlow = nil
        performSetup([.speak("Settings unchanged.")])
    }

    /// Repeats the current Settings prompt.
    func repeatSetupPrompt() {
        guard let flow = setupFlow else { return }
        say(flow.prompt)
    }

    private func performSetup(_ outputs: [NavigationSession.Output]) {
        perform(outputs)
        let step = setupFlow?.step
        if setupStep != step { setupStep = step }
        if let draft = setupFlow?.draft, draft != setupDraft { setupDraft = draft }
    }

    // MARK: Simulation controls

    /// Presenter keyboard shortcuts.
    func handleKey(_ key: DemoKey) {
        // While the person types a room name, letters belong to the text field.
        guard page != .listening else { return }
        switch key {
        case .walk(let direction):
            simulator.move(direction)
        case .fall:
            simulateFall()
        case .toggleSignal:
            setSignal(available: !emitter.signalAvailable)
        case .repeatInstruction:
            repeatInstruction()
        case .ride:
            simulator.ride()
        }
    }

    func handleStep(_ point: GridPoint) {
        if radio != nil {
            scanNow()
        } else {
            deliver(emitter.read(at: point))
        }
        updateKeyHint()
    }

    /// Simulation glue for the presenter: compares the true position with Theia's route.
    /// On the route, the hint is the next cell of the route; off it, the next cell of the shortest way back.
    func updateKeyHint() {
        let hint = computeKeyHint()
        if hint != keyHint { keyHint = hint }
    }

    private func computeKeyHint() -> PresenterKeyHint {
        guard navState.isNavigating, let route = navigation.route, let start = route.points.first,
              let destinationID = navDestinationID else { return .none }
        let here = simulator.position
        let cells = [start] + route.cells
        var next: GridPoint?
        if let index = cells.lastIndex(of: here), index + 1 < cells.count {
            next = cells[index + 1]
        } else {
            next = simulator.demoPath(to: destinationID).first
        }
        guard let next else { return .none }
        if let ride = building.transitionTarget(from: here), ride.to == next {
            return .ride(ride.kind)
        }
        let delta = GridPoint(x: next.x - here.x, y: next.y - here.y)
        if let direction = WalkSimulator.Direction.allCases.first(where: { $0.delta == delta }) {
            return .walk(direction)
        }
        return .none
    }

    func injectUnknownBeacon() {
        if radio != nil {
            log.record(.system, "Unknown beacon B99 injected into the radio scans")
            unknownScansLeft = Self.unknownBeaconScans
            reportedUnknownIDs = []
            scanNow()
        } else {
            deliver(emitter.unknownBeaconReading())
        }
    }

    /// True when the demo runs the full radio pipeline rather than the simple proximity mode.
    var usesRadio: Bool { radio != nil }

    /// Presenter control: how noisy the simulated signal strengths are, in dB.
    func setRadioNoise(_ sigma: Double) {
        guard radio != nil else { return }
        radio?.profile.noiseSigma = sigma
        radioNoise = sigma
        navigation.fineSmoothing = sigma > 0 ? 3 : 1
        log.record(.system, String(format: "Radio noise set to %.0f dB", sigma))
    }

    /// Scans continuously, like a phone ranging beacons, five times a second by default.
    func startScanning(interval: TimeInterval = 0.2) {
        guard radio != nil, scanTimer == nil else { return }
        scanTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] firedTimer in
            guard let self else {
                firedTimer.invalidate()
                return
            }
            Task { @MainActor in
                self.scanNow()
            }
        }
    }

    func stopScanning() {
        scanTimer?.invalidate()
        scanTimer = nil
    }

    /// One radio scan. The simulation side produces signal strengths at the true position (glue);
    /// Theia's pipeline turns them into a position fix and a beacon reading. Tests call this directly.
    func scanNow() {
        guard let radio else { return }
        let truth = simulator.position
        var scan: BeaconScan?
        if emitter.signalAvailable {
            var samples = radio.scan(at: truth, using: &rng).samples
            if unknownScansLeft > 0 {
                unknownScansLeft -= 1
                samples.insert(BeaconSample(beaconID: "B99", rssi: -55), at: 0)
            }
            scan = BeaconScan(samples: samples)
        }
        let result = positioner.process(scan)
        monitor.record(
            fix: result.fix,
            truth: truth,
            millis: positioner.lastProcessingMillis,
            heard: scan?.samples.count ?? 0,
            signalAvailable: scan != nil
        )
        for id in result.fix?.unknownIDs ?? [] where !reportedUnknownIDs.contains(id) {
            reportedUnknownIDs.insert(id)
            log.record(.location, "Unknown beacon \(id) ignored. Location unchanged.")
        }
        deliverScanReading(result.reading)
        if navState.isNavigating, let fix = result.fix {
            perform(navigation.positionUpdated(fix.cell))
        }
    }

    /// What Theia acts on from a reading: the primary beacon, or none, or unavailable.
    private static func key(for reading: BeaconReading) -> String {
        switch reading {
        case .unavailable: return "unavailable"
        case .none: return "none"
        case .beacons(let ids): return ids.first.map { "beacon:\($0)" } ?? "none"
        }
    }

    /// Passes a scan's reading on only when what Theia would act on changes. With a noisy radio a change
    /// must hold for `confirmScans` scans in a row, so one noisy scan cannot move Theia's location.
    private func deliverScanReading(_ reading: BeaconReading) {
        let key = Self.key(for: reading)
        if key == lastDeliveredKey {
            pendingKey = nil
            pendingCount = 0
            updateActiveBeacons(reading)
            return
        }
        let noisy = (radio?.profile.noiseSigma ?? 0) > 0
        if noisy, lastDeliveredKey != nil, key != "unavailable" {
            if key == pendingKey {
                pendingCount += 1
            } else {
                pendingKey = key
                pendingCount = 1
            }
            guard pendingCount >= Self.confirmScans else { return }
        }
        pendingKey = nil
        pendingCount = 0
        lastDeliveredKey = key
        deliver(reading)
    }

    private func updateActiveBeacons(_ reading: BeaconReading) {
        let ids: Set<String>
        if case .beacons(let list) = reading { ids = Set(list) } else { ids = [] }
        if ids != activeBeaconIDs { activeBeaconIDs = ids }
    }

    func setSignal(available: Bool) {
        emitter.signalAvailable = available
        log.record(.system, available ? "Signal restored" : "Signal loss simulated")
        handleStep(simulator.position)
    }

    // MARK: Navigation and speech

    func startNavigation(to destinationID: String) {
        let name = building.location(destinationID)?.name ?? destinationID
        log.record(.user, "Start navigation to \(name)")
        perform(navigation.start(
            destinationID: destinationID,
            estimate: estimator.estimate,
            hasValidLocation: estimator.hasValidLocation
        ))
    }

    // MARK: Voice destination

    func beginListening() {
        log.record(.user, "Speak destination pressed")
        speaker.stopSpeaking()
        page = .listening
    }

    /// Handles what the person said (or typed as simulated voice) on the listening screen.
    func handleSpokenText(_ text: String) {
        let heard = text.trimmingCharacters(in: .whitespacesAndNewlines)
        log.record(.user, heard.isEmpty ? "Heard nothing" : "Heard: \"\(redacted(heard))\"")
        switch matcher.match(heard) {
        case .destination(let id):
            let name = building.location(id)?.name ?? id
            page = .confirm(id)
            say("You said \(name). Is this the room you want?")
        case .command(.repeatLast):
            say(NavigationSession.idleText)
        case .command(.stop):
            page = .home
            say("Cancelled.")
        case .command(.emergency):
            log.record(.user, "Emergency requested by voice")
            page = .home
            openEmergencyHelp()
        case .command(.whereAmI):
            page = .home
            sayWhereAmI()
        case .ambiguous(let ids):
            let names = ids.map { building.location($0)?.name ?? $0 }
            page = .notUnderstood(heard)
            say("I heard more than one room: \(names.joined(separator: " or ")). Please try again.")
        case .noMatch:
            page = .notUnderstood(heard)
            say("I didn't catch that. Please try again, or browse the room list.")
        }
    }

    /// Voice commands while navigating, from the Mac microphone or simulated voice buttons.
    func handleNavigationVoice(_ text: String) {
        let heard = text.trimmingCharacters(in: .whitespacesAndNewlines)
        log.record(.user, heard.isEmpty ? "Heard nothing" : "Voice command: \"\(redacted(heard))\"")
        switch matcher.match(heard) {
        case .command(.repeatLast):
            repeatInstruction()
        case .command(.stop):
            stopNavigation()
        case .command(.emergency):
            openEmergencyHelp()
        case .command(.whereAmI):
            sayWhereAmI()
        case .destination(let id):
            let name = building.location(id)?.name ?? id
            say("Changing destination to \(name).")
            startNavigation(to: id)
        case .ambiguous, .noMatch:
            say("Say where am I, repeat, stop, or emergency.")
        }
    }

    /// Tells the person where Theia thinks they are, and the next direction when navigating.
    func sayWhereAmI() {
        let place = theiaEstimate?.description ?? "an unknown place"
        let floor = theiaEstimate.flatMap { building.floor(at: $0.point) }.map { ", on \($0.name)" } ?? ""
        var text = theiaStatus == .lost ? "Your location is not known right now." : "You are near \(place)\(floor)."
        if navState.isNavigating, let instruction = navInstruction {
            if let progress = navProgress, progress.turn == .left || progress.turn == .right, progress.stepsToTurn > 0 {
                let steps = navigation.units.phrase(steps: progress.stepsToTurn)
                text += " Turn \(progress.turn.rawValue) in \(steps)."
            } else {
                text += " \(instruction)"
            }
        }
        say(text)
    }

    func confirmDestination(_ id: String) {
        let name = building.location(id)?.name ?? id
        log.record(.user, "Confirmed \(name)")
        page = .home
        startNavigation(to: id)
    }

    func stopNavigation() {
        log.record(.user, "Stop navigation pressed")
        perform(navigation.stop())
    }

    /// Returns to the idle state silently (after arrival or a failed route).
    func finishNavigation() {
        navigation.reset()
        page = .home
        refreshNavigation()
    }

    func repeatInstruction() {
        log.record(.user, "Repeat pressed")
        perform(navigation.repeatInstruction())
    }

    /// Asks Theia to look for a location again after signal loss. Re-reads the beacons (simulation glue).
    func findLocation() {
        log.record(.user, "Find location pressed")
        say(NavigationSession.searchingText)
        handleStep(simulator.position)
    }

    // MARK: Emergency help and fall alert

    func openEmergencyHelp() {
        log.record(.user, "Emergency help pressed")
        emergency = .help
        say("Emergency help. Call for help, or go back.")
    }

    func callForHelp() {
        log.record(.user, "Call for help pressed")
        var reason = "Call for help pressed"
        if case .counting = fallAlert.state {
            perform(fallAlert.callNow())
            if case .escalated(let fallReason) = fallAlert.state { reason = fallReason }
        } else {
            perform([
                .log("Emergency handoff: Call for help pressed"),
                .speak(FallAlert.handoffText),
            ])
        }
        if settings.contact != nil {
            log.record(.emergency, "Opening Phone with the saved emergency contact (simulated, no call placed)")
        } else {
            log.record(.emergency, "Opening Phone with no emergency contact (simulated, no call placed)")
        }
        stopFallTimer()
        emergency = .phone(reason: reason)
    }

    func closeEmergency() {
        // FR-14: only "I'm okay" cancels a fall alert. Going back from Emergency help during the
        // countdown returns to the alert with the countdown still running.
        if emergency == .help, case .counting(let remaining) = fallAlert.state {
            log.record(.user, "Back pressed: returning to the fall alert")
            emergency = .fallAlert
            say("The fall alert is still active. Opening the phone in \(remaining) seconds unless you say I'm okay.")
            return
        }
        if case .phone = emergency {
            log.record(.user, "Close Phone (simulated)")
        } else {
            log.record(.user, "Back pressed")
        }
        stopFallTimer()
        fallAlert.reset()
        emergency = nil
    }

    /// Presenter trigger: there is no real fall detection (see ASSUMPTIONS.md).
    func simulateFall() {
        log.record(.system, "Fall simulated by presenter")
        if simulator.isAutoWalking { simulator.pause() }
        let outputs = fallAlert.trigger()
        guard !outputs.isEmpty else { return }
        perform(outputs)
        fallSecondsLeft = FallAlert.duration
        emergency = .fallAlert
        fallTimer?.invalidate()
        fallTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] firedTimer in
            guard let self else {
                firedTimer.invalidate()
                return
            }
            Task { @MainActor in
                self.advanceFallCountdown()
            }
        }
    }

    /// One second of the fall countdown. Tests call this directly instead of waiting on the timer.
    func advanceFallCountdown() {
        perform(fallAlert.tick())
        switch fallAlert.state {
        case .counting(let remaining):
            fallSecondsLeft = remaining
        case .escalated(let reason):
            fallSecondsLeft = 0
            stopFallTimer()
            emergency = .phone(reason: reason)
        case .idle, .cancelled:
            break
        }
    }

    /// A spoken reply on the fall alert. Only a plain "I'm okay" cancels; anything about help calls for help.
    func handleFallAlertVoice(_ text: String) {
        guard emergency == .fallAlert, case .counting = fallAlert.state else { return }
        let heard = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !heard.isEmpty else { return }
        log.record(.user, "Fall alert voice: \"\(redacted(heard))\"")
        switch DestinationMatcher.fallAlertReply(heard) {
        case .okay:
            imOkay()
        case .callForHelp:
            callForHelp()
        case .unclear:
            say("Say I'm okay, or call for help. Opening the phone in \(fallSecondsLeft) seconds.")
        }
    }

    func imOkay() {
        log.record(.user, "I'm okay pressed")
        perform(fallAlert.imOkay())
        stopFallTimer()
        fallAlert.reset()
        emergency = nil
    }

    private func stopFallTimer() {
        fallTimer?.invalidate()
        fallTimer = nil
    }

    /// Speaks a line for screens that only announce something.
    func say(_ text: String) {
        perform([.speak(text)])
    }

    func perform(_ outputs: [NavigationSession.Output]) {
        for output in outputs {
            switch output {
            case .speak(let text):
                speaker.speak(text)
                lastSpoken = text
                lastSpokenAt = Date()
                log.record(.speech, "Theia says: \(redacted(text))")
            case .log(let text):
                log.record(.navigation, redacted(text))
            }
        }
        refreshNavigation()
    }

    /// The presenter's event log never shows the emergency contact's name or number (data minimization,
    /// NFR-10), even when Theia speaks the name aloud.
    private func redacted(_ text: String) -> String {
        var result = text
        for contact in [settings.contact, setupFlow?.draft.contact].compactMap({ $0 }) {
            for value in [contact.name, contact.phone] where !value.isEmpty {
                result = result.replacingOccurrences(of: value, with: "[emergency contact]")
            }
        }
        return result
    }

    /// Assigns only changed values, so unchanged state does not redraw the screens.
    private func refreshNavigation() {
        if navState != navigation.state { navState = navigation.state }
        let instruction = navigation.currentInstruction?.text
        if navInstruction != instruction { navInstruction = instruction }
        let cells = navigation.remainingCells
        if navRouteCells != cells { navRouteCells = cells }
        let obstacle = navigation.activeObstacle
        if navObstacle != obstacle { navObstacle = obstacle }
        let progress = navigation.progress
        if navProgress != progress { navProgress = progress }
        updateKeyHint()
    }

    /// The destination of the current navigation, if there is one.
    var navDestinationID: String? {
        switch navState {
        case .findingLocation(let id), .navigating(let id), .arrived(let id), .locationLost(let id):
            return id
        case .idle, .failed:
            return nil
        }
    }

    var navDestinationName: String {
        guard let id = navDestinationID else { return "" }
        return building.location(id)?.name ?? id
    }

    // MARK: Delivering readings to Theia

    private func deliver(_ reading: BeaconReading) {
        switch reading {
        case .beacons(let ids):
            log.record(.beacon, "Beacons in range: \(ids.joined(separator: ", "))")
        case .none:
            log.record(.beacon, "No beacon in range")
        case .unavailable:
            log.record(.beacon, "Beacon signal unavailable")
        }
        updateActiveBeacons(reading)

        let update = estimator.process(reading)
        switch update {
        case .moved(let estimate):
            log.record(.location, "Theia location: \(estimate.description) (\(estimate.beaconID))")
            perform(navigation.locationChanged(estimate))
        case .unrecognized(let id):
            log.record(.location, "Unknown beacon \(id) ignored. Location unchanged.")
        case .signalLost:
            log.record(.location, "Location unavailable")
            perform(navigation.signalLost())
            if simulator.isAutoWalking {
                simulator.pause()
                log.record(.system, "Simulated person stops walking")
            }
        case .signalRestored:
            log.record(.location, "Location signal restored")
            perform(navigation.signalRestored(
                estimate: estimator.estimate,
                hasValidLocation: estimator.hasValidLocation
            ))
        case .betweenBeacons:
            log.record(.location, "Between beacons; keeping last location")
        case .unchanged:
            break
        }

        if theiaEstimate != estimator.estimate { theiaEstimate = estimator.estimate }
        if theiaStatus != estimator.status { theiaStatus = estimator.status }
    }
}
