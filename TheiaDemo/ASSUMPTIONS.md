# Theia Demo: assumptions and limitations

This prototype demonstrates requirements logic, not verified real-world capability (NFR-08).

## Simulation assumptions

- **Building**: one small predefined floor on a grid (one cell is one walking step), modelled as a graph of locations. No multi-floor navigation (still pending in the WRS).
- **Person**: the presenter moves a simulated person with the Mac arrow keys or the simulation controls. Theia never reads that true position directly.
- **Beacons**: simulated. Theia only receives beacon identifiers produced by the simulation and estimates its location from them.
- **Beacon range**: each beacon covers a fixed radius (Manhattan distance on the grid); real signal strength, noise and interference are not modelled. A reading is delivered on every step, and gaps between beacons keep the last known location rather than counting as signal loss.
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

To be completed as checkpoints land.
