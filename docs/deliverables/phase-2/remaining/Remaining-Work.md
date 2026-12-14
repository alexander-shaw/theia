# Theia — Remaining Phase II Work

Only open and in-progress items. Everything finished is in [Completed.md](Completed.md).

**Final submission:** Sunday, December 13, 2026
**Last updated:** December 13, 2026, after reviewing the WRS (version 1.2.0), Project Plan, Process Specification, Vision and Scope, slides and AI Usage Report on `main`

## 1. Deliverables still open

| Deliverable | Weight | Status |
| --- | --- | --- |
| WRS | 30% | In progress. Version 1.2.0 (December 13) added KAOS models, architecture, sensors, privacy, the FRS, traceability and the prototype manual. **Scenario 4 is still Caretaker-Assisted Setup**, and rerouting has no requirement of its own. See section 2 |
| Final Project Plan | 10% | In progress. Updated December 13 (cover date, revision history, tools). Deliverable dates not re-checked |
| AI Usage Report | — | Not updated for Phase II prototype development |

## 2. WRS (30%) — all changes needed

The prototype and the demo use **Settings only** (no caretaker role) and **Recalculating Route** as Scenario 4. The WRS does not yet say that. The drafted replacement text and proposed IDs are in section 8 below; requirement IDs stay proposals until the WRS owner defines them.

### A. Scenario 4: Recalculating Route

- [ ] Replace **Scenario 4 - Caretaker-Assisted Initial Setup** in section 3.1.6 with **Recalculating Route** (Laura, guide dog, Room 302 to Room 102). Use the AS-IS/TO-BE text in section 8.1.
- [ ] Change its related requirements to FR-04, FR-06, FR-07, FR-08, FR-10, FR-15, the new rerouting and multi-floor requirements (section C below), NFR-03 and NFR-06. It now cites FR-16 and FR-17.
- [ ] Rename the scenario in section 4.3 of the manual. "Scenario 4: Initial Configuration and Settings (Independent or Caretaker-Assisted)" should become a Settings section, and the user manual should get a Recalculating Route walkthrough.

### B. Remove the caretaker role (Settings only)

- [ ] 2.1.5 Caretaker Responsibilities and Initial Configuration: change the decision from consent-based caretaker assistance to Settings (language, distance unit and emergency contact, changed from Home at any time; no wizard, no caretaker role; caretaker setup is future work).
- [ ] 2.2.8 Caretaker-Assisted Configuration: merge into 2.1.5 or rename it "Settings and emergency contact". (Section 8.2 calls it 2.2.10; the WRS numbers it 2.2.8.) Update the table of contents entries.
- [ ] 3.1.1 P-09, 3.1.2 G-09 and 3.1.4 FO-09 ("Provide consent-based caretaker assistance"): reword around configurable settings the user controls.
- [ ] 3.1.3 stakeholders and the text near it that says caretakers may assist and "the application may support caretaker-assisted initial configuration": change to "family members or caretakers may help the user enter settings; they have no separate role or access in the app".
- [ ] 3.2 KAOS: G-09 "Achieve [Consent-Based Initial Configuration]" (Figure 10) and the Responsibility model's Caretaker agent (Figure 12) need the same change, and the goal-model text that mentions caretaker assistance.
- [ ] FR-16: remove "independently or with consent-based caretaker assistance".
- [ ] Check 4.1 (it says a dedicated caretaker role or consent gate "is not yet implemented"), the line about "no dedicated caretaker consent gate" in the appendix, and the traceability row for P-09, so all say the same thing.

### C. Requirements the prototype has that the WRS lacks

