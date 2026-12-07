# QA and acceptance

## 1. Verification status

**Current result: Not run.** This document specifies future checks. No playable build, automated test result, GPU capture, Blender asset review, physical-device run, performance measurement, or release approval is established by this file.

Every case below starts as **Not run — executable implementation and test evidence pending**. The proposed thresholds and counts are project decisions for review at M0, not external standards or proven capabilities. The milestone tracker is [Production plan](PRODUCTION_PLAN.md).

The primary risks are loss of progress, contradictory route state, duplicate decisions or resource costs, unsafe cinematic handoffs, unreliable companion behavior, unreadable controls, and Windows/Android divergence. Test those behaviors through player-visible outcomes and recorded state, not only through checks that repeat the implementation's own assumptions.

## 2. Evidence, severity, and the test matrix

### Required result record

For each executed case, record:

- Case ID and linked production task.
- Exact source revision, build identity/digest, save-schema version, and toolchain versions.
- Platform, device/model, OS, quality settings, display resolution/render scale, and input method.
- Initial checkpoint or reproducible setup, actions, expected result, and observed result.
- Result: **Passed**, **Failed**, **Blocked**, or **Not run**.
- Logs, state comparison, screenshots, video, or measured traces appropriate to the claim.
- Defect IDs, material limitations, reviewer, and execution date.

A screenshot can establish what was visible in that frame. It cannot establish sustained frame rate, complete save correctness, uninterrupted chapter completion, or absence of a crash. A successful package export establishes export success; installation, launch, interaction, and lifecycle behavior require separate evidence.

### Severity

| Severity | Examples | Gate policy |
| --- | --- | --- |
| P0 — blocker | Lost/corrupted progress with no valid recovery; campaign cannot continue; repeated startup crash; essential interaction impossible on a supported platform | Must be resolved before the affected milestone is accepted |
| P1 — major | Wrong story outcome; resource/choice applied twice; companion navigation changes an ending; required cue unreadable; serious repeatable frame stalls or touch failure | Must be resolved before the affected milestone is accepted |
| P2 — material polish issue | Visible clipping outside required interactions; nonessential subtitle layout issue; avoidable but recoverable friction | Record and prioritize; any acceptance exception needs a named owner and rationale |
| P3 — minor | Small visual inconsistency without information or interaction loss | Track without treating it as a completed fix |

### Platform and input coverage

| Profile | Required verification |
| --- | --- |
| Windows baseline and comparison machine | Keyboard/mouse, the declared controller, supported display modes, focus loss, installation and update, actual GPU rendering |
| Android support-floor device | Touch, physical display and safe areas, back/system navigation, app pause/background/resume, process restart, low-resource behavior, sustained heat and performance |
| Android representative device | Touch and the same lifecycle cases on a second GPU family; verify the declared supported Android gamepads as part of the shared input contract |
| Headless or isolated checks | Suitable state transitions, save parsing/migration, decision application, and source/package checks; supporting evidence only for visual/runtime claims |

Lock actual device specifications and supported modes during M0. Do not silently replace a missing physical-device run with an emulator result. Record limitations and keep the dependent gate open.

## 3. Saves, checkpoints, and consistent state

