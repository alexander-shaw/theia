# THEIA

THEIA is an iOS application that helps blind and low-vision people find rooms and other significant locations inside a building. The [`TheiaDemo`](TheiaDemo/README.md) folder holds the Phase II functional prototype, a native SwiftUI app that runs in the iOS Simulator.

## Documents

### Phase II

The Phase II deliverables are in [`docs/deliverables/phase-2`](docs/deliverables/phase-2).

| File | Description |
|------|-------------|
| [`Final-Project-Plan.pdf`](docs/deliverables/phase-2/Final-Project-Plan.pdf) | Final project plan |
| [`Process-Specification.docx`](docs/deliverables/phase-2/Process-Specification.docx) | Team requirements engineering process |
| [`Vision-and-Scope.docx`](docs/deliverables/phase-2/Vision-and-Scope.docx) | Product vision and initial release scope |
| [`Process-Specification-IDEF0.drawio`](docs/deliverables/phase-2/Process-Specification-IDEF0.drawio) | Editable A-0 context and A0 decomposition diagrams |
| [`WRS.pdf`](docs/deliverables/phase-2/WRS.pdf) | WRS document |
| [`Slides.pdf`](docs/deliverables/phase-2/Slides.pdf) | AS-IS/TO-BE scenario slides |
| [`AI-Usage.pdf`](docs/deliverables/phase-2/AI-Usage.pdf) | GenAI usage and verification report |
| [`TheiaDemo`](TheiaDemo/README.md) | Functional prototype, demo script and [assumptions](TheiaDemo/ASSUMPTIONS.md) |

### Phase I

| File | Description |
|------|-------------|
| [`Preliminary-Project-Plan.pdf`](docs/deliverables/phase-1/Preliminary-Project-Plan.pdf) | Preliminary project plan |
| [`WRS.pdf`](docs/deliverables/phase-1/WRS.pdf) | WRS document |
| [`Slides.pdf`](docs/deliverables/phase-1/Slides.pdf) | AS-IS/TO-BE presentation slides |
| [`Presentation.mp4`](docs/deliverables/phase-1/Presentation.mp4) | Presentation recording |
| [`AI-Usage.pdf`](docs/deliverables/phase-1/AI-Usage.pdf) | GenAI usage and verification report |

## Phase II

Phase II turns the Phase I requirements into a working prototype and the documents that describe it.

| Part | What it is |
|------|------------|
| Prototype | [`TheiaDemo`](TheiaDemo/README.md), a native SwiftUI iOS app. The left side of the screen is what the user's phone shows; the right side is a presenter simulation that plays the building, the beacons and the person walking. |
| Documents | The Final Project Plan, WRS, Process Specification (IDEF0), Vision and Scope, slides and AI usage report, listed under [Documents](#phase-ii) above. |
| Open work | [`Checklist.md`](docs/deliverables/phase-2/remaining/Checklist.md) lists what is left, and [`WRS-Changes.md`](docs/deliverables/phase-2/remaining/WRS-Changes.md) lists the WRS changes the prototype needs. |
| Course references | Templates, examples, the live demo script and the demo announcement are in [`docs/references`](docs/references). |

**What is real and what is simulated.** The positioning, routing, rerouting, turn guidance, voice commands, fall-alert logic, Settings and disclaimer are real app code. The beacon signals, the walking, the fall trigger and the Phone app are simulated. [`ASSUMPTIONS.md`](TheiaDemo/ASSUMPTIONS.md) has the full list.

**Run it.**
1. Open [`TheiaDemo.xcodeproj`](TheiaDemo/TheiaDemo.xcodeproj) in Xcode.
2. Choose the **TheiaDemo** scheme and an **iPad Pro 13-inch** simulator, and rotate it to landscape (Cmd+Left Arrow).
3. Run the app. Press **Cmd+U** to run the unit tests.

The [Demo Scenarios](#demo-scenarios) section below describes what to try, and the [demo script](docs/references/Script-Demo.md) has the step-by-step walkthrough.

## Team

- **Team Name:** `{Placeholder}`
- **Team Number:** 10
- **Team Liaison:** Alex Shaw
- **Course:** CptS 484 — Software Requirements

| Name | GitHub |
|------|--------|
| Alex Shaw | [alexander-shaw](https://github.com/alexander-shaw) |
| David Del Val Fraire | [ddelvalfraire](https://github.com/Ddelvalfraire) |
| Johanna Siebol | [siebol-j](https://github.com/Siebol-J) |
| Seth Trimberger | [seth-trimberger](https://github.com/Seth-Trimberger) |
| Danbi Kim | [danbi7](https://github.com/danbi7) |

## Collaboration

| Resource | Link |
|----------|------|
| Shared Google Drive | [CPTS 484 Team Project](https://drive.google.com/drive/folders/14iREx9GgzbvPiDmKzi21LTkyzfRicrIC) |
| Preliminary Project Plan | [Google Doc](https://docs.google.com/document/d/1ZvcTUrDJNQM4OwuK_LNDsJ2P-vZa7eEHIolwYR-eytA/edit?usp=sharing) |
| WRS | [Google Doc](https://docs.google.com/document/d/1oPTW_MTfmbuPazIoi7URKxQdNabjhmnQeUq4vPLhL4I/edit?usp=sharing) |
| Slides | [Google Slides](https://docs.google.com/presentation/d/1Nk-vsu34pjCXFU4URUz2L0AHbw8fevWvlDVnILTgL0Y/edit?usp=sharing) |
| Presentation | [YouTube](https://youtu.be/0dtHI2S9pw0) |

## Demo Scenarios

The [`TheiaDemo`](TheiaDemo/README.md) app shows the four AS-IS/TO-BE scenarios in the iOS Simulator. Positioning, falls, obstacles and calls are simulated; see [`ASSUMPTIONS.md`](TheiaDemo/ASSUMPTIONS.md).

| Scenario | What the demo shows |
|----------|---------------------|
| 1. Classroom directions with voice interaction (Stevie) | Speak a destination, confirm it, then follow spoken turn-by-turn directions with turn warnings and arrival. During navigation say "where am I", "repeat", "stop" or "emergency". |
| 2. Fall assistance (Mary) | The presenter triggers a fall. Theia counts down 30 seconds and listens hands-free: "I'm okay" cancels; "Call for help", "I'm not okay" or no response opens a mock Phone screen with the saved emergency contact. No call is placed. |
| 3. Known static obstacle (Bob) | Theia warns of a pillar recorded in the building map and guides the user around it. |
| 4. Recalculating route (Laura) | On the way from Room 302 to Room 102 on another floor, a wrong turn makes Theia say "Off route. Recalculating." and plan a new route, then guide Laura down the elevator. If the beacon signal drops, Theia asks her to stop and resumes once her location is found. |

The first launch shows a privacy, HIPAA and medical disclaimer. **Settings** holds the language, distance unit and emergency contact, saved on the device only.

**Limits:** no real sensor detects a fall; the presenter starts it. Obstacle guidance covers only known, fixed obstacles (one pillar, approached from the west); new or moving objects are not detected.
