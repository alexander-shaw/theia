# Theia — Remaining Phase II Work

**Presentation:** Friday, December 11, 2026, at 12:20 PM  
**Final submission:** Sunday, December 13, 2026

The prototype is largely complete, with **171 passing unit tests**. Most remaining work is documentation, requirements modeling, traceability, and presentation consistency.

## 1. Deliverable status

| Deliverable | Weight | Status |
| --- | ---: | --- |
| Final Project Plan | 10% | Incomplete |
| Process Specification | 15% | Missing |
| Vision Document | 15% | Missing |
| WRS | 30% | Incomplete |
| Presentation and Prototype | 30% | Needs revision |

## 2. Before Friday's presentation

### Presentation

- [ ] Standardize the four scenarios across the slides, WRS, README and demo.
- [ ] Add a scenario assessment slide covering implementation, simulation and limitations.
- [ ] Add slides covering architecture, sensors, feasibility and safety.
- [ ] Correct slide inconsistencies and typos.

### Prototype

- [ ] Fix the fall-alert cancellation bug.
- [ ] Implement voice commands on the fall-alert screen or correct its wording.
- [ ] Fix the spoken emergency command.
- [ ] Add a minimal caretaker setup screen.
- [ ] Add a privacy/HIPAA disclaimer screen.
- [ ] Correct misleading emergency-call wording.
- [ ] Rehearse the complete demo.

### Optional prototype improvements

- [ ] Add haptic feedback.
- [ ] Add motion-sensor fall detection.

### Recommended presentation scenarios

| # | Scenario |
| --- | --- |
| 1 | Navigation and voice interaction |
| 2 | Fall detection and assistance |
| 3 | Obstacle handling |
| 4 | Caretaker setup |

Demonstrate rerouting, signal loss and multi-floor navigation as extensions of Scenario 1.

## 3. Before Sunday's submission

### Process Specification — 15%

- [ ] Create an IDEF0 A-0 context diagram.
- [ ] Create an IDEF0 A0 decomposition diagram.
- [ ] Define inputs, controls, outputs and mechanisms (ICOM).
- [ ] Show the relationship between Phase I and Phase II.
- [ ] Write descriptions of each process activity.
- [ ] Include original modeling source files.

### Vision Document — 15%

- [ ] Complete the document using an approved course template.
- [ ] Describe the broader product family and future applications.
- [ ] Define the initial release scope based on the actual prototype.

### WRS — 30%

- [ ] Create KAOS goal, responsibility and obstacle models.
- [ ] Place KAOS models in the correct WRS sections.
- [ ] Complete 3.3.1 — Architecture.
- [ ] Complete 3.3.4 — Sensors and Feasibility.
- [ ] Complete 3.3.5 — Privacy and Disclaimer.
- [ ] Complete 3.3.6 — Functional Requirement Specification.
- [ ] Rebuild complete bidirectional requirements traceability.
- [ ] Add missing requirements and referenced requirement IDs.
- [ ] Document implemented, simulated and future sensor capabilities.
- [ ] Update multi-floor navigation, rerouting and voice requirements.
- [ ] Consolidate safety and technical feasibility requirements.
- [ ] Merge duplicate issues and identify missing-requirement issues.
- [ ] Replace Phase I Figma mockups with actual prototype screenshots and a refined user manual.
- [ ] Remove outdated Phase I content.
- [ ] Correct cover, terminology, placeholders and template structure.

### Final Project Plan — 10%

- [ ] Update cover date and revision history.
- [ ] Update development tools and automated testing information.
- [ ] Resolve conflicting deliverable dates.
- [ ] Update deliverables table and Phase II success criteria.

### AI Usage Report

- [ ] Document Phase II AI usage.
- [ ] Disclose AI-assisted prototype development.
- [ ] Document prompts, requirements, checkpoints, testing and human review.
- [ ] Verify existing prompt and response screenshots.

### GitHub Repository and Submission

- [ ] Fix root README document links.
- [ ] Update root README to reflect the completed prototype.
- [ ] Update `ASSUMPTIONS.md`.
- [ ] Expand the prototype requirements table.
- [ ] Resolve missing checkpoint #22.
- [ ] Identify or rename the Phase II deliverables folder.
- [ ] Commit KAOS and IDEF0 modeling source files.
- [ ] Review whether course reference materials belong in the repository.
- [ ] Submit the repository URL and final commit hash.

## 4. WRS traceability

The traceability matrix must cover the entire chain in both directions:

**Problem ↔ Goal ↔ Objective ↔ Functional / Non-functional Requirement ↔ Functional Requirement Specification ↔ Prototype Feature**

The missing Functional Requirement Specification and incomplete traceability were both flagged by the instructor in Phase I and remain unresolved.

## 5. Priority summary

| Priority | Work |
| --- | --- |
| P0 — Before presentation | Prototype bug fixes, scenario consistency, presentation slides |
| P1 — Critical | Process Specification, Vision Document, KAOS models, Functional Requirement Specification, traceability |
| P2 — Required | Remaining WRS updates, Project Plan, AI Usage Report, repository documentation |
| P3 — Polish | Formatting, typos, optional sensors and additional features |

**The largest remaining risk is the documentation, not the prototype.** The Process Specification, Vision Document and WRS collectively account for 60% of the project grade.

*Based on the supplied project review. Priorities are recommendations; the repository and deliverables have not been independently reverified.*
