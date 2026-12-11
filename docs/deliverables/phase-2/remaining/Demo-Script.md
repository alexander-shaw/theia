# Theia Live Demo: Script and Reference Notes

**When:** Friday, December 11, 2026, 12:20 PM PST, on Zoom, 20 minutes
**What the instructor asked for (November 30 announcement):**
1. A short reminder of the four AS-IS/TO-BE scenarios. Slides are not required.
2. A live demo of the prototype handling at least part of each scenario.
3. Scenarios that differ from each other: different functions and different users.

The prototype grade is decided in this meeting. The written submission is due Sunday, December 13.

## Time plan (20 minutes)

| Time | Part |
|---|---|
| 0:00–2:00 | Opening, then a recap of the four scenarios |
| 2:00–5:00 | Scenario 1: Stevie, classroom directions with voice |
| 5:00–8:30 | Scenario 2: Mary, fall assistance |
| 8:30–11:00 | Scenario 3: Bob, known obstacle |
| 11:00–15:00 | Scenario 4: Laura, recalculating the route |
| 15:00–20:00 | Questions |

Scenarios 2 and 4 need the most hands-on work (fall timing, then walking the wrong way and riding the elevator). Rehearse both twice.

## Before 12:20

- [ ] Check out the PR #25 branch (`prototype/phase-2-requirements`), or `main` if it has been merged after Seth's approval. The automated build and tests on GitHub passed.
- [ ] In Xcode, run the **TheiaDemo** scheme on the **iPad Pro 13-inch** simulator and rotate it to landscape (**Cmd+Left Arrow**). Theia appears on the left, the presenter on the right.
- [ ] Simulator menu: turn on **I/O > Keyboard > Connect Hardware Keyboard**. Click the phone screen once so the arrow keys go to the app, not to Xcode.
- [ ] Microphone: when the Simulator asks, choose **Allow**. Try saying "Room 303", then a fall alert and "I'm okay". If recognition misbehaves, use the **Say …** buttons, which are the planned fallback.
- [ ] Optional: Home > **Settings** > **Change emergency contact** > **Fill in demo contact (simulated)** > **Save contact** > **Save settings**, so the Phone screen in Scenario 2 shows a name.
- [ ] Rehearse all four scenarios end to end. They are covered by unit tests, but nobody has clicked through them on screen yet; only the first-launch disclaimer has been checked.
- [ ] Choose the opening: to start on the privacy/HIPAA disclaimer, launch with `-resetSettings` or press **Show first-launch disclaimer** in the presenter.
- [ ] Slides, if used as a visual aid: Phase II `Slides.pdf` pages 2–5 only. Before using them:
  - Skip or delete page 8, a leftover "Voice Interaction" slide.
  - Fix "Theia tells the Laura" on page 5.
  - Page 5 shows Laura only taking a right turn. Either update it to the Room 302 → Room 102 route or describe that route out loud.
- [ ] Share the Simulator window on Zoom, and turn on "Share sound" so the instructor hears Theia speak.

## Opening (about 30 seconds)

> Theia is an indoor navigation app for blind and low-vision users. This is our Phase II prototype: a native iOS app running in the Simulator. On the left is what the user's phone shows; on the right is our presenter simulation, which plays the building, the beacons and the person walking. Theia never sees the person's true position. It works out where they are from simulated beacon signals, the way a real phone would.

If you opened on the disclaimer, add:

> On first launch Theia reads this disclaimer: it is an educational prototype, not a medical device and not a HIPAA-covered service, it cannot guarantee fall detection or a call, and location and settings stay on the phone.

Then press **I understand**.

## Scenario recap (about 1 minute)

| # | Scenario | User | AS-IS | TO-BE |
|---|---|---|---|---|
| 1 | Classroom directions with voice | Stevie | Knows a left turn is ahead but turns too early and hits the wall | Speaks his classroom, Theia confirms it and tells him when to turn |
| 2 | Fall assistance | Mary | Slips, falls and waits for someone to notice | Theia asks if she is okay and opens the Phone app if she asks for help or doesn't answer |
| 3 | Known obstacle | Bob | Can't judge where to turn and walks into a pillar | Theia knows where the pillar is and tells him to step around it |
| 4 | Recalculating route | Laura (guide dog) | Takes a wrong turn, reaches the wrong room and backtracks | Theia notices the wrong turn and plans a new route from where she is |

> Following your Phase I feedback, voice interaction is now part of Scenario 1, and the four scenarios cover different functions and different users.

## Scenario 1: Stevie, classroom directions with voice

1. Presenter: **Start at** Restroom, then **Reset**.
2. Theia: **Speak destination**, then say "Room 303". (Fallback: tap **Say "Room 303"**.)
3. Theia: "You said Room 303. Is this the room you want?" Press **Start navigation**.
4. Theia: "Walk 5 steps through the door. Then turn left." Walk **Up** out of the restroom, **Left** along the corridor, then **Down** through the door of Room 303.
   - Point out the arrow, the "Turn left in N steps" countdown and the progress bar.
   - "In 3 steps, turn left." and "Turn left now." are the fix for Stevie turning too early.
