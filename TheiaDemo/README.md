# Theia Demo (Phase II prototype)

A native SwiftUI iOS app that demonstrates Theia's TO-BE scenarios in the Xcode iOS Simulator.
Beacons, positioning, obstacles, falls and emergency calls are **simulated**; see [ASSUMPTIONS.md](ASSUMPTIONS.md).

The app has two connected views:

- **Theia**: the accessible phone interface from the Phase I mockups (WRS section 4).
- **Presenter simulation**: floor plan, simulated person, beacons, route, simulation controls and an event log.

Theia is an iPhone app. On the iPhone Simulator the two views are tabs (**Theia** and **Presenter**).

## Requirements

- macOS with Xcode 16 or newer
- iOS 17 Simulator runtime (installed with Xcode)

## Run it

1. Open `TheiaDemo/TheiaDemo.xcodeproj` in Xcode.
2. Choose the **TheiaDemo** scheme and an iPhone simulator (for example "iPhone 16"), then press **Cmd+R**.
3. Switch between the **Theia** and **Presenter** tabs at the bottom of the screen.
4. Make sure **I/O > Keyboard > Connect Hardware Keyboard** is on in the Simulator, so the Mac's arrow keys reach the app.
5. **Arrow keys** walk the simulated person one cell at a time. If they stop responding after tapping a button, press **Enable keyboard** in the presenter controls. The on-screen arrow pad does the same thing.
6. Press **F** (or **Simulate fall**) to trigger the fall alert.
7. Turn off **Beacon signal** to simulate signal loss.

Run the tests with **Cmd+U**. Every pull request that touches this folder is also built and tested on a GitHub macOS runner (`.github/workflows/theia-demo.yml`).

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
| 13 | Accessibility pass | Planned |
| 14 | Scenario walkthroughs and limitations | Planned |