Compare **logical story and gameplay state**, not byte-for-byte equality of incidental animation time or logging timestamps. The relevant snapshot includes world/destruction state, chapter/objective, actor positions at valid locations, companion instructions and group membership, inventory, protected records, condition, planning time, active deadlines, route availability, accepted promises, applied event IDs, and dialogue/cinematic progression.

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-SAVE-01 | Save and reload in ordinary, disrupted, and aftermath versions of the prototype district; repeat after a pickup and repair | The corresponding visuals, collision, navigation, object availability, resources, objectives, and character state restore together. No consumed item or completed reward reappears | M1 |
| ATS-QA-SAVE-02 | Restart from before and after a major irreversible choice, including immediately after confirmation | The choice is either unapplied at the earlier checkpoint or applied exactly once at the later checkpoint. Costs, promise state, and route changes agree; no mixed snapshot | M1 |
| ATS-QA-SAVE-03 | Interrupt execution during an autosave using a controlled local test, then relaunch | Load the last fully valid save or documented recovery checkpoint. Do not claim the interrupted write succeeded. Existing valid recovery copies remain usable | M1 |
| ATS-QA-SAVE-04 | Test a truncated save, invalid fields, corrupt primary file, and unsupported newer save version using designated test copies | Explain the problem and offer valid recovery. Do not crash, silently erase recoverable progress, or overwrite an unsupported newer save as if it were a new game | M1 |
| ATS-QA-SAVE-05 | Fail during a hazard, reload a recent autosave, and separately reload the chapter-start checkpoint | Both restore a reachable state with required information and a viable route. Timers, companions, and condition match the selected checkpoint; chapter-start recovery remains available | M2 |
| ATS-QA-SAVE-06 | Pause in menus/cinematics, suspend the app, and change device wall-clock time before resuming | Paused gameplay does not consume survival resources or departure deadlines. Planning time is not accidentally advanced by elapsed wall-clock time or a changed device clock | M1 |
| ATS-QA-SAVE-07 | Upgrade a supported older save through a later build and repeat loading the upgraded result | Migration preserves the intended progress and is repeatable without adding resources or replaying choices. The source/recovery copy remains available according to the save contract | M3; repeat at R |
| ATS-QA-SAVE-08 | Transfer all route-critical facts to the notebook, then exhaust the phone battery or use a route without optional documents | Mandatory knowledge persists; the explicit alternative verification route remains available. Protected items cannot be discarded through ordinary inventory controls | M3 |

Interrupted-write testing must use controlled test copies. The acceptance goal is recovery behavior, not a claim that every last frame of unsaved gameplay can survive process termination.

## 4. Cinematics, authored destruction, and event application

Use the same starting checkpoint for watch/skip comparisons. Verify the event's logical result after the handoff, including environment state and companion positions. Do not require an interrupted cinematic to resume at an exact video frame if the documented design safely resumes or restarts at a known segment boundary.

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-CINE-01 | Watch the entire cinematic; reload and skip near its start, middle, and end | Each route reaches the same intended story state, valid player position, usable camera, objective, and essential recap. Required environmental changes occur exactly once | M1 |
| ATS-QA-CINE-02 | Pause and resume during the scene; repeat while a subtitle, audio cue, and environment transition are active | No hidden timer/resource loss; no overlapping duplicate audio; subtitle timing and final world state remain consistent | M1 |
| ATS-QA-CINE-03 | Background/resume Android and remove/restore Windows focus during the sequence; repeat with process restart from the last checkpoint | Recovery reaches a documented safe state. The scene cannot leave controls disabled, collisions mismatched, a black screen, or a half-applied story event | M1 |
| ATS-QA-CINE-04 | Enter the handoff with the lowest allowed condition and expendable supplies | The player receives control in a survivable position. Damage is not assessed during mandatory control loss, and a readable next action remains possible | M2 |
| ATS-QA-CINE-05 | Re-enter a trigger, repeat skip/confirm input, and load immediately after the sequence | The event is idempotent: no second choice cost, reward, relationship change, spawn, collapse, or objective completion | M1 |
| ATS-QA-CINE-06 | Review each aftermath route on Windows and Android at every advertised quality tier | Visible obstructions and openings agree with collision and navigation. Reduced effects do not hide a required hazard, landmark, or exit; background variation cannot remove the sole required path | M2 |

## 5. Inputs, app interruptions, companions, and fairness

