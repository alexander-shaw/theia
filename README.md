# THEIA

THEIA is a planned native iOS application that assists blind and low-vision individuals in locating rooms and other significant locations within a building.

## Documents

| File | Description |
|------|-------------|
| [`docs/Preliminary-Project-Plan.pdf`](docs/Preliminary-Project-Plan.pdf) | Preliminary project plan |
| [`docs/WRS.pdf`](docs/WRS.pdf) | WRS document |
| [`docs/Slides.pdf`](docs/Slides.pdf) | AS-IS/TO-BE presentation slides |
| [`docs/Presentation.mp4`](docs/Presentation.mp4) | Presentation recording |
| [`docs/AI-Usage.pdf`](docs/AI-Usage.pdf) | GenAI usage and verification report |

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
| Disclosure of AI Usage | [Google Doc](https://docs.google.com/document/d/1oPTW_MTfmbuPazIoi7URKxQdNabjhmnQeUq4vPLhL4I/edit?usp=sharing) |
| Presentation | [YouTube](https://youtu.be/0dtHI2S9pw0) |

## Demo Scenarios

The [`TheiaDemo`](TheiaDemo/README.md) app shows all 4 required scenarios in the iOS Simulator. Positioning, falls, and obstacles are simulated.

| Scenario | What the demo shows |
|----------|---------------------|
| Navigation and voice assistance | Pick a destination by voice or from a list, confirm it, then get spoken turn-by-turn directions, including between floors by elevator. During navigation you can ask "where am I", "repeat", "stop" or "emergency". |
| Emergency fall detection and assistance | The presenter triggers a fall. Theia counts down 30 seconds: "I'm okay" cancels; no response or "Call for help" opens a mock phone screen. No real call is made. |
| Obstacle avoidance | Theia warns of a pillar recorded in the building map and gives a short route around it. |
| Rerouting after a wrong turn or getting lost | About three steps off route, Theia says "Off route. Recalculating." and plans a new route. If the beacon signal drops, it asks the user to stop and resumes once the location is found again. |

**Limits:** No real sensor detects a fall; the presenter starts it. Obstacle avoidance only covers known, fixed obstacles (one pillar, approached from the west); new or moving objects are not detected.
