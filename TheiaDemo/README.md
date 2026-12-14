# Theia Demo (Phase II prototype)

A native SwiftUI iOS app that demonstrates Theia's TO-BE scenarios in the Xcode iOS Simulator.
Beacons, positioning, obstacles, falls and emergency calls are **simulated**; see [ASSUMPTIONS.md](ASSUMPTIONS.md).

The app has two connected views:

- **Theia**: the accessible phone interface from the Phase I mockups (WRS section 4).
- **Presenter simulation**: floor plan, simulated person, beacons, route, simulation controls and an event log.

Theia is an iPhone app. For the demo, run it on an **iPad simulator in landscape**: Theia appears as a phone-sized screen on the left and the presenter simulation on the right, both live at the same time. On an iPhone simulator the two views are tabs instead.

The simulated building has two floors and 22 destinations, linked by an elevator (west end) and a stairwell (east end):
- **Floor 3**: eight rooms off a main corridor (301, 302, Computer Lab 305, Library 306, 303, Restroom, Coffee Shop, Meeting Room 310), the elevators, the stairwell, the main entrance and a support pillar.
- **Floor 1**: two parallel corridors joined at both ends and in the middle (so there is more than one way round), Rooms 101 to 104, 106 and 107, Auditorium 105, the Cafeteria, the Front Office, a restroom and the Front Entrance.

Routes go from any room to any other, on the same floor or across floors: they leave the starting room through its door, turn through the corridors, take the elevator or stairs when the destination is on the other floor ("Walk 9 steps to the elevator. Then take the elevator down to Floor 1."), and enter the destination room through its door. The presenter's floor plan shows the floor the person is on and switches after a ride.

## Requirements

- macOS with Xcode 16 or newer
- iOS 17 Simulator runtime (installed with Xcode)

## Run it

1. Open `TheiaDemo/TheiaDemo.xcodeproj` in Xcode.
2. Choose the **TheiaDemo** scheme and an iPad simulator (for example "iPad Air 11-inch" or "iPad Pro 13-inch"), then press **Cmd+R**.
3. Rotate the simulator to landscape (**Cmd+Left Arrow**). Theia and the presenter now show side by side. (On an iPhone simulator, switch between the **Theia** and **Presenter** tabs instead.)
4. Make sure **I/O > Keyboard > Connect Hardware Keyboard** is on in the Simulator, so the Mac's arrow keys reach the app.
5. **Arrow keys** (or W A S D) walk the simulated person one cell at a time. **E** rides the elevator or takes the stairs when the person stands at one, **F** simulates a fall, **L** toggles the beacon signal, **R** repeats the current instruction. Click once on the phone screen so the Mac keyboard goes to the app, not to Xcode's editor. The on-screen arrow pad does the same thing.
6. Arrow keys are screen directions (Up is north on the floor plan), while Theia's "turn left" and "turn right" are relative to the way the person walks. While navigating, an orange **Presenter** strip under the Theia screen shows which key walks the route next (for example "Press E to ride the elevator"). It is a presenter aid, not part of Theia.
   For the smoothest demo use a wide screen (an iPad simulator in landscape, or **My Mac (Designed for iPad)**): Theia and the presenter then appear side by side. The scheme runs without the debugger attached, which keeps the app responsive on a busy Mac.
6. Press **F** (or **Simulate fall**) to trigger the fall alert.
7. Turn off **Beacon signal** to simulate signal loss.

Run the tests with **Cmd+U**. Every pull request that touches this folder is also built and tested on a GitHub macOS runner (`.github/workflows/theia-demo.yml`).

## First launch

The first launch shows the **Before you start** disclaimer and reads it aloud: Theia is an educational prototype, not a medical device and not a HIPAA-covered service; it cannot guarantee fall detection or a call connection; location, settings and the emergency contact stay on the device. Press **I understand** to continue. It stays reachable from Home under **Privacy and safety**, and the presenter's **Show first-launch disclaimer** shows it again. Launch with the `-resetSettings` argument to start as a fresh install.

**Settings** on Home holds the language (English US or UK voice), distance unit (steps, feet or meters) and the emergency contact shown on the Phone handoff. Each change is confirmed aloud and saved on the device only when you press **Save settings**.

