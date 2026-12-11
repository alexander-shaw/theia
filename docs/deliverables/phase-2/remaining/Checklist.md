# Theia — Remaining Phase II Work

**Live demo:** Friday, December 11, 2026, at 12:20 PM PST (20 minutes)  
**Final submission:** Sunday, December 13, 2026  
**Status:** December 11, 2026, morning (after pull requests #25–#28 were merged into `main`)

The live demo determines the prototype portion of the grade. Slides are not required. Scenario 4 is now **Recalculating Route**, as approved by the instructor per the team's update. Caretaker setup is no longer a demo scenario; Settings (language, distance unit, emergency contact) stays as supporting functionality.

## 1. Deliverable status

| Deliverable | Weight | Status |
| --- | --- | --- |
| Final Project Plan | 10% | Incomplete |
| Process Specification | 15% | Complete |
| Vision & Scope Document | 15% | Complete |
| WRS | 30% | Incomplete |
| Presentation and Prototype | 30% | Demo fixes merged into `main` (PRs #25–#28); on-screen rehearsal pending |

## 2. Friday's live demo — P0

### Demo requirements and preparation

- [ ] Prepare a brief reminder of the four AS-IS/TO-BE scenario pairs, incorporating instructor feedback.
- [ ] Demonstrate a running prototype addressing at least some aspects of each scenario; use distinct functionalities and users.
- [ ] Explain what is implemented, simulated or not supported in one sentence per scenario. The sentences are in the demo script; the assumptions are in `TheiaDemo/ASSUMPTIONS.md`.
- [x] Update the demo script (`TheiaDemo/README.md`, one walkthrough per scenario, each ending with what is implemented and simulated).
- [ ] Rehearse all four scenarios in the simulator within the 20-minute meeting.

No new slides are required. A scenario assessment slide, architecture slides and a presenter capability panel are optional aids, not mandatory deliverables. The November 30 announcement supersedes the earlier FAQ on slide requirements.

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

- [ ] Apply `WRS-Changes.md` (drafted: replacement Scenario 4 text, caretaker sections to revise, proposed IDs, content for 3.3.4 and 3.3.5).
- [ ] Replace Caretaker-Assisted Setup in section 3.1.6 with Recalculating Route; update the AS-IS/TO-BE pair, Laura's distinct use case and corresponding specifications.
- [ ] Revise caretaker issues 2.1.5 and 2.2.10 and FR-16 to match the final scope; retain valid settings requirements only if supported. Reconcile FR-17, NFR-09 and NFR-10 and any other missing or stale references without assigning conflicting IDs. `WRS-Changes.md` proposes FR-16 (rerouting), FR-17 (multi-floor), FR-18 (navigation voice commands), FR-19 (settings), FR-20 (disclaimer), NFR-09 (sensor feasibility and labelling) and NFR-10 (data minimization); the WRS owner decides.
- [ ] Read the KAOS tutorial; create required Goal and Responsibility models and at least one Obstacle model using the modeling tools. Object and Operation models are optional.
- [ ] Place KAOS models in the proper sections of the original WRS template (KAOS Tutorial, p. 39).
- [ ] Complete 3.3.1 — Architecture; 3.3.4 — Sensors and Feasibility; 3.3.5 — Privacy and Disclaimer; and 3.3.6 — Functional Requirement Specification.
- [ ] Rebuild complete bidirectional traceability; add missing requirements, specifications and referenced IDs.
- [ ] Document implemented, simulated and future sensor capabilities; update multi-floor navigation, rerouting, voice, settings and data-minimization requirements to match actual behavior.
- [ ] Consolidate safety and technical feasibility requirements; merge duplicate issues and identify missing-requirement issues.
- [ ] Replace Phase I Figma mockups with actual prototype screenshots and a refined user manual.
- [ ] Update and incorporate Phase I contents using the original template; remove stale statements and correct cover, terminology, placeholders and structure.

## 5. Before Sunday's submission — finalization

### Final Project Plan — 10%

- [ ] Update cover date and revision history.
- [ ] Update development tools and automated testing information.
- [ ] Resolve conflicting deliverable dates; update deliverables table and Phase II success criteria.

### AI Usage Report

- [ ] Document Phase II AI usage and AI-assisted prototype development.
- [ ] Document prompts, requirements, checkpoints, testing and human review.
- [ ] Verify existing prompt and response screenshots.

### GitHub Repository and Submission

- [x] Fix root README document links and describe the actual prototype (PR #25).
- [ ] Add the real AI-usage Google Doc link to the root README (the old link pointed at the WRS doc and was removed).
- [x] Update `TheiaDemo/ASSUMPTIONS.md` for two-floor routing, actual positioning logic, supported voice screens, sensors, settings, privacy and simulation boundaries.
- [x] Update `TheiaDemo/README.md` with the four final scenarios and expand its requirements coverage table (PR #25). Revisit once the WRS defines the new IDs.
- [x] Resolve missing checkpoint #22 (floor plan readability) and add checkpoints 24 and 25.
- [ ] Record the final test count (213 test functions now; confirm with a full run), commit and known limitations at submission.
- [ ] Keep all final work products in a repository folder named `Phase II`; include README links to any shared Google Drive/OneDrive writing locations if used.
- [ ] Commit KAOS and IDEF0 modeling source files; review whether course reference materials belong in the repository.
- [ ] Verify final files and links, commit and push all work, and submit only the repository URL and final commit hash in the dropbox. One submission per team.

## 6. WRS traceability and priorities

**Problem ↔ Goal ↔ Objective ↔ Functional / Non-functional Requirement ↔ Functional Requirement Specification ↔ Prototype Feature**

The missing Functional Requirement Specification and incomplete traceability were flagged in Phase I and remain unresolved in the last review.

| Priority | Work |
| --- | --- |
| P0 — Before demo | On-screen rehearsal of the four scenario flows, microphone check (PR #25 is merged) |
| P1 — Critical | KAOS models, functional specifications and traceability |
| P2 — Required | Remaining WRS changes, Project Plan, AI Usage Report and final repository submission |
| P3 — Enhancements | Additional sensors, expanded voice coverage, presenter panel and polish, as time permits |

The Process Specification, Vision & Scope and WRS collectively account for **60%** of the project grade. The WRS is the remaining deliverable in this group.

*Basis: original Checklist, November 30 instructor demo announcement, Phase II final submission requirements and pull requests #25–#28. Test count verified locally on December 10: 198 passing, 0 failing; #27 and #28 have since added tests, bringing the total to 213 test functions. The team chose Settings only (no caretaker wizard). Requirement IDs in `WRS-Changes.md` are proposals until the WRS defines them.*