### Inputs and lifecycle

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-INPUT-01 | Complete the prototype using only Windows keyboard/mouse, then the declared gamepad on each supported platform | Movement, camera, interaction, menus, repair, dialogue, save recovery, pause, and skip are reachable without changing input device. Prompts match the active mapping | M1 |
| ATS-QA-INPUT-02 | Complete the same actions using Android touch on both physical devices | Required combinations fit ordinary touch use. Buttons do not overlap each other or required information; movement/camera/interaction remain usable near screen edges and safe areas | M1 |
| ATS-QA-INPUT-03 | Rebind supported controls, change sensitivity/inversion, and test hold/toggle alternatives | Mappings persist, conflicts are explained, and menu recovery remains reachable. Alternatives to repeated tapping complete the same required actions | M2 |
| ATS-QA-INPUT-04 | Disconnect/reconnect a controller, switch supported input types, open an overlay, and lose focus | Pause or recover predictably. No stuck movement/interaction input, inaccessible focus, accidental selection, or duplicated action after reconnection | M1 |
| ATS-QA-INPUT-05 | On Android, background during movement, a menu, a repair, a decision confirmation, and an active deadline; then resume | The game follows the documented pause/checkpoint policy, restores usable controls, and does not charge paused time or apply a confirmation twice | M1 |
| ATS-QA-INPUT-06 | Restart after process termination; use system back/navigation and supported orientation behavior | Relaunch offers valid saved progress. Back opens/closes the correct UI or confirmation; system actions do not strand the game beneath an overlay or damage saved state | M1 |

### Companion behavior

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-COMP-01 | Complete both prototype/slice routes with the companion following, waiting at a valid point, and assisting | The companion handles ordinary obstacles and required interactions. Commands reflect actual state and cannot strand a required character behind a closed route | M1/M2 |
| ATS-QA-COMP-02 | Deliberately block companion navigation and trigger the designed recovery path | Recover at a valid nearby or agreed regroup point without materializing visibly inside a hazard. Relationship, accepted promises, supplies, and ending state do not change because navigation failed | M1 |
| ATS-QA-COMP-03 | Share supplies, save/reload, regroup, and switch permitted travel groups | Item ownership and load limits remain consistent; no duplication or loss through repeated transfers. Dialogue names the actual current group | M3 |
| ATS-QA-COMP-04 | Use optional routes without Toma; meet him again in Halden; choose a different Chapter 5 service | Chapter 6 never assumes the player is still in Toma's convoy. Toma's Sorel destination remains acknowledged through a reachable scene or confirmed update | M4 |

### Fair survival pressure

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-FAIR-01 | Enter each required slice objective with zero optional food, an empty battery, and no optional tool, using reachable low-resource setups | At least one explained route or recovery action remains. The fallback has its documented cost but cannot create a second silent dead end | M2; expand at M3/M4 |
| ATS-QA-FAIR-02 | Miss an announced departure and use the alternative | The UI explains the changed plan, persistent cost, and next action. The earlier departure is not falsely displayed as available; the fallback does not refund every prior disadvantage | M3 |
| ATS-QA-FAIR-03 | Ignore an optional request, accept it then fulfill it, and accept it then change the plan with an explanation | Only the accepted commitment can be fulfilled or broken. Reactions reflect the specific event rather than a hidden penalty for not accepting every side task | M2/M3 |
| ATS-QA-FAIR-04 | Attempt a route with a bulky load, a cart, or insufficient condition | Requirements and limitations appear before commitment. A carrying choice cannot trap the player after an unannounced one-way obstacle; an explained adjustment or alternate route exists | M3/M4 |
| ATS-QA-FAIR-05 | Repeat hazards in each difficulty preset with sound muted and presentation effects reduced | Essential warnings remain readable; difficulty does not remove accessibility or the minimum way forward. Failure recovery is nearby and reconstructs a playable state | M2 |
| ATS-QA-FAIR-06 | Repeat reward pickup, repair completion, supply sharing, commitment confirmation, and transport purchase through rapid input/reload | Each unique accepted action applies its intended effect once. No resource duplication, negative count, repeated time charge, or free route unlock | M1; expand at M3/M4 |

## 6. Narrative, information, and route continuity