## Demo script: the four AS-IS/TO-BE scenarios

Before each scenario, in the presenter pick a **Start at** location and press **Reset**. Then use the Theia screen as the user would. Walk with the arrow keys, or press **Follow Theia's route** to let the simulated person walk Theia's route. Each scenario ends with one sentence on what is implemented and what is simulated.

### Scenario 1: classroom directions with voice interaction (Stevie)
*AS-IS: Stevie knows a left turn is ahead but cannot judge where; he turns too early and hits the wall. TO-BE: he speaks his classroom, Theia confirms it, and spoken directions tell him when to turn.*
1. Start at **Restroom**, then Reset.
2. Home: **Speak destination**. Say "Room 303" into the Mac's microphone; listening stops by itself when you stop talking. (Without a microphone, type it or tap **Say "Room 303"**.) The first time, macOS asks to let the Simulator use the microphone: choose **Allow**.
3. Theia asks "You said Room 303. Is this the room you want?" Choose **Start navigation**. (Say or tap "pizza" instead to show recovery: "I didn't catch that", with **Try again** or **Browse rooms**.)
4. Theia says "Walk 5 steps through the door. Then turn left." Walk north out of the restroom, west along the corridor, then south through the door of Room 303. The screen shows a large arrow, "Turn left in N steps" and a progress bar. Three steps before each turn Theia says "In 3 steps, turn left."; at the turn, "Turn left now."
5. During navigation press **Voice command** and say "where am I", "repeat", "stop" or "emergency". **Repeat** replays the current instruction.
6. Theia says "You have arrived at Room 303." when its own estimate reaches the room.

*Implemented: speech recognition, routing, turn-by-turn guidance and arrival from Theia's own position fix. Simulated: the beacon signals and the person walking.*

