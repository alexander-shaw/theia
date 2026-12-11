# Theia Demo: assumptions and limitations

This prototype demonstrates requirements logic, not verified real-world capability (NFR-08). Each item below says whether it is **implemented** (real code running on the phone), **simulated** (a stand-in for hardware or the real world) or **not supported**.

## What is simulated

- **Building** (simulated): an invented two-floor building on a grid, where one cell is one walking step (0.75 m). Floor 3 has eight rooms off a main corridor; Floor 1 has two linked corridors; there are 22 destinations in all. An elevator (west) and a stairwell (east) join the floors. Rooms are open rectangles with one door each; furniture and people are not modelled. `Resources/building.json` is the demo building; the older single-floor `Resources/building-classic.json` is kept for the engine's unit tests.
- **Person** (simulated): the presenter moves a simulated person with the Mac arrow keys, the on-screen arrow pad or **Follow Theia's route**. Theia never reads that true position.
- **Beacon signals** (simulated): the radio model turns the person's true position into signal strengths with log-distance path loss (-59 dBm at 1 m, exponent 2.0), 4 dB of extra loss per wall cell (at most 20 dB), 40 dB through a floor, and Gaussian noise (2 dB by default). This is the only place the true position is used. Real buildings add multipath, body shadowing and device differences, which are not modelled.
- **Elevator and stairs** (simulated): the ride is instant; the presenter presses **E** at the elevator or stairs.
- **Falls** (simulated): the presenter presses **F** or **Simulate fall**. No sensor detects a fall.
- **Phone handoff** (simulated): the Simulator has no Phone app, so a mock Phone screen is shown. No call or message is ever sent (NFR-05).

## What is implemented

- **Positioning**: Theia scans five times a second, smooths each beacon with a Kalman filter, converts signal strength to distance, trilaterates a position (Levenberg-Marquardt least squares), matches the signals against a radio map that accounts for walls to pick the walkable cell, and picks the nearest beacon with hysteresis. With a noisy radio, a new location must hold for two scans in a row before Theia acts on it. An unknown beacon ID is reported and ignored.
- **Routing**: room-to-room routes on the same floor or across floors, through room doors, by the elevator or the stairs, whichever is shorter.
- **Turn-by-turn guidance**: a step countdown to each turn, a warning three steps before it ("In 3 steps, turn left."), "Turn left now." at the turn, and arrival when Theia's own location estimate reaches the destination.
- **Rerouting**: about three steps off the route for three updates in a row, Theia says "Off route. Recalculating." and plans a new route from where the person is, including from inside the wrong room; when the new route starts the other way, it first says "Turn around." (or turn left or right), judged from the direction of the person's recent positions.
- **Signal loss**: when no beacon is heard, Theia pauses guidance, tells the person to stop walking and resumes when the location is found again (FR-05, FR-15).
- **Known obstacles**: one pillar recorded in the building data, with guidance around it when approached from the west (FR-09). Unknown or moving obstacles are not detected.
- **Voice input**: Apple speech recognition on the Speak destination screen (room names), during navigation ("where am I", "repeat", "stop", "emergency" or a new room name) and on the fall alert ("I'm okay", "Call for help"). The fall alert listens hands-free, and only after Theia stops speaking, so Theia's own prompt cannot answer it. Only a plain "I'm okay" cancels; anything about help, calling, pain or "not okay" opens the Phone handoff. Other screens use buttons and VoiceOver.
- **Spoken output**: every instruction and status is spoken (through VoiceOver when it is running) and shown as text.
- **Settings**: language (English US or UK, which sets the voice), distance unit (steps, feet or meters, used in spoken directions) and emergency contact (name and number, shown on the Phone handoff). Opened from Home > Settings; each change is confirmed aloud and saved only when the user presses Save settings.
- **Disclaimer**: shown and read aloud on first launch until the user presses I understand, and reachable from Home > Privacy and safety. It states that Theia is an educational prototype, not a medical device and not a HIPAA-covered service, that it cannot guarantee fall detection or a call connection, and that location and settings stay on the device.

## Privacy and data handling (NFR-04)

- Location, settings and the emergency contact stay on the device. Settings are saved as JSON in the app's UserDefaults. The app has no server and no network code of its own.
- Spoken commands go to Apple's speech recognition, which may process audio on the device or on Apple's servers. The disclaimer says so.
- The presenter's event log never shows the emergency contact's name or number: they are replaced with "[emergency contact]", including in spoken lines and voice transcripts.
- Theia is not a HIPAA-covered entity and makes no HIPAA compliance claim.

## Sensors

| Sensor | Status | Use |
|---|---|---|
| Microphone | Implemented | Spoken destinations and commands, fall alert replies |
| Speaker | Implemented | Spoken directions, prompts and alerts |
| Bluetooth beacon ranging | Simulated | Positioning (signal strengths come from the radio model) |
| Accelerometer / gyroscope | Not supported yet | Fall detection is triggered by the presenter |
| Haptics (vibration) | Not supported yet | Planned for turns, arrival, obstacles, signal loss and the fall alert |
| Compass (heading) | Not supported | Theia assumes the person faces the direction of travel |
| Barometer | Not supported | Floor changes are confirmed by beacons on the new floor |
| Camera, light sensor | Not supported | Future: sign or object recognition, screen contrast |

## Accessibility (NFR-01, NFR-02, NFR-03, NFR-07, NFR-08)

- Every Theia control is a labelled SwiftUI button; each screen reads top to bottom as title, message, actions, audio status, then Repeat and Emergency help. VoiceOver focus moves to the title when the screen changes.
- Nothing relies on color: shape and text carry every state. Text is dark teal on white with Dynamic Type; buttons are at least 56 points tall and wrap at large text sizes.
- Spoken feedback is produced in the same moment as the action or location event (checked by `ScenarioTests`).
- Every Theia screen states that the app is a prototype, not a medical device, and that location, obstacles, falls and calls are simulated; the presenter view carries a SIMULATED badge.

## Known limitations

- Not tested with VoiceOver users, and a full VoiceOver walkthrough has not been recorded. Tested with unit tests (on a GitHub macOS runner and locally) and by code review.
- Directions assume the person faces the direction of travel; Theia does not say which way to face when leaving the elevator; the presenter key hint shows the key to press.
- Obstacle guidance covers one known pillar, approached from the west.
- Speech recognition in the Simulator depends on the Mac microphone and Apple's speech service; typed input and simulated voice buttons stand in for it. With VoiceOver running, Theia cannot tell when VoiceOver is speaking, so hands-free listening on the fall alert may hear VoiceOver's announcement.
- The language setting changes the English voice only; spoken text is English.
- The fall alert is started by the presenter, and the Phone handoff is a mock screen.
- **Radio map**: real systems record each beacon's signal strength around the building in a site survey. Theia's radio map is instead predicted from the floor plan with the same path loss and wall loss model the simulation uses, without noise. Because of that the match is more accurate than a real survey would be; the noise added to every scan still moves the fix by a step now and then.