| Case ID | Required comparison | Acceptance | First gate |
| --- | --- | --- | --- |
| ATS-QA-NARR-01 | Delayed message, unknown origin time, superseded report, and newer receipt of older information | Show original sending/observation time separately from received time. Unknown stays unknown. Recent receipt does not promote stale information into a current confirmation | M3 |
| ATS-QA-NARR-02 | Chapter 2 bus roster versus Chapter 4 registration | The roster corroborates Mira's assigned destination; arrival is confirmed in Halden. The story does not claim she has moved merely to prolong the search | M3 |
| ATS-QA-NARR-03 | Chapter 2 optional errand and separate early/later departure decision | These consume the documented separate planning opportunities. Neither choice is silently repeated or bundled with an unstated cost | M3 |
| ATS-QA-NARR-04 | Toma branch versus early transfer in Chapter 3 | Both reach Halden with their actual costs, condition, and relationship history. Reunion remains available; Toma can be encountered again | M3 |
| ATS-QA-NARR-05 | Rest versus preparation in Chapter 4 | Chapter 5 starts with the promised condition/planning-block difference. Both pursue the established departure; cinematic replay cannot reapply the benefit | M3 |
| ATS-QA-NARR-06 | Lamp battery, staffed corridor, and guided fallback in Chapter 5 | All reach the intended regroup/departure logic with distinct costs. The meeting landmark and current group remain consistent; no optional battery is secretly required | M4 |
| ATS-QA-NARR-07 | Both valley routes and both recognized Sorel departure options | The actual route/group state drives dialogue and logistics. Public verification works without earlier favors, and missing a slot produces the documented alternative | M4 |
| ATS-QA-NARR-08 | Four housing/education outcome combinations described below | Mira's education choice does not erase a confirmed housing/community arrangement. Main scene and overlays agree; both siblings reached safety before the future choice | M4 |
| ATS-QA-NARR-09 | Inspect route order and character objectives across continuous play | Neral → Vesta → Halden → Riven Valley → Sorel → Maren remains coherent. Toma's daughter is in Sorel; Mira's agency and Ayan's civilian competence remain intact | M4 |

### Required branch coverage

Use validated checkpoints for focused branch checks after establishing that the checkpoint is reachable through ordinary play. Synthetic invalid-state fixtures are useful robustness tests, but they do not establish that a story branch is reachable.

| Coverage group | Required variants |
| --- | --- |
| Chapter 1 | Courtyard/side passage; help/continue; relevant temporary-companion states; watch/skip attack |
| Chapters 2–4 | Each preparation errand; early/later departure; Toma/early-transfer travel; rest/preparation; documents present/missing; delayed/unknown-age information |
| Chapters 5–7 | Battery/corridor/guided fallback; Toma/other onward service; short crossing/village route; early departure/wait for group; both recognized border services; public verification without optional favors |
| Epilogue | Independent housing + local education; community housing + local education; independent housing + education elsewhere; community housing + education elsewhere |

Do not attempt every theoretical combination of all incidental choices. Cover every advertised major branch, every state dependency listed above, and combinations that share a concrete risk. At M4 and again for a materially changed release candidate, require at least one continuous new-game-to-epilogue run on Windows and one on Android, then use targeted checkpoint runs on both platforms to cover the remaining branch matrix. A content or state change determines which related checks must be repeated.

## 7. Visual quality, camera, readability, and formative playtests

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-VIS-01 | Compare Ayan, a second adult, doors, seating, stairs, and hand props against the approved measured reference scene | Character proportions and object scale remain consistent with the art baseline. Feet contact the ground, hands reach interactions, stairs are traversable, and collision does not contradict the visible body | M1 |
| ATS-QA-VIS-02 | Test camera near a doorway, inside a narrow room, beside a wall, on stairs, while crouching, and during carrying | No persistent inside-body/inside-wall view or unreadable objective. The actor remains a useful scale in frame; camera recovery does not swing into a hazard or obstruct touch controls | M1 |
| ATS-QA-VIS-03 | Compare important scenes at Windows and Android quality tiers, including dust, blackout, rain, and dense backgrounds | Required silhouettes, landmark identity, faces/poses, warning cues, and interaction targets remain readable. Visual changes do not change gameplay geometry unexpectedly | M2; expand at M4 |
| ATS-QA-VIS-04 | Use the smallest supported Android display and the declared Windows resolutions with maximum supported text scale | Objectives, route costs, origin/receipt times, button labels, and subtitles remain readable without clipping essential actions. Color is not the only status or hazard signal | M2 |
| ATS-QA-VIS-05 | Mute audio, enable captions, reduce flashes/shake, and use interaction alternatives | Required story and hazard information remains available. Comfort settings persist after relaunch and do not alter relationships or ending availability | M2 |
| ATS-QA-VIS-06 | Review source/export provenance and final in-engine assets | Referenced assets have editable source/provenance and required rights records. No unapproved placeholder, missing material, invisible collider, or externally referenced source file is mistaken for finished content | M2; final review at R |
| ATS-QA-PLAY-01 | Observe at least three unfamiliar players on the slice with no advance route explanation | Record actual completion time, route, confusion, prompts needed, decisions understood, and failures. Each must be able to explain the immediate objective and assistance tradeoff; any tester-caused intervention is recorded rather than treated as unaided completion | M2 |

