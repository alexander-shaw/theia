# Theia — Completed Phase II Work

Everything that has been finished. Completed work was moved here from [Remaining-Work.md](Remaining-Work.md), which now has no open items.

**Last updated:** December 13, 2026, after reviewing the WRS (version 1.2.0), Project Plan, Process Specification, Vision and Scope, slides and AI Usage Report on `main`

## 1. Deliverables finished

| Deliverable | Weight | Status |
| --- | --- | --- |
| Process Specification | 15% | Complete (`Process-Specification.pdf` with the A-0 and A0 diagrams; editable `.drawio` source) |
| Vision & Scope Document | 15% | Complete (`Vision-and-Scope.docx.pdf`, version 1.0, December 11) |
| Presentation and Prototype | 30% | Complete: prototype merged into `main` (PRs #25–#28); live demo done (December 11) |

## 2. Friday's live demo — done December 11

The live demo determined the prototype portion of the grade. Scenario 4 is **Recalculating Route**, as approved by the instructor. Caretaker setup is no longer a demo scenario; Settings (language, distance unit, emergency contact) stays as supporting functionality.

- [x] Prepare a brief reminder of the four AS-IS/TO-BE scenario pairs, incorporating instructor feedback.
- [x] Demonstrate a running prototype addressing at least some aspects of each scenario; use distinct functionalities and users.
- [x] Explain what is implemented, simulated or not supported in one sentence per scenario. The sentences are in the demo walkthroughs in `TheiaDemo/README.md`; the assumptions are in `TheiaDemo/ASSUMPTIONS.md`.
- [x] Update the demo script (`TheiaDemo/README.md`, one walkthrough per scenario, each ending with what is implemented and simulated).
- [x] Rehearse all four scenarios in the simulator within the 20-minute meeting.
- [x] Seth reviews PR #25 and merges it into `main` (merged December 11, 12:09 AM).
- [x] Click through all four scenarios in the simulator.
- [x] Try the fall alert's hands-free voice with the Mac microphone.

### Final demo scenarios

| # | Scenario | Demonstration |
| --- | --- | --- |
| 1 | Navigation and voice interaction | Stevie: speak a destination and follow spoken directions. |
| 2 | Fall detection and assistance | Mary: trigger a simulated fall; demonstrate cancellation and emergency handoff. |
| 3 | Obstacle handling | Bob: demonstrate obstacle warning and response. |
| 4 | Recalculating Route | Laura, using a guide dog: take a wrong turn on a distinct route (Room 302 to Room 102); show off-route detection and recalculation. |

Signal-loss recovery and multi-floor routing supplement Scenario 4. Laura's route is verified by a unit test (`testScenario4WrongTurnFromRoom302RecalculatesAndReachesRoom102`): wrong turn out of Room 302, "Off route. Recalculating.", elevator down, arrival at Room 102. `LiveScenarioTests` (#27) also runs all four scenarios as the demo script describes them, with the noisy radio and the presenter's key hints. After the recalculation Theia says "Turn around." (or turn left or right) when the new route starts the other way.

## 3. Prototype — pull requests #25–#28, merged into `main`

PR #25 (`prototype/phase-2-requirements`) was merged by Seth on December 11 (`62ac762`), with #26 merged into it first; #27 (`704b8cd`) and #28 (`8963d43`) followed. GitHub's build-and-test run on `main` (`8963d43`, the latest prototype code) executed **213 tests with 0 failures** (198 before #27 and #28). The WRS appendix also says 213.

- [x] Fix Emergency help → Go back so it does not cancel a fall countdown (FR-14).
- [x] Fix the spoken "emergency" command on the Speak destination screen.
- [x] Correct wording that implies an emergency call has been placed: "Opening Phone in N seconds", "Opening Phone: you complete the call".
- [x] Add on-device settings and spoken distance units (steps, feet or meters).
- [x] Decide on caretaker setup: **Settings only**. Language, distance unit and emergency contact are editable from Home > Settings, confirmed aloud and saved on the device only on Save. The consent step and setup wizard are removed.
- [x] Fix the privacy leak: the emergency contact's name and number are redacted from the event log, including spoken lines and voice transcripts. A test fails if either appears.
- [x] Use the saved contact on the Phone handoff; say "No emergency contact set" when there is none.
- [x] Add the first-launch privacy, HIPAA and medical disclaimer: shown and read aloud until I understand, reachable from Home > Privacy and safety, re-showable by the presenter. It also says spoken commands may be processed by Apple's speech recognition (verified: the app has no network code of its own).
- [x] Add hands-free fall-alert voice for "I'm okay" and "Call for help". It listens only after Theia stops speaking; only a plain "I'm okay" cancels, and "I'm not okay", "help" or pain open the handoff. Verified after returning from Emergency help.
- [x] Add regression tests: `UserSettingsTests`, `SetupFlowTests`, `DisclaimerTests`, `FallAlertVoiceTests`, the Scenario 4 route test and two `DemoModelTests` fixes.
- [x] Fix false off-route warnings with radio-map positioning, and add a presenter key hint showing which arrow to press (#26).
- [x] Add `LiveScenarioTests`: the four demo scenarios plus the first-launch disclaimer and Settings, run end to end (#27).
- [x] Say which way to turn ("Turn around.", left or right) when a recalculated route starts in a different direction (#27), even when the presenter presses keys quickly (#28).

## 4. Documentation finished

### Process Specification — 15%

- [x] Model the team's own requirements engineering process, not application behavior, using formal IDEF0 and/or UML tools.
- [x] Create IDEF0 A-0 context and A0 decomposition diagrams; define inputs, controls, outputs and mechanisms (ICOM).
- [x] Show the Phase I → Phase II relationship and briefly describe each process activity.
- [x] Include original modeling source files.

### Vision & Scope Document — 15%

- [x] Complete the document using `vision_rup_templateA.doc` or `Vision and Scope Template-B.docx`.
- [x] Describe the broader product family and future applications.
- [x] Define the initial release scope based on the actual prototype.

### WRS — 30% (parts finished in version 1.2.0, December 13)

- [x] Read the KAOS tutorial; create required Goal and Responsibility models and at least one Obstacle model (WRS 3.2.1, 3.2.2 and 3.2.3).
- [x] Place KAOS models in the proper sections of the original WRS template (section 3.2).
- [x] Complete 3.3.1 — Architecture; 3.3.4 — Sensors and Feasibility; 3.3.5 — Privacy and Disclaimer; and 3.3.6 — Functional Requirement Specification.
- [x] Consolidate safety and technical feasibility requirements; merge duplicate issues (version 1.2.0 merged the duplicate section 2 issues and added 2.3.6 and 2.3.7).
- [x] Add a prototype overview, speech commands, spoken prompts and a user manual (section 4), and a traceability table (section 5).

### Final Project Plan — 10% (updated December 13)

- [x] Update cover date and revision history (cover 12/13/26; entries through 12/12).
- [x] Update development tools and automated testing information (Phase II tools and "automated testing of the prototype" in the plan). It does not give a test count; optional.

## 5. GitHub repository finished

- [x] Fix root README document links and describe the actual prototype (PR #25). The README's Phase II table lists the repository documents (`AI-Usage.pdf`, `Process-Specification.pdf`, `Vision-and-Scope.docx.pdf`, WRS, Project Plan).
- [x] AI-usage Google Doc link: not needed. Nothing has to link to Google Drive; the documents are in the repository.
- [x] Update `TheiaDemo/ASSUMPTIONS.md` for two-floor routing, actual positioning logic, supported voice screens, sensors, settings, privacy and simulation boundaries.
- [x] Update `TheiaDemo/README.md` with the four final scenarios and expand its requirements coverage table (PR #25).
- [x] Resolve missing checkpoint #22 (floor plan readability) and add checkpoints 24 and 25.
- [x] Confirm the final test count: 213 tests, 0 failures.

*Basis: a review of the Phase II PDFs on `main` on December 13 (text extracted and read; images such as the KAOS models and screenshots were not inspected, apart from the Process Specification diagrams), the November 30 instructor demo announcement, and pull requests #25–#28.*
