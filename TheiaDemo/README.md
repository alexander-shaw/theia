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

## Demo script (one walkthrough per TO-BE scenario)

Before each scenario, in the presenter pick a **Start at** location and press **Reset**. Then use the Theia screen as the user would. Walk with the arrow keys, or press **Follow Theia's route** in the presenter to let the simulated person walk Theia's route.

### Scenario 1: classroom directions (Stevie)
1. Start at **Restroom**, then Reset. The person is inside the restroom.
2. Theia: **Browse rooms**, select **Room 303**, then **Start navigation**.
3. Theia says "Walk 5 steps through the door. Then turn left." Walk north out of the restroom with the Up arrow, then follow the turns: west along the corridor, then south through the door of Room 303.
4. The Theia screen shows a large arrow, "Turn left in N steps" and a progress bar, all from Theia's own position fix. Three steps before each turn Theia says "In 3 steps, turn left." At the turn it says "Turn left now." with the next direction. Keep walking straight past a turn to show rerouting: after a few steps Theia says "Off route. Recalculating." and gives a new route. When Theia's estimate reaches Room 303 it says "You have arrived at Room 303."
5. Press **Repeat** at any time to hear the current instruction again. **Stop navigation** cancels.

### Scenario 2: fall alert (Mary)
1. During any navigation, press **F** (or **Simulate fall** in the presenter).
2. Theia shows "Fall detected" and counts down from 30 seconds. It speaks a warning at 10 seconds.
3. **I'm okay** cancels and returns to navigation. **Call for help now**, or letting the countdown run out, opens the mock phone handoff. No call is placed.
4. **Emergency help** at the bottom of every screen opens the Emergency help screen; **Call for help** there opens the same mock handoff.

### Scenario 3: known obstacle (Bob)
1. Start at **Main Entrance**, then Reset.
2. Navigate to **Meeting Room 310**.
3. Walk north up the south hallway, turn right at the central junction and walk east. Just before the pillar Theia says "Pillar ahead. Take 2 steps to the left. Then turn right." and shows **Obstacle ahead**.
4. Follow the bypass around the pillar to arrive.

### Scenario 4: voice destination (Laura)
1. Home: **Speak destination**. Say "Room 303" into the Mac's microphone; listening stops by itself when you stop talking. The first time, macOS asks to let the Simulator use the microphone: choose **Allow**. Without a microphone, type it, or tap a **Say ...** button (simulated voice).
2. Theia asks "You said Room 303. Is this the room you want?" Choose **Start navigation**, or **Try again**.
3. Say or tap "pizza" to show recovery: "I didn't catch that", with **Try again** or **Browse rooms**.
4. During navigation, press **Voice command** and say "where am I" (Theia answers with its location and the steps to the next turn), "repeat", "stop", "emergency", or another room name to change destination.

Spoken directions use the best installed US English voice. For a more natural voice, download an Enhanced or Premium voice inside the Simulator: Settings app > Accessibility > Spoken Content > Voices > English, then relaunch Theia.

### Room to room across floors, and wrong turns
1. Start at **Room 302**, then Reset. Navigate to **Room 102**.
2. Theia says "Walk 5 steps through the door. Then turn right." then "Walk 9 steps to the elevator. Then take the elevator down to Floor 1." At the elevator press **E** (or **Ride elevator** in the presenter). Theia says "You are on Floor 1." and the next direction, and the floor plan switches to Floor 1.
3. Wrong turn: at any turn, walk the other way. After about three steps away from the route Theia says "Off route. Recalculating." and gives a new route from where the person is, including from inside the wrong room.

