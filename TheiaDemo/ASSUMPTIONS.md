# Theia Demo: assumptions and limitations

This prototype demonstrates requirements logic, not verified real-world capability (NFR-08).

## Simulation assumptions

- **Building**: one small predefined floor on a grid (one cell is one walking step), modelled as a graph of locations. No multi-floor navigation (still pending in the WRS).
- **Person**: the presenter moves a simulated person with the Mac arrow keys or the simulation controls. Theia never reads that true position directly.
- **Beacons**: simulated. Theia only receives beacon identifiers produced by the simulation and estimates its location from them.
- **Beacon signals**: the app simulates signal strength with a log-distance path loss model (-59 dBm at 1 m, exponent 2.0), 4 dB of extra loss per wall cell crossed (at most 20 dB) and Gaussian noise (2 dB by default). One grid cell is 0.75 m. Real buildings add multipath, body shadowing and device differences that are not modelled. Theia scans five times a second; gaps between beacons keep the last known location rather than counting as signal loss. The automated tests use a simpler proximity mode (fixed beacon radius, no signal strengths) alongside noiseless and noisy radio tests.
- **Obstacles**: only known, static obstacles recorded in the building data. No detection of unexpected or moving objects.
- **Obstacle guidance**: obstacles are known in advance from the building map (no live obstacle detection). Guidance is given only when approaching the pillar from the west.
- **Voice input**: speech recognition needs a Mac microphone and network in the Simulator, so typed and quick-phrase input are provided as simulated voice.
- **Falls**: triggered manually by the presenter. No real fall detection.
- **Emergency calls**: no calls are placed (NFR-05). The iOS Simulator has no Phone app, so the handoff is shown as a mock Phone screen.
- **Processing**: everything runs on-device; no location data leaves the app (NFR-04).

## Accessibility (NFR-01, NFR-02, NFR-03, NFR-07, NFR-08)

- Every Theia control is a labelled SwiftUI button; each screen reads top to bottom as title, message, actions, audio status, then Repeat and Emergency help. VoiceOver focus moves to the title when the screen changes.
- Every instruction and status is spoken (through VoiceOver when it is running) and shown as text; nothing relies on color. Text is dark teal on white and uses Dynamic Type styles; buttons are at least 56 points tall and wrap at large text sizes.
- Spoken feedback is produced in the same moment as the action or location event (checked by `ScenarioTests`).
- Each Theia screen states that location, obstacles, falls and calls are simulated; the presenter view carries a SIMULATED badge.
- Checked by reading the code and by unit tests; a full VoiceOver walkthrough on the Simulator is still recommended before the presentation.

## Known limitations

- One floor only; multi-floor navigation is not modelled.
- Positioning is the nearest simulated beacon. Between beacons Theia keeps its last location, so directions update only at beacons.
- Directions assume the person faces the direction of travel; there is no compass or heading sensing.
- Obstacle guidance covers one known pillar, approached from the west. Unknown or moving obstacles are not detected.
- Voice commands are recognized on the Speak destination screen only; elsewhere the buttons (and VoiceOver) are used.
- Speech recognition in the Simulator depends on the Mac microphone and Apple's speech service; typed and quick-phrase input stand in for it.
- The fall alert is started by the presenter, and the phone handoff is a mock screen. No call or message is ever sent.
- Tested with unit tests on a GitHub macOS runner and by code review; it has not been tested with VoiceOver users.

- **Floor plan**: the demo floor (`Resources/building.json`) is invented, not a real building. Rooms are open rectangles with one door each; furniture and people are not modelled. The earlier, simpler floor is kept as `Resources/building-classic.json` and is used by the engine's unit tests, so those tests keep checking exact routes and wording; `CampusBuildingTests` and `FloorsAndReroutingTests` cover the demo building.
- **Floors**: both floors are drawn on one grid, 10 rows apart, so they never share a cell. A beacon on the other floor loses 40 dB through the concrete floor, so Theia hears only its own floor. Riding the elevator or stairs is instant in the simulation; the presenter presses **E**. Theia does not say which way to face when leaving the elevator; the presenter key hint shows the key to press.
- **Radio map**: real systems record each beacon's signal strength around the building in a site survey. Theia's radio map is instead predicted from the floor plan with the same path loss and wall loss model the simulation uses, without noise. Because of that the match is more accurate than a real survey would be; the noise added to every scan still moves the fix by a step now and then.