The WRS defines FR-01 to FR-17 and NFR-01 to NFR-10. FR-16 is configuration, FR-17 is the disclaimer, and NFR-09 and NFR-10 are the disclosure and privacy rules. Add (final IDs are the WRS owner's decision):

- [ ] **Rerouting:** detect that the user is about three steps off the route for three updates in a row, say "Off route. Recalculating.", and plan a new route from the current location, including from inside a wrong room; say "Turn around." (or left or right) when the new route starts the other way.
- [ ] **Multi-floor routing:** replace the "Note on multi-floor navigation" under 3.3.2 with a real requirement: routes between floors by elevator or stairs, say which and in which direction, and confirm the new floor.
- [ ] **Navigation voice commands:** "where am I", "repeat", "stop", "emergency" and a new destination name (FR-12 covers only repeating the instruction).
- [ ] **FR-14 (fall alert):** add that the alert listens hands-free after Theia stops speaking, that only a plain "I'm okay" cancels, and that "I'm not okay", "help" or pain open the Phone handoff.
- [ ] Check NFR-09 and NFR-10 against section 8.3: simulated inputs are labelled as simulated; location, settings and the emergency contact stay on the device; the contact's name and number are kept out of logs; spoken audio may be processed by Apple's speech recognition.
- [ ] Update the Functional Requirement Specification (3.3.6) for every new or changed requirement.

### D. Traceability (section 5)

- [ ] Add rows for the new rerouting, multi-floor and voice-command requirements, from Problem and Goal through Objective and Requirement to the specification and prototype feature.
- [ ] Update the P-09, G-09 and FO-09 rows after the caretaker change.
- [ ] Check both directions: every problem reaches a prototype feature, and every requirement and specification traces back to a problem.
- [ ] Add the missing requirement-to-specification links and any referenced IDs that are not defined.

### E. Stale text

- [ ] Appendix A: "The project remains scheduled for the October 18, 2026 Phase I final submissions." is stale.
- [ ] Check the "Phase I" wording section 8.2 lists for 2.1.3, 2.2.4, 2.2.7, FR-13, FR-14 and Appendix A; update to Phase II where it is wrong. (Not re-verified in version 1.2.0.)
- [ ] Section 4: check that it has real prototype screenshots, not only text descriptions of the 16 screens. Remove or relabel the Phase I Figma reference in the references list.
- [ ] Add a revision-history entry and bump the version when these changes are done.

## 3. Final Project Plan (10%)

- [ ] Resolve conflicting deliverable dates; update the deliverables table and Phase II success criteria. Not re-checked: the plan still lists Phase II deliverables dated 12/8 and 12/10 while submission is 12/13.

## 4. AI Usage Report

- [ ] Document Phase II AI usage and AI-assisted prototype development. `AI-Usage.pdf` still holds the Phase I disclosures; the only change is Johanna's "And, also for Phase II". No entry covers Claude-assisted prototype development, although the Process Specification names Claude as a development tool.
- [ ] Document prompts, requirements, checkpoints, testing and human review.
- [ ] Verify existing prompt and response screenshots.

## 5. GitHub repository and submission

- [ ] Keep all final work products in the repository, in a folder named `Phase II` if the course requires that exact name (they are in `docs/deliverables/phase-2` now).
- [ ] Commit KAOS source files if the course requires them (none are in the repository, only images in the WRS); review whether course reference materials belong in the repository. The IDEF0 `.drawio` is committed. Optional: rename `Vision-and-Scope.docx.pdf` (double extension).
- [ ] Record the final commit and known limitations at submission.
- [ ] Verify final files and links, commit and push all work, and submit only the repository URL and final commit hash in the dropbox. One submission per team.

## 6. Optional

- [ ] Slides: `Slides.pdf` still has a leftover "Voice Interaction VOID" slide 8, the typo "tells the Laura" on slide 5, and a Laura wrong turn that does not match the Room 302 to Room 102 route. Slides are not required.
- [ ] Process Specification: the PDF has no cover page (title, team, date).
- [ ] Add haptics for turn warnings, arrival, obstacles, fall alerts and signal loss. (Not started.)
- [ ] Add Core Motion acceleration-spike detection and tests with fake samples; retain the simulator F-key trigger. Real-device behavior must be verified or labeled untested. (Not started.)
- [ ] Extend voice commands to Arrival, Confirm, Emergency help and other screens. Today voice works on Speak destination, navigation and the fall alert. (Not started.)
- [ ] Add a presenter capability panel; run a VoiceOver rehearsal; record remaining accessibility or sensor limitations. (Not started.)

These are prototype improvements, not required by the November 30 announcement. `ASSUMPTIONS.md` and the WRS (3.3.4) list haptics and motion-sensor fall detection as not yet implemented; update both if either is added.

## 7. Priorities

| Priority | Work |
| --- | --- |
| P1 — Critical | WRS Scenario 4 (Recalculating Route), the caretaker issues and FR-16, new rerouting and multi-floor requirements, then traceability |
| P2 — Required | Stale WRS appendix text, AI Usage Report for Phase II, and the final repository submission |
| P3 — Enhancements | Additional sensors, expanded voice coverage, presenter panel and polish, as time permits |

The Process Specification, Vision & Scope and WRS together are **60%** of the project grade. The WRS is the one deliverable in that group still open: it is mostly written but not consistent with the prototype. WRS traceability runs Problem ↔ Goal ↔ Objective ↔ Functional / Non-functional Requirement ↔ Functional Requirement Specification ↔ Prototype Feature.

## 8. Reference: drafted WRS changes

*Moved here from `WRS-Changes.md` (written December 10 against WRS version 1.1 and the prototype on branch `prototype/phase-2-requirements`). Version 1.2.0 of the WRS, from December 13, has since done part of it:*

- *Section 8.4 is done: 3.3.4 (Sensors and Feasibility) and 3.3.5 (Privacy and Disclaimer) are written.*
- *Section 8.3 is partly out of date: the WRS now defines **FR-16** (settings, with caretaker wording) and **FR-17** (disclaimer) and **NFR-09** and **NFR-10** (disclosure and privacy), so the proposed IDs below clash. The rerouting, multi-floor and voice-command requirements still need IDs that do not collide (for example FR-18 onward). The WRS owner decides.*
- *Sections 8.1, 8.2 and 8.5 are still open; they are the checklist in section 2 above.*

The team chose **Recalculating Route** as Scenario 4 (approved by the instructor). Settings is now supporting functionality, not a scenario. The WRS still describes Caretaker-Assisted Setup as Scenario 4 and cites requirement IDs it never defines. The proposed IDs below are suggestions only; they become final when the WRS owner adds them to sections 3.3.2 and 3.3.3.

### 8.1 Scenario 4: replace Caretaker-Assisted Setup with Recalculating Route (section 3.1.6)

**Scenario 4: Recalculating Route** (draft text)

AS-IS:
Laura, who uses a guide dog, has a meeting in Room 102.
She knows the general way but takes a wrong turn.
She reaches the wrong room and has to backtrack to find the right one.

TO-BE:
Laura starts in Room 302 and asks Theia for Room 102, which is on another floor.
Theia tells her to walk out of the door and turn right toward the elevator, but she turns left.
After about three steps away from the route, Theia says "Off route. Recalculating." and gives a new route from where she is, even from inside a wrong room.
Theia guides her to the elevator, tells her to take it down to Floor 1, confirms "You are on Floor 1", and guides her to Room 102.
If the location signal is lost on the way, Theia tells her to stop walking and resumes once her location is found.

Related requirements: FR-04, FR-06, FR-07, FR-08, FR-10, FR-15, proposed FR-16, proposed FR-17, NFR-03, NFR-06.

This keeps the four scenarios different, as the instructor's November 30 announcement asks: Stevie (voice destination and turn-by-turn), Mary (fall and emergency), Bob (known obstacle), Laura (guide-dog user, wrong turn, rerouting across floors).

### 8.2 Caretaker material to revise

| Section | Now | Change to |
|---|---|---|
| 2.1.5 Caretaker Responsibilities and Initial Configuration | Option B: caretaker-assisted setup with consent | Keep the issue but change the decision: Settings lets the user (or someone helping them) set the language, distance unit and emergency contact from Home at any time. There is no setup wizard and no caretaker role in the app; caretaker-assisted setup is future work. |
| 2.2.10 Caretaker-Assisted Configuration | Duplicates 2.1.5 | Merge into 2.1.5, or rename "Settings and emergency contact" with the decision above. |
| 3.1.1 P-09, 3.1.2 G-09, 3.1.4 FO-09 | Caretaker configuration | Reword around configurable settings: "Users need to set their language, distance unit and emergency contact, and keep control of them." |
| 3.1.3 stakeholders | "Caretakers who may assist users with initial configuration" | "Family members or caretakers who may help the user enter settings; they have no separate role or access in the app." |
| 3.1.3 and 2.2.5 | "The current prototype demonstrates single-floor indoor navigation"; multi-floor is "a planned capability for Phase II" | The prototype has two floors joined by an elevator and stairs; routes cross floors and Theia confirms the new floor. |
| 2.1.3, 2.2.4, 2.2.7, FR-13, FR-14, Appendix A | "Phase I", "October 18 Phase I submission" | Update to Phase II. |

### 8.3 Requirement IDs cited but not defined

The scenarios cite FR-16, FR-17, NFR-09 and NFR-10, but section 3.3.2 stops at FR-15 and section 3.3.3 at NFR-08. Proposed definitions, matching what the prototype does:

| Proposed ID | Requirement | Prototype evidence |
|---|---|---|
| FR-16 [Must] | The system shall detect when the user has left the planned route (about three steps away for three consecutive updates), announce "Off route. Recalculating.", and plan a new route from the user's current location. | Scenario 4; `NavigationSession.positionUpdated`; FloorsAndReroutingTests |
| FR-17 [Must] | The system shall plan routes between floors by elevator or stairs, tell the user which to take and in which direction, and confirm the new floor after the transition. | Room 302 to Room 102; FloorsAndReroutingTests |
| FR-18 [Should] | During navigation the system shall accept the voice commands "where am I", "repeat", "stop", "emergency" and a new destination name. | VoiceCommandTests |
| FR-19 [Should] | The system shall let the user review and change the spoken language, distance unit (steps, feet or meters) and emergency contact, confirm each change aloud, save the settings on the device, and use the distance unit in spoken directions and the contact in the Phone handoff. | Home > Settings; SetupFlowTests, UserSettingsTests |
| FR-20 [Must] | On first launch, and on request from Home, the system shall show and read a disclaimer stating that Theia is an educational prototype, not a medical device and not a HIPAA-covered service, that it cannot guarantee fall detection or a call connection, and that location and settings stay on the device. The user acknowledges it before using the app. | DisclaimerTests |
| NFR-09 [Must] | Sensor-dependent capabilities shall be used only where the device supports them; simulated inputs (beacon signals, falls, the Phone app) shall be labelled as simulated in the app and in the documentation. | `ASSUMPTIONS.md` sensor table; footer on every screen; SIMULATED badge |
| NFR-10 [Must] | Location, settings and the emergency contact shall be stored on the device only and never transmitted by the app; the emergency contact's name and number shall not appear in logs. | SetupFlowTests.testContactDetailsNeverReachTheEventLog; no network code |

Also update FR-14 to say the user can **say** "I'm okay" or "Call for help", that the alert listens hands-free, and that only a plain "I'm okay" cancels it (FallAlertVoiceTests).

### 8.4 Sections 3.3.4 and 3.3.5 (currently empty)

**3.3.4 Sensor Utilization and Technical Feasibility.** Use the sensor table in `TheiaDemo/ASSUMPTIONS.md`: microphone and speaker are implemented; Bluetooth beacon ranging is simulated with a radio model; accelerometer fall detection and haptics are not yet implemented; compass, barometer, camera and light sensor are not supported and are future work. State the technical-feasibility reasoning for each.

**3.3.5 Privacy and Disclaimer.** Quote the disclaimer text from `TheiaDemo/TheiaDemo/Engine/Disclaimer.swift`. Note that spoken commands go to Apple's speech recognition, which may run on Apple's servers, so "no data leaves the device" is true of location, settings and the contact, but not of voice audio.

### 8.5 Traceability (section 5)

Add the rows for P-07 to P-09, G-07 to G-09, FO-07 to FO-09, NFO-05 to NFO-08 and the proposed FR-16 to FR-20, NFR-09 and NFR-10, through to the Functional Requirement Specification (3.3.6) and the prototype feature. The "Requirements coverage" tables in `TheiaDemo/README.md` give the prototype feature and test for each requirement.