5. Optional: press **Voice command** and say "where am I".
6. Theia: "You have arrived at Room 303."

> **Real and simulated:** speech recognition, routing, turn warnings and arrival are real app logic. The beacon signals and the walking are simulated.

## Scenario 2: Mary, fall assistance

1. During any navigation, press **F** (or **Simulate fall**).
2. Theia: "Fall detected. Are you okay? I will open the phone in 30 seconds unless you say I'm okay."
3. Wait for Theia to finish speaking, then say "I'm okay". (Fallback: tap **I'm okay** or **Say "I'm okay"**.) The alert is cancelled.
4. Press **F** again and say "Call for help" (or "I'm not okay"), or let the countdown run out. Theia warns at 10 seconds.
5. Theia: "Opening the phone. You complete the call." The mock Phone screen shows the emergency contact.
6. Optional: during a countdown, press **Emergency help**, then **Go back**. The countdown is still running, because only "I'm okay" cancels.

> **Real and simulated:** the countdown, the spoken and touch replies, and the handoff are real. The fall is triggered by the presenter, and the Phone screen is a mock; no call is placed.

## Scenario 3: Bob, known obstacle

1. Presenter: **Start at** Main Entrance, then **Reset**.
2. Theia: navigate to **Meeting Room 310** (Browse rooms, or say it).
3. Walk **Up** the south hallway, turn **Right** at the central junction and walk east.
4. Theia: "Pillar ahead. Take 2 steps to the left. Then turn right." The screen shows **Obstacle ahead**.
5. Follow the bypass to arrive.

> **Real and simulated:** the guidance comes from the pillar's position recorded in the building map. Theia does not detect unknown or moving obstacles.

## Scenario 4: Laura, recalculating the route

1. Presenter: **Start at** Room 302, then **Reset**.
2. Theia: navigate to **Room 102**, which is on the other floor.
3. Theia: "Walk 5 steps through the door. Then turn right." Walk **Down** out of the room, then turn **Right** (east), the wrong way, and keep going.
4. After about three steps: "Off route. Recalculating." Theia gives a new route from where Laura is. Walking into a wrong room also works.
5. Follow the new route to the elevator. Theia: "… Then take the elevator down to Floor 1." Press **E**. Theia: "You are on Floor 1." The floor plan switches.
6. Arrive at Room 102.
7. Optional: turn **Beacon signal** off. Theia: "Location lost. Please stop walking." Turn it back on: "Location found. Resuming navigation."

> **Real and simulated:** off-route detection, rerouting, routing between floors and signal-loss recovery are real. The beacon signals, the walking and the elevator ride are simulated.

## If something goes wrong

| Problem | What to do |
|---|---|
| Arrow keys do nothing | Click the phone screen once; check that Connect Hardware Keyboard is on. Or use the on-screen arrow pad. |
| Speech isn't recognized | Use the **Say …** buttons or type into the field. Say: "The Simulator relies on the Mac microphone; the buttons stand in for it." |
| No sound on Zoom | Turn on Zoom's "Share sound", or point out that every spoken line is also shown on screen and in the event log. |
| Navigation is in a strange state | Press **Stop navigation**, then **Start at** and **Reset** in the presenter. |
| The fall alert is cancelled by mistake | Press **F** again. |
| You're short on time | Skip the optional steps: "where am I", Go back during the fall alert, and signal loss. |

## Likely questions

- **What is real and what is simulated?** Listed in `TheiaDemo/ASSUMPTIONS.md`. The positioning pipeline, routing, rerouting, guidance, voice, the fall alert logic, Settings and the disclaimer are real code. The beacons, the walk, the fall trigger and the Phone app are simulated.
- **Is it tested?** Yes: 198 unit tests pass, and GitHub builds and tests every pull request.
- **Sensors?** The microphone and speaker are implemented. Beacon ranging is simulated with a radio model. Motion-sensor fall detection and haptics are planned but not built. The compass, barometer and camera are future work.
- **Privacy and HIPAA?** Theia is not a HIPAA-covered service and says so on first launch. Location, settings and the emergency contact stay on the phone; the app has no server. Spoken commands go to Apple's speech recognition, and the disclaimer says that too. The contact's name and number are kept out of the app's logs.
- **What isn't done yet?** Haptics, motion-sensor fall detection and voice on every screen are planned but not built. The KAOS models, Process Specification and Vision document are part of Sunday's submission.

## Status before the meeting

- PR #25 is open, its automated build and tests on GitHub passed, and it is waiting for Seth's approval. It is fine to demo straight from the branch.
- The checklist commit (`df2b8bf`) is not pushed. It does not affect the demo.
- `README.md` has local changes that nobody on this machine has reviewed. Check them before committing anything.
