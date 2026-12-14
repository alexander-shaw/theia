# Theia — Remaining Phase II Work

**Live demo:** Friday, December 11, 2026, at 12:20 PM PST (20 minutes)  
**Final submission:** Sunday, December 13, 2026  
**Status:** December 13, 2026, evening, after reviewing the new WRS (version 1.2.0), Project Plan, Process Specification, Vision and Scope, slides and AI Usage Report on `main`

The live demo determines the prototype portion of the grade. Slides are not required. Scenario 4 is now **Recalculating Route**, as approved by the instructor per the team's update. Caretaker setup is no longer a demo scenario; Settings (language, distance unit, emergency contact) stays as supporting functionality.

## 1. Deliverable status

| Deliverable | Weight | Status |
| --- | --- | --- |
| Final Project Plan | 10% | Updated December 13 (cover date, revision history, tools). Still shows the `{Placeholder}` team name; deliverable dates not re-checked |
| Process Specification | 15% | Complete (`Process Specification.pdf` with the A-0 and A0 diagrams; editable `.drawio` source) |
| Vision & Scope Document | 15% | Complete (`Vision-and-Scope.docx.pdf`, version 1.0, December 11) |
| WRS | 30% | Version 1.2.0 (December 13) added KAOS models, architecture, sensors, privacy, FRS, traceability and the prototype manual. **Scenario 4 is still Caretaker-Assisted Setup**, and rerouting has no requirement of its own |
| AI Usage Report | — | Not updated for Phase II prototype development |
| Presentation and Prototype | 30% | Prototype merged into `main` (PRs #25–#28); live demo was scheduled for December 11 |

## 2. Friday's live demo — P0

### Demo requirements and preparation

- [ ] Prepare a brief reminder of the four AS-IS/TO-BE scenario pairs, incorporating instructor feedback.
- [ ] Demonstrate a running prototype addressing at least some aspects of each scenario; use distinct functionalities and users.
- [ ] Explain what is implemented, simulated or not supported in one sentence per scenario. The sentences are in the demo script (`docs/references/Script-Demo.md`); the assumptions are in `TheiaDemo/ASSUMPTIONS.md`.
- [x] Update the demo script (`TheiaDemo/README.md`, one walkthrough per scenario, each ending with what is implemented and simulated).
- [ ] Rehearse all four scenarios in the simulator within the 20-minute meeting.

`Slides.pdf` (December 13) still has a leftover "Voice Interaction VOID" slide 8, the typo "tells the Laura" on slide 5, and a Laura wrong turn that does not match the Room 302 to Room 102 route; fix or ignore, since slides are not required. No new slides are required. A scenario assessment slide, architecture slides and a presenter capability panel are optional aids, not mandatory deliverables. The November 30 announcement supersedes the earlier FAQ on slide requirements.

### Final demo scenarios

| # | Scenario | Demonstration |
| --- | --- | --- |
| 1 | Navigation and voice interaction | Stevie: speak a destination and follow spoken directions. |
| 2 | Fall detection and assistance | Mary: trigger a simulated fall; demonstrate cancellation and emergency handoff. |
| 3 | Obstacle handling | Use the existing scenario's user; demonstrate obstacle warning and response. |
| 4 | Recalculating Route | Laura, using a guide dog: take a wrong turn on a distinct route (e.g., Room 302 to Room 102); show off-route detection and recalculation. |

Signal-loss recovery and multi-floor routing can supplement Scenario 4. Laura's route is verified by a unit test (`testScenario4WrongTurnFromRoom302RecalculatesAndReachesRoom102`): wrong turn out of Room 302, "Off route. Recalculating.", elevator down, arrival at Room 102. `LiveScenarioTests` (#27) also runs all four scenarios as the demo script describes them, with the noisy radio and the presenter's key hints. After the recalculation Theia now says "Turn around." (or turn left or right) when the new route starts the other way. The scenarios still need a run-through on screen.

## 3. Prototype status and remaining work

### Done — pull requests #25–#28, merged into `main`

PR #25 (`prototype/phase-2-requirements`) was merged by Seth on December 11 (`62ac762`), with #26 merged into it first; #27 (`704b8cd`) and #28 (`8963d43`) followed. GitHub's build-and-test run passed on PR #25. The project now has 213 unit test functions (198 before #27 and #28); the full suite has not been re-run locally since #27.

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

### Remaining before the demo

- [x] Seth reviews PR #25 and merges it into `main` (merged December 11, 12:09 AM).
- [ ] Click through all four scenarios in the simulator (only the first-launch disclaimer has been checked on screen).
- [ ] Try the fall alert's hands-free voice with the Mac microphone.

### Planned enhancements — after core demo flows are stable

- [ ] Add haptics for turn warnings, arrival, obstacles, fall alerts and signal loss.
- [ ] Add Core Motion acceleration-spike detection and tests with fake samples; retain the simulator F-key trigger. Real-device behavior must be verified or labeled untested.
- [ ] Extend voice commands to Arrival, Confirm, Emergency help and other screens as applicable to the WRS.
- [ ] Add an optional presenter capability panel; run a VoiceOver rehearsal. Record any remaining accessibility or sensor limitations.

These are planned prototype improvements, not separately mandated demo features in the November 30 announcement. None is started. `ASSUMPTIONS.md` and `WRS-Changes.md` list haptics and motion-sensor fall detection as not yet implemented; update both if either is added.

## 4. Before Sunday's submission — documentation

### Process Specification — 15%

- [x] Model the team's own requirements engineering process, not application behavior, using formal IDEF0 and/or UML tools.
- [x] Create IDEF0 A-0 context and A0 decomposition diagrams; define inputs, controls, outputs and mechanisms (ICOM).
- [x] Show the Phase I → Phase II relationship and briefly describe each process activity.
- [x] Include original modeling source files.

### Vision & Scope Document — 15%

- [x] Complete the document using `vision_rup_templateA.doc` or `Vision and Scope Template-B.docx`.
- [x] Describe the broader product family and future applications.
- [x] Define the initial release scope based on the actual prototype.

### WRS — 30%

- [ ] Apply `WRS-Changes.md`. Partly applied: 3.3.1, 3.3.4, 3.3.5 and the FR/NFR additions are in version 1.2.0; the replacement Scenario 4 text and caretaker revisions are not.
- [ ] Replace Caretaker-Assisted Setup in section 3.1.6 with Recalculating Route; update the AS-IS/TO-BE pair, Laura's distinct use case and corresponding specifications. **Not done:** WRS 3.1.6 Scenario 4 is still Caretaker-Assisted Initial Setup (related FR-16, FR-17), and the manual in 4.3 still calls Settings Scenario 4.
- [ ] Revise caretaker issues 2.1.5 and 2.2.8 (the WRS numbers it 2.2.8, not 2.2.10) and FR-16 to match the final scope. **Not done:** both issues and FR-16 still require consent-based caretaker assistance, but the prototype has Settings only. Rerouting (off-route recalculation) and multi-floor routing have no FR (multi-floor is only a note under 3.3.2). Scenario 2 and 3 cite FR-17, which is now the disclaimer. The proposed FR-18 to FR-20 and NFR-09 and NFR-10 in `WRS-Changes.md` are not all reflected; the WRS owner decides the final IDs.
- [x] Read the KAOS tutorial; create required Goal and Responsibility models and at least one Obstacle model (WRS 3.2.1, 3.2.2 and 3.2.3 in version 1.2.0).
- [x] Place KAOS models in the proper sections of the original WRS template (section 3.2).
- [x] Complete 3.3.1 — Architecture; 3.3.4 — Sensors and Feasibility; 3.3.5 — Privacy and Disclaimer; and 3.3.6 — Functional Requirement Specification (version 1.2.0).
- [ ] Rebuild complete bidirectional traceability; add missing requirements, specifications and referenced IDs. Section 5 now has a Problem, Goal, Objective, Requirement and Prototype table, but it still lists P-09 "Initial setup & user control" and has no rerouting row; check both directions once Scenario 4 changes.
- [ ] Document implemented, simulated and future sensor capabilities (done in 3.3.4); update multi-floor navigation, rerouting, voice, settings and data-minimization requirements to match actual behavior (not done: see the FR items above).
- [x] Consolidate safety and technical feasibility requirements; merge duplicate issues (version 1.2.0 merged the duplicate section 2 issues and added 2.3.6 and 2.3.7).
- [ ] Replace Phase I Figma mockups with actual prototype screenshots and a refined user manual. Section 4 describes the 16 prototype screens, speech commands and a user manual in text; check that it has real screenshots. The Figma reference is still in the references list.
- [ ] Update and incorporate Phase I contents using the original template; remove stale statements and correct cover, terminology, placeholders and structure. Still open: the cover shows `CptS 484 Team 10 {Placeholder}`, and Appendix A still says the project "remains scheduled for the October 18, 2026 Phase I final submissions".

## 5. Before Sunday's submission — finalization

### Final Project Plan — 10%

- [x] Update cover date and revision history (cover 12/13/26; entries through 12/12).
- [x] Update development tools and automated testing information (Phase II tools and "automated testing of the prototype" in the plan). It does not give a test count; optional.
- [ ] Resolve conflicting deliverable dates; update deliverables table and Phase II success criteria. Not re-checked; the plan still lists Phase II deliverables dated 12/8 and 12/10 while submission is 12/13, and the cover still shows `Team 10: {Placeholder}`.

### AI Usage Report

- [ ] Document Phase II AI usage and AI-assisted prototype development. `AI-Usage.pdf` still holds the Phase I disclosures; the only change is Johanna's "And, also for Phase II". No entry covers Claude-assisted prototype development, although the Process Specification names Claude as a development tool.
- [ ] Document prompts, requirements, checkpoints, testing and human review.
- [ ] Verify existing prompt and response screenshots.

### GitHub Repository and Submission

- [x] Fix root README document links and describe the actual prototype (PR #25).
- [ ] Add the real AI-usage Google Doc link to the root README (the old link pointed at the WRS doc and was removed). The README Phase II table now lists `AI-Usage.pdf`, `Process Specification.pdf` and `Vision-and-Scope.docx.pdf`.
- [x] Update `TheiaDemo/ASSUMPTIONS.md` for two-floor routing, actual positioning logic, supported voice screens, sensors, settings, privacy and simulation boundaries.
- [x] Update `TheiaDemo/README.md` with the four final scenarios and expand its requirements coverage table (PR #25). Revisit once the WRS defines the new IDs.
- [x] Resolve missing checkpoint #22 (floor plan readability) and add checkpoints 24 and 25.
- [ ] Record the final test count: the WRS appendix says 213 XCTest unit tests, which matches the 213 test functions in the code; confirm with a full run, and record the commit and known limitations at submission.
- [ ] Keep all final work products in a repository folder named `Phase II`; include README links to any shared Google Drive/OneDrive writing locations if used.
- [ ] Commit KAOS and IDEF0 modeling source files; review whether course reference materials belong in the repository. The IDEF0 `.drawio` is committed; no KAOS source files are in the repository (only images in the WRS PDF). Optional: rename `Process Specification.pdf` (has a space) and `Vision-and-Scope.docx.pdf` (double extension).
- [ ] Verify final files and links, commit and push all work, and submit only the repository URL and final commit hash in the dropbox. One submission per team.

## 6. WRS traceability and priorities

**Problem ↔ Goal ↔ Objective ↔ Functional / Non-functional Requirement ↔ Functional Requirement Specification ↔ Prototype Feature**

The missing Functional Requirement Specification and incomplete traceability were flagged in Phase I. WRS 1.2.0 adds a Functional Requirement Specification (3.3.6) and a traceability table (section 5); both still need to match the final Scenario 4 and the new requirements.

| Priority | Work |
| --- | --- |
| P0 — Before demo | Done or past (December 11): on-screen rehearsal of the four scenario flows and the microphone check were never recorded here |
| P1 — Critical | WRS Scenario 4 (Recalculating Route), caretaker issues and FR-16, a rerouting and multi-floor FR, then traceability |
| P2 — Required | Placeholder team name (WRS, Project Plan, README), stale WRS appendix text, AI Usage Report for Phase II, and the final repository submission |
| P3 — Enhancements | Additional sensors, expanded voice coverage, presenter panel and polish, as time permits |

The Process Specification, Vision & Scope and WRS collectively account for **60%** of the project grade. The WRS is the remaining deliverable in this group, now mostly written but not consistent with the prototype.

*Basis: original Checklist, a review of the Phase II PDFs on `main` on December 13 (text extracted and read; images such as the KAOS models and screenshots were not inspected, apart from the Process Specification diagrams), November 30 instructor demo announcement, Phase II final submission requirements and pull requests #25–#28. Test count verified locally on December 10: 198 passing, 0 failing; #27 and #28 have since added tests, bringing the total to 213 test functions. The team chose Settings only (no caretaker wizard). Requirement IDs in `WRS-Changes.md` are proposals until the WRS defines them.*