### Live signal processing (what Theia computes)
The presenter's **Live signal processing** panel shows Theia's positioning pipeline running five times a second:
1. The simulated radio turns the true position into a scan of beacon signal strengths (log-distance path loss, extra loss through walls, Gaussian noise). This is the only place the true position is used.
2. Theia smooths each beacon with a Kalman filter, converts signal strength to distance, trilaterates a position (Levenberg-Marquardt least squares), then matches the smoothed signals against its radio map (the expected strength of every beacon at every walkable cell, which accounts for walls) to pick the cell, and picks the nearest beacon with hysteresis. A new location must hold for two scans before Theia acts on it, so one noisy scan cannot move it.
3. The panel shows the bars (filtered strength, with a black tick for the raw reading), each beacon's estimated distance, the error between Theia's fix and the true position, the uncertainty, computing time, fixes per second, and a color-coded stream of every scan. On the floor plan the orange cross is Theia's fix, the dashed circles are the ranges it intersected, and the red dashes are its error.
4. Switch **Radio noise** between Low, Normal and High to show how filtering and confirmation keep the estimate steady. **Inject unknown beacon** adds a beacon ID the building does not know to three seconds of scans; Theia reports it and ignores it.

### Signal loss and recovery (FR-05, FR-15)
- During navigation, turn off **Beacon signal**. Theia says "Location lost. Please stop walking." and offers **Find location** or **Stop navigation**. Turn the signal back on and Theia says "Location found. Resuming navigation."
- **Inject unknown beacon** shows that an unrecognized beacon is ignored and the location is kept.

## Requirements coverage

| Requirement | Where in the demo | Automated check |
|---|---|---|
| FR-01 destination list | Browse rooms | DemoModelTests |
| FR-02 spoken destination + confirmation | Speak destination, Confirm room | DestinationMatcherTests, ScenarioTests |
| FR-03 retry or manual pick | Try again screen | DemoModelTests, ScenarioTests |
| FR-04 location from beacon IDs, no duplicates | Presenter "Theia thinks" line, event log | LocationEstimatorTests |
| FR-05 unknown or unavailable signal | Inject unknown beacon, Beacon signal off | LocationEstimatorTests, NavigationSessionTests |
| FR-06 route exists / no route | Navigation failed screen | RoutePlannerTests, NavigationSessionTests |
| FR-07 valid location before guidance | Finding location screen | NavigationSessionTests |
| FR-08 spoken step-by-step directions | Navigation screen | InstructionGenerator via RoutePlannerTests, ScenarioTests |
| FR-09 known obstacle guidance | Obstacle ahead screen | NavigationSessionTests, ScenarioTests |
| FR-10 arrival from location match | Arrival screen | NavigationSessionTests, ScenarioTests |
| FR-11 stop or cancel | Stop navigation | NavigationSessionTests |
| FR-12 voice feedback, repeat | Repeat button, spoken "repeat" | NavigationSessionTests, DestinationMatcherTests |
| FR-13 emergency action, phone handoff | Emergency help, Opening phone (mock) | DemoModelTests |
| FR-14 fall alert, 30 s countdown | F key / Simulate fall | FallAlertTests, DemoModelTests |
| FR-15 pause, stop walking, recovery | Location lost screen | NavigationSessionTests, DemoModelTests |
| NFR-01 to NFR-03 accessibility, feedback | All Theia screens | ScenarioTests (feedback) |
| NFR-04 on-device | No network code for location | Code review |
| NFR-05 mock calls only | Opening phone (simulated) | DemoModelTests |
| NFR-06 understandable failures | Failed, Location lost, Try again screens | NavigationSessionTests |
| NFR-07 iPhone / iOS model | iPhone app, VoiceOver support | Build on CI |
| NFR-08 simulated features labelled | SIMULATED badge, footer on every screen | Visual check |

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
| 23 | Second floor (Floor 1) with elevator and stairs, room-to-room routes across floors, routing from anywhere inside a room after a wrong turn, end-to-end tests | Done |
| 25 | Radio map matching so walls no longer pull the position off course (no false "Off route" on correct steps, accurate on Floor 1), presenter key hint, presenter-style walk tests | Done |