The 25–35 minute Chapter 1 target follows the production pacing in [Production plan](PRODUCTION_PLAN.md#chapter-1-production-pacing). It is not evidence of duration until measured. Three sessions are an initial formative check, not a statistical claim about all players. If a player explores for longer or reads slowly, investigate the experience rather than adding a hidden deadline or labeling the player incorrect.

A character render outside the game is insufficient for VIS-01 through VIS-05. Review the actual camera, animation, lighting, UI, and quality settings on the supported displays. Headless success cannot mark these visual cases Passed.

## 8. Performance and sustained device testing

### Design goals and initial proposed bands

The goals are **60 FPS on the chosen Windows profile** and **sustained 30 FPS on the chosen Android floor profile**. These are design goals, not guarantees. The numbers below are proposed acceptance bands to lock or explicitly revise at M0 using named hardware, render resolution, and quality settings. Do not silently lower a threshold to label an already-failed build successful.

| Measure during controlled gameplay | Windows proposal | Android proposal |
| --- | --- | --- |
| Frame-rate target | 60 FPS | Sustained 30 FPS |
| Recorded average over the measured interval | At least 59 FPS | At least 29 FPS |
| 95th-percentile presented frame time | At most 20 ms | At most 38 ms |
| 99th-percentile presented frame time | At most 50 ms | At most 66.7 ms |
| Unexplained interactive freeze | None exceeding 250 ms | None exceeding 250 ms |
| Sustained behavior | Meet the accepted bands throughout representative scenes | Meet the bands after warm-up; final-ten-minute average does not fall more than 10% below the first measured ten minutes and still meets the accepted average |
| Memory | Below the M0 profile cap; no continuing growth across repeated equivalent loops | Below the M0 profile cap; no continuing growth across repeated equivalent loops or lifecycle cycles |

Report loading screens, intentional pauses, and cinematics separately; do not remove problematic interactive frames from the sample. Report pacing and percentiles from actual frame-time data rather than a single FPS-counter screenshot. The percentiles supplement the average because an acceptable average can conceal disruptive stalls.

### Sustained run procedure

1. Record source/build identity, device/OS, quality settings, render resolution, power mode, charging state, battery level, ambient conditions if measured, and installed profiling tools.
2. Cold-start the build and complete a five-minute warm-up. Then capture at least thirty continuous minutes of representative play without artificial cooling or restarting to reset a worsening condition.
3. Include ordinary movement, an interior, a group scene, effects-heavy destruction, menus, a cinematic handoff, and repeated chapter/scene transitions. In M1, label each as a prototype equivalent; do not claim full-campaign coverage.
4. Capture frame-time distribution, memory, interruptions, and actual thermal status or temperature only when exposed by the platform/tool. If a measurement is unavailable, state that; do not infer a temperature or absence of throttling from appearance.
5. Compare the first and last measured ten minutes. Record the worst scene and repeatable stalls. After the run, perform one save/reload and a background/resume check to expose degradation that a fresh session could hide.
6. Repeat on each Android reference device and the Windows reference profile. For a release candidate, repeat the sustained run on a separate cold-start session and retain both results.

Use ordinary device behavior and the advertised quality profile. Results from an externally cooled phone, altered clock limits, or a different render resolution must be identified and cannot stand in for the claimed normal profile.

| Case ID | Focus | Acceptance | First gate |
| --- | --- | --- | --- |
| ATS-QA-PERF-01 | Windows rendering and frame pacing | Real GPU run on the reference profile meets the locked bands; screenshots and traces identify the representative costly scene | M1; repeat M2/M4/R |
| ATS-QA-PERF-02 | Sustained Android performance and heat | Each physical reference device completes the procedure; actual traces meet the locked bands after warm-up. Thermal measurements are accurately labeled, and unexplained deterioration is investigated | M1; repeat M2/M4/R |
| ATS-QA-PERF-03 | Memory and repeated transitions | At least three equivalent loops plus the lifecycle checks remain within the locked cap without continuing growth, loss of input, crashes, or unrecoverable assets | M1; repeat M2/M4/R |
| ATS-QA-PERF-04 | Content growth and quality-tier parity | Each added chapter's costly scene is measured; optimization does not remove required cues, route collision, or story interactions. Candidate performance is supported by candidate-build data | M3/M4/R |

Performance acceptance remains open until actual hardware and locked bands exist. Passing an isolated logic test, compiling shaders, importing scenes headlessly, or running a high-end development PC cannot establish an Android performance claim.

## 9. Packaging, updates, and release decision

| Case ID | Setup and action | Required outcome | First gate |
| --- | --- | --- | --- |
| ATS-QA-PKG-01 | Export from the recorded clean source revision and selected local toolchain; install/start on both platforms | Reproducible manual steps and logs identify the build. At M0, verify the golden asset, minimal movement/interaction/save, Android suspension, and desktop close/reopen before locking versions. Expand to actual prototype behavior in M1 | M0 smoke; M1 prototype; R release |
| ATS-QA-PKG-02 | Start offline, close/reopen, and install a supported update over a previous build | Advertised offline gameplay works; settings and compatible saves remain usable. Update recovery follows the save design and does not silently reset progress | R |
| ATS-QA-PKG-03 | Review final package metadata, signing, asset provenance, credits, and advertised features | Metadata and package identity match the release; required rights/notices are documented; signing material is not exposed. Supported platform, language, input, and performance claims match evidence | R |

### Milestone acceptance summary

| Gate | Minimum required evidence |
| --- | --- |
| M0 | Minimal exported golden-asset scene launches on Windows and Android and demonstrates input, interaction, save/reload, Android suspension, and desktop close/reopen; then lock exact toolchain, reference profiles, provisional budgets, and test bands. This smoke is not a prototype/performance pass |
| M1 | Prototype builds on both platforms; applicable SAVE, CINE, INPUT, COMP, VIS, PERF, and PKG cases; remaining placeholder limitations listed |
| M2 | Both Chapter 1 routes and the assistance outcome; applicable save/lifecycle/fairness/accessibility checks; three formative sessions; sustained device traces |
| M3 | Chapters 1–4 continuous progress plus all applicable source/time, promise, preparation, Toma, and reunion cases on both platforms |
| M4 | Continuous complete campaign on each platform plus the targeted branch/ending matrix, updated save checks, and measured new content |
| R | Candidate identity fixed; critical cases rerun after material changes; installation/update and full release reviews; no open P0/P1; final sustained reference-device evidence |

Review exceptions explicitly. A missing physical device, unavailable GPU trace, unresolved input defect, or untested branch is a limitation, not an implied pass. Do not publish a release date or readiness statement solely because source files and documents exist.

## 10. Initial execution ledger

| Scope | Build/device | Result | Explanation |
| --- | --- | --- | --- |
| All cases in this document | None recorded | Not run | Pre-production specification only; no game execution or measurements performed as part of writing this file |

Add actual results here or in the agreed result location when verification begins. Keep failed and blocked runs visible alongside later successful evidence, with the revision that fixed the issue. Stop expanding checks once the concrete milestone risks and required gates are sufficiently covered; repeat or broaden only for a changed behavior, a discovered defect, or an explicit gate.
