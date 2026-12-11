# WRS changes needed to match the prototype

*For the WRS owner. Status: December 10, 2026. Based on WRS version 1.1 (December 10) and the prototype on branch `prototype/phase-2-requirements`.*

The team chose **Recalculating Route** as Scenario 4 (approved by the instructor). Settings is now supporting functionality, not a scenario. The WRS still describes Caretaker-Assisted Setup as Scenario 4 and cites requirement IDs it never defines. The proposed IDs below are suggestions only; they become final when the WRS owner adds them to sections 3.3.2 and 3.3.3.

## 1. Scenario 4: replace Caretaker-Assisted Setup with Recalculating Route (section 3.1.6)

**Scenario 4: Recalculating Route**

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

## 2. Caretaker material to revise

| Section | Now | Change to |
|---|---|---|
| 2.1.5 Caretaker Responsibilities and Initial Configuration | Option B: caretaker-assisted setup with consent | Keep the issue but change the decision: Settings lets the user (or someone helping them) set the language, distance unit and emergency contact from Home at any time. There is no setup wizard and no caretaker role in the app; caretaker-assisted setup is future work. |
| 2.2.10 Caretaker-Assisted Configuration | Duplicates 2.1.5 | Merge into 2.1.5, or rename "Settings and emergency contact" with the decision above. |
| 3.1.1 P-09, 3.1.2 G-09, 3.1.4 FO-09 | Caretaker configuration | Reword around configurable settings: "Users need to set their language, distance unit and emergency contact, and keep control of them." |
| 3.1.3 stakeholders | "Caretakers who may assist users with initial configuration" | "Family members or caretakers who may help the user enter settings; they have no separate role or access in the app." |
| 3.1.3 and 2.2.5 | "The current prototype demonstrates single-floor indoor navigation"; multi-floor is "a planned capability for Phase II" | The prototype has two floors joined by an elevator and stairs; routes cross floors and Theia confirms the new floor. |
| 2.1.3, 2.2.4, 2.2.7, FR-13, FR-14, Appendix A | "Phase I", "October 18 Phase I submission" | Update to Phase II. |

## 3. Requirement IDs cited but not defined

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

## 4. Sections 3.3.4 and 3.3.5 (currently empty)

**3.3.4 Sensor Utilization and Technical Feasibility.** Use the sensor table in `TheiaDemo/ASSUMPTIONS.md`: microphone and speaker are implemented; Bluetooth beacon ranging is simulated with a radio model; accelerometer fall detection and haptics are not yet implemented; compass, barometer, camera and light sensor are not supported and are future work. State the technical-feasibility reasoning for each.

**3.3.5 Privacy and Disclaimer.** Quote the disclaimer text from `TheiaDemo/TheiaDemo/Engine/Disclaimer.swift`. Note that spoken commands go to Apple's speech recognition, which may run on Apple's servers, so "no data leaves the device" is true of location, settings and the contact, but not of voice audio.

## 5. Traceability (section 5)

Add the rows for P-07 to P-09, G-07 to G-09, FO-07 to FO-09, NFO-05 to NFO-08 and the proposed FR-16 to FR-20, NFR-09 and NFR-10, through to the Functional Requirement Specification (3.3.6) and the prototype feature. The "Requirements coverage" tables in `TheiaDemo/README.md` give the prototype feature and test for each requirement.