### Scenario 2: fall assistance (Mary)
*AS-IS: Mary slips and falls and must wait for someone to notice. TO-BE: Theia asks whether she is okay and opens the Phone app if she asks for help or does not answer.*
1. During any navigation, press **F** (or **Simulate fall** in the presenter).
2. Theia says "Fall detected. Are you okay? I will open the phone in 30 seconds unless you say I'm okay." and counts down, with a spoken warning at 10 seconds. It listens hands-free once it stops speaking.
3. Say "I'm okay" (or tap **I'm okay**, or **Say "I'm okay"**): the alert is cancelled and navigation continues.
4. Trigger the fall again and say "Call for help" or "I'm not okay", or let the countdown run out: the mock Phone screen opens with the emergency contact from Settings. Theia says "Opening the phone. You complete the call." No call is placed.
5. **Emergency help** at the bottom of every screen opens the same handoff. Going back from it during a fall countdown returns to the alert with the countdown still running.

*Implemented: the countdown, the voice and touch replies, and the handoff. Simulated: the fall itself (the presenter starts it) and the Phone app.*

### Scenario 3: known static obstacle (Bob)
*AS-IS: Bob cannot judge where to turn to avoid a support pillar and walks into it. TO-BE: Theia knows where the pillar is and tells him to step around it.*
1. Start at **Main Entrance**, then Reset.
2. Navigate to **Meeting Room 310** (Browse rooms, or say it).
3. Walk north up the south hallway, turn right at the central junction and walk east. Just before the pillar Theia says "Pillar ahead. Take 2 steps to the left. Then turn right." and shows **Obstacle ahead**.
4. Follow the bypass around the pillar to arrive.

*Implemented: guidance from the pillar's recorded position. Not supported: detecting unknown or moving obstacles.*

### Scenario 4: recalculating the route (Laura)
*AS-IS: Laura, who uses a guide dog, makes a wrong turn on the way to Room 102, arrives at the wrong room and has to backtrack. TO-BE: Theia notices the wrong turn and plans a new route from where she is.*
1. Start at **Room 302**, then Reset. Navigate to **Room 102** (on the other floor).
2. Theia says "Walk 5 steps through the door. Then turn right." Walk down to the hallway, then turn left instead (the presenter strip shows the Left arrow; press the Right arrow) and keep walking: after about three steps away from the route Theia says "Off route. Recalculating." and gives a new route from where Laura is, starting with "Turn around." because the new route goes back the way she came. Walking into the wrong room also works: Theia replans from inside it.
3. Follow the new route: "Walk N steps to the elevator. Then take the elevator down to Floor 1." At the elevator press **E** (or **Ride elevator**). Theia says "You are on Floor 1." with the next direction, and the floor plan switches.
4. Optional, signal loss: turn off **Beacon signal**. Theia says "Location lost. Please stop walking." and offers **Find location** or **Stop navigation**. Turn it back on: "Location found. Resuming navigation."

*Implemented: off-route detection, rerouting, multi-floor routing and signal-loss recovery. Simulated: the beacon signals, the walk and the elevator ride.*

### Live signal processing (what Theia computes)
The presenter's **Live signal processing** panel shows Theia's positioning pipeline running five times a second:
1. The simulated radio turns the true position into a scan of beacon signal strengths (log-distance path loss, extra loss through walls, Gaussian noise). This is the only place the true position is used.
2. Theia smooths each beacon with a Kalman filter, converts signal strength to distance, trilaterates a position (Levenberg-Marquardt least squares), then matches the smoothed signals against its radio map (the expected strength of every beacon at every walkable cell, which accounts for walls) to pick the cell, and picks the nearest beacon with hysteresis. A new location must hold for two scans before Theia acts on it, so one noisy scan cannot move it.
3. The panel shows the bars (filtered strength, with a black tick for the raw reading), each beacon's estimated distance, the error between Theia's fix and the true position, the uncertainty, computing time, fixes per second, and a color-coded stream of every scan. On the floor plan the orange cross is Theia's fix, the dashed circles are the ranges it intersected, and the red dashes are its error.
4. Switch **Radio noise** between Low, Normal and High to show how filtering and confirmation keep the estimate steady. **Inject unknown beacon** adds a beacon ID the building does not know to three seconds of scans; Theia reports it and ignores it.

Spoken directions use the best installed voice for the chosen language. For a more natural voice, download an Enhanced or Premium voice inside the Simulator: Settings app > Accessibility > Spoken Content > Voices > English, then relaunch Theia.

## Requirements coverage

Requirement IDs are those defined in the Phase II WRS (sections 3.3.2 and 3.3.3).

| Requirement | Where in the demo | Automated check |
|---|---|---|
| FR-01 destination list | Browse rooms | DemoModelTests |
| FR-02 spoken destination + confirmation | Speak destination, Confirm room | DestinationMatcherTests, ScenarioTests |
| FR-03 retry or manual pick | Try again screen | DemoModelTests, ScenarioTests |
| FR-04 location from beacon IDs, no duplicates | Presenter "Theia thinks" line, event log | LocationEstimatorTests |
| FR-05 unknown or unavailable signal | Inject unknown beacon, Beacon signal off | LocationEstimatorTests, NavigationSessionTests |
| FR-06 route exists / no route | Navigation failed screen | RoutePlannerTests, NavigationSessionTests |
| FR-07 valid location before guidance | Finding location screen | NavigationSessionTests |
| FR-08 spoken step-by-step directions | Navigation screen | RoutePlannerTests, ScenarioTests, TurnByTurnTests |
| FR-09 known obstacle guidance | Obstacle ahead screen | NavigationSessionTests, ScenarioTests |
| FR-10 arrival from location match | Arrival screen | NavigationSessionTests, ScenarioTests |
| FR-11 stop or cancel | Stop navigation | NavigationSessionTests |
| FR-12 voice feedback, repeat | Repeat button, voice commands | NavigationSessionTests, DestinationMatcherTests, VoiceCommandTests |
| FR-13 emergency action, Phone handoff | Emergency help, Opening Phone (mock) | DemoModelTests, SetupFlowTests |
| FR-14 fall alert, 30 s countdown, "I'm okay" / "Call for help" | F key / Simulate fall, hands-free voice | FallAlertTests, FallAlertVoiceTests, DemoModelTests |
| FR-15 pause, stop walking, recovery | Location lost screen | NavigationSessionTests, DemoModelTests |
| NFR-01 to NFR-03 accessibility, feedback | All Theia screens | ScenarioTests (feedback) |
| NFR-04 on-device | Settings saved on the device; no network code | UserSettingsTests, code review |
| NFR-05 mock calls only | Opening Phone (simulated) | DemoModelTests, FallAlertTests |
| NFR-06 understandable failures | Failed, Location lost, Try again screens | NavigationSessionTests |
| NFR-07 iPhone / iOS model | iPhone app, VoiceOver support | Build on CI |
| NFR-08 simulated features labelled | SIMULATED badge, footer on every screen, disclaimer | DisclaimerTests, visual check |

**Not yet in the WRS.** The prototype also implements the following, which the WRS needs requirement IDs for (see `docs/deliverables/phase-2/remaining/Remaining-Work.md`, section 8). The WRS currently cites FR-16, FR-17, NFR-09 and NFR-10 in its scenarios without defining them.

| Feature | Where in the demo | Automated check |
|---|---|---|
| Off-route detection and rerouting (Scenario 4) | Walk the wrong way | FloorsAndReroutingTests, TurnByTurnTests |
| Multi-floor routing by elevator or stairs | Room 302 to Room 102 | FloorsAndReroutingTests |
| "Where am I" and other navigation voice commands | Voice command during navigation | VoiceCommandTests |
| Settings: language, distance unit, emergency contact | Home > Settings | SetupFlowTests, UserSettingsTests |
| Privacy, HIPAA and medical disclaimer | First launch, Home > Privacy and safety | DisclaimerTests |
| Contact details kept out of the event log | Event log | SetupFlowTests |

## Project layout

```
TheiaDemo/
  TheiaDemo.xcodeproj    Xcode project (folders are synced, so new files are picked up automatically)
  TheiaDemo/
    App/                 app entry point and root layout
    Engine/              simulation-independent logic (event log, routing, location estimate, ...)
    Views/Theia/         the user-facing Theia screens
    Views/Presenter/     the presenter simulation
  TheiaDemoTests/        unit tests for the engine
```

## Checkpoint log

| # | Checkpoint | Status |
|---|---|---|
| 1 | Project skeleton, Theia and Presenter tabs, Theia screen template and Home screen, event log, CI | Done |
| 2 | Building graph model and floor plan data | Done |
| 3 | Presenter floor plan | Done |
| 4 | Simulator, arrow-key walking, auto-walk controls | Done |
| 5 | Beacons, location estimate, event log wiring | Done |
| 6 | Routing and instructions | Done |
| 7 | Spoken navigation and arrival | Done |
| 8 | Home and Destination screens | Done |
| 9 | Voice destination and recovery | Done |
| 10 | Obstacle guidance | Done |
| 11 | Signal loss and recovery | Done |
| 12 | Emergency help and fall alert | Done |
| 13 | Accessibility pass | Done |
| 14 | Scenario walkthroughs and limitations | Done |
| 15 | Reliable keyboard (GameController + fallback), faster presenter, no debugger on Run | Done |
| 16 | Simulated radio model and Theia's positioning pipeline (Kalman filter, trilateration, map matching) | Done |
| 17 | Live scanning at 5 Hz wired into the app, processing dashboard and floor plan overlay | Done |
| 18 | Live turn-by-turn: step countdown, turn warnings, off-route detection and automatic rerouting | Done |
| 19 | Speech: better voice and audio session, hands-free listening, voice commands during navigation | Done |
| 20 | Realistic floor (8 rooms with doors, elevators, stairs), door-aware directions, iPad side-by-side layout, faster launch | Done |
| 21 | Polished interface: colored headers, filled primary and red emergency buttons with icons, phone frame in the side-by-side view, presenter cards, redrawn floor plan with walls and doors | Done |
| 22 | Easier-to-read floor plan | Done |
| 23 | Second floor (Floor 1) with elevator and stairs, room-to-room routes across floors, routing from anywhere inside a room after a wrong turn, end-to-end tests | Done |
| 24 | Phase II fixes: fall countdown kept after Emergency help > Go back, spoken "emergency" opens help, no wording that implies a call was placed, hands-free fall alert replies | Done |
| 25 | Settings (language, distance unit, emergency contact) saved on the device, contact redacted from the event log, first-launch privacy/HIPAA/medical disclaimer | Done |
| 26 | Radio map matching so walls no longer pull the position off course (no false "Off route" on correct steps, accurate on Floor 1), presenter key hint, presenter-style walk tests | Done |
