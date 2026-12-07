# Production plan

## 1. Current state and scope

**Project:** After the Sirens.  
**Platforms:** Windows PC and Android, developed and reviewed together.  
**Current phase:** Pre-production documentation.  
**Schedule:** No launch date is committed. Milestones advance on evidence, not calendar promises.

This is a proposed delivery plan. Writing a task or acceptance criterion does not implement it. The current work prepares documentation; it does not establish that an engine is installed, an engine project exists, Blender models have been created, an executable has been built, or any runtime or device check has passed. No workflow creation or execution is part of this documentation task.

| Area | Current status | Evidence needed to change the status |
| --- | --- | --- |
| Pre-production package | Prepared and reviewed | Documents, cross-file consistency, links, and planned-asset records reviewed; repository revision identifies this package |
| Exact toolchain and reference hardware | Not locked | The M0 decision records below |
| Game implementation | Not started | Reviewable engine source and a runnable build |
| Blender production assets | Not started | Editable source files, exported assets, and in-engine review |
| Windows build and playtest | Not run | Build identity, machine details, and recorded results |
| Android build and device playtest | Not run | Installable build identity, named physical devices, and recorded results |
| Save, narrative, accessibility, and performance verification | Not run | Results linked to cases in [QA and acceptance](QA_AND_ACCEPTANCE.md) |
| Release readiness | Not assessed | All release gates and unresolved defects reviewed |

The story source is [the original game design](After_the_Sirens_Game_Design.md). The production baseline is defined with the [project charter](PROJECT_CHARTER.md), [technical architecture](TECHNICAL_ARCHITECTURE.md), [save and state design](SAVE_DATA_AND_STATE.md), [art pipeline](ART_AND_BLENDER_PIPELINE.md), and [audio and cinematic plan](AUDIO_AND_CINEMATICS.md). Where the original concept contains an intentionally compressed illustration, the explicit refinements in this package govern implementation.

## 2. Status and evidence rules

Use these task statuses consistently: **Not started**, **In progress**, **Blocked**, **Ready for verification**, and **Accepted**. A blocked task records the missing dependency and the next concrete action. A task becomes Accepted only when its acceptance evidence has been reviewed; a document, screenshot, editor import, or successful export alone cannot prove the complete game behavior.

Each implementation result must identify the task ID, source revision, build ID or digest, exact toolchain, platform and device, cases executed, result, and remaining defects. Record **Not run** when execution did not occur. Record **Not available** for a measurement that could not be captured. Neither term means Passed.

Windows and Android gates require both platforms. A working Windows build does not complete an Android task. An emulator, headless test, or desktop mobile preview may provide useful supporting evidence, but it cannot replace a physical Android performance, touch, lifecycle, or heat test. A headless import or test cannot establish GPU rendering correctness.

## 3. Milestones and dependencies

| Milestone | Deliverable | Entry dependency | Exit gate |
| --- | --- | --- | --- |
| M0 | Locked production baseline, exact toolchain, reference hardware, and minimal export smoke | Pre-production package review | Both exported golden-asset scenes launch, accept input, and save/reload; tool versions and provisional budgets are then locked |
| M1 | Technical and visual prototype on Windows and Android | M0 | The same prototype works on both platforms, including saves, cinematic skipping, input, lifecycle recovery, and an initial sustained performance measurement |
| M2 | Chapter 1 vertical slice, targeting 25–35 minutes | M1 | Both escape routes, the assistance choice, one temporary companion, and shelter conclusion meet the slice criteria on both platforms |
| M3 | Chapters 2–4, ending in the reunion | M2 and shared systems consolidation | Both travel branches reach a consistent reunion; information and preparation rules remain intact |
| M4 | Chapters 5–8 and playable epilogues | M3 | Full campaign completed on both platforms across the defined route and ending matrix |
| R | Release candidate and launch decision | M4 | Packaging, stability, accessibility, performance, compatibility, rights, and campaign gates accepted |

Expansion into the next content milestone should not conceal a failed shared-system gate. Independent art or writing may proceed against an accepted baseline, but later content remains provisional until the prerequisite executable behavior works.

### M0 — lock the production baseline

| Task ID | Work | Status | Dependencies | Acceptance evidence |
| --- | --- | --- | --- | --- |
| ATS-M0-01 | Record exact candidate engine, Blender, export, and platform build versions | Not started | Package review | Record the Godot release and patch, matching export components, Blender release, required add-ons, and required Windows/Android build dependencies. Record the official source checked, installation source, and reproducible version output. No floating `latest` references; final lock follows ATS-M0-06 smoke validation. |
| ATS-M0-02 | Select physical reference hardware and supported input set | Not started | ATS-M0-01 | Identify a Windows baseline and comparison machine plus two Android devices: the proposed support floor and a second GPU family. Record CPU/SoC, GPU, RAM, OS/API, display, driver/firmware, declared controller models, and testing availability. Do not publish an untested minimum specification. |
| ATS-M0-03 | Freeze canonical story, route state, and Chapter 1 pacing | Not started | Package review | Review the route and character continuity matrix, distinguish message origin time from receipt time, approve the production pacing below, and map every commitment to a named state transition. |
| ATS-M0-04 | Lock scene scale, camera, quality tiers, and asset budgets | Not started | ATS-M0-01, ATS-M0-02 | Approve a measured character/environment reference sheet, test-camera specification, Windows and Android quality tiers, and provisional texture, geometry, lighting, crowd, memory, and loading budgets. Budgets must cite the selected hardware and be revised from M1 measurements. |
| ATS-M0-05 | Specify save ownership, versioning, recovery, and event application | Not started | ATS-M0-03 | Document checkpoint contents, chapter-start retention, atomic replacement strategy, recovery from interrupted/corrupt writes, unsupported-version behavior, and identifiers that prevent a repeated event from applying a choice or cost twice. |
| ATS-M0-06 | Run minimal export smoke and lock the baseline | Not started | ATS-M0-02 through ATS-M0-05 | Launch a minimal exported golden-asset scene on Windows and Android; verify scale/material import, movement, one interaction, one save/reload, Android suspension, and desktop close/reopen. Record preliminary measurements, then lock validated versions, reference profiles, provisional budgets, test bands, and gate owners. Reusable gameplay and sustained representative profiling follow in M1. |

Exact versions and device specifications must be written into the relevant decision record when verified. This plan deliberately does not invent them. Choosing tools does not count as installing them, and recording a proposed device does not count as owning or testing it.

### M1 — technical and visual prototype on both platforms

| Task ID | Work | Status | Dependencies | Acceptance evidence |
| --- | --- | --- | --- | --- |
| ATS-M1-01 | Extend the validated foundation into the reusable game project | Not started | M0 accepted | Shared modules replace smoke-only scaffolding; the same source revision produces Windows and Android prototype builds using the locked toolchain. Capture reproducible manual build steps and logs. Workflow creation remains separate future work. |
| ATS-M1-02 | Implement civilian movement, camera, and context interaction | Not started | ATS-M1-01, ATS-M0-04 | Walk, short sprint, crouch, short obstacle traversal, and one practical interaction work with keyboard/mouse, controller, and Android touch. A doorway, narrow corner, stairs, and interior camera test establish readable scale and collision. |
| ATS-M1-03 | Implement authored world states and a small repair interaction | Not started | ATS-M1-02 | An ordinary/disrupted/aftermath test street has matching visuals, collision, interaction, and navigation state. Repair completion and item consumption apply once, including after reload. |
| ATS-M1-04 | Implement checkpoints and interrupted-session recovery | Not started | ATS-M0-05, ATS-M1-03 | The save cases restore world state, actor state, accepted commitments, supplies, timers, and pending events together. Corruption and app interruption recover to a valid checkpoint with an honest user message. |
| ATS-M1-05 | Implement one cinematic with safe handoff and skip parity | Not started | ATS-M1-03, ATS-M1-04 | Watching, pausing, skipping, interruption, and reloading reach the same intended story state without duplicate effects, hidden timer loss, or damage during control loss. Subtitles and reduced effects work. |
| ATS-M1-06 | Implement one temporary companion and recovery behavior | Not started | ATS-M1-02 through ATS-M1-04 | Follow, wait, help, and regroup work through both prototype routes. A deliberately blocked navigation case recovers safely without changing relationship or story outcomes. |
| ATS-M1-07 | Evaluate representative art and sustained performance | Not started | ATS-M1-02 through ATS-M1-06 | At least one representative character, modular environment section, and staged effect are reviewed in-engine on both platforms. Record sustained frame-time, memory, touch, and thermal observations on actual devices; identify which assets are still placeholders. |

M1 is a constrained feasibility demonstration. Its performance results do not prove that eight finished chapters meet the same budget. The prototype must expose the expensive situations that the slice will use: a close character, an interior camera, moving civilians, layered effects, state changes, and a cinematic handoff.

### M2 — Chapter 1 vertical slice

| Task ID | Work | Status | Dependencies | Acceptance evidence |
| --- | --- | --- | --- | --- |
| ATS-M2-01 | Build the ordinary neighborhood and readable onboarding | Not started | M1 accepted | Shop, street, courtyard, side passage, and shelter form a complete district. New players can move, repair, talk, and orient without an external explanation. |
| ATS-M2-02 | Build the first attack and authored aftermath | Not started | ATS-M2-01 | Familiar landmarks remain recognizable. Every visible blocked or opened route agrees with collision and navigation; the camera returns control at a survivable point. |
| ATS-M2-03 | Complete both escape routes and the neighbor decision | Not started | ATS-M2-02 | Both routes complete with each relevant companion state and low optional supplies. Help/continue has an explained cost and a later visible consequence; repeating the interaction cannot duplicate it. |
| ATS-M2-04 | Complete the shelter arrival, records, and closing call | Not started | ATS-M2-03 | The final phone call occurs once, the next objective is clear, and the chapter result preserves actual decisions, condition, supplies, and route knowledge. |
| ATS-M2-05 | Complete production-representative art, audio, and interfaces | Not started | ATS-M2-01 through ATS-M2-04 | In-engine reviews confirm realistic proportions, readable faces and poses, useful camera framing, legible UI, collision, appropriate effects, and consistent Windows/Android presentation. Source assets and rights records exist. |
| ATS-M2-06 | Validate checkpoints, mobile interruption, and accessibility | Not started | ATS-M2-04, ATS-M2-05 | The M2 cases in QA pass on both platforms, including cinematic skip, background/foreground, process restart, touch and controller changes, subtitles, reduced effects, and save recovery. |
| ATS-M2-07 | Evaluate slice pacing, difficulty, and sustained device performance | Not started | ATS-M2-06 | At least three unfamiliar-player sessions establish whether the 25–35 minute target and understandable consequences hold. Record individual times and help needed. Run the sustained performance procedure on every reference device; report misses and revise the slice before content expansion. |

#### Chapter 1 production pacing

This refines the original concept's compressed first-twelve-minute illustration. It is a design target, not recorded gameplay evidence.

| Approximate play time | Content | Purpose |
| --- | --- | --- |
| 0–5 minutes | Ordinary morning, movement, radio repair, conversation | Establish civilian identity and familiar landmarks |
| 5–6 minutes | Initial cinematic attack and safe handoff | Change the district without taking away later decisions |
| 6–12 minutes | First route decision and neighbor interaction | Establish readable danger and the assistance choice |
| 12–22 minutes | Second traversal, alternate passages, and one companion interaction | Let the decision affect an actual playable journey |
| 22–30 minutes | Shelter arrival, registration context, closing phone call | Resolve the chapter and establish the next objective |
| Up to approximately 35 minutes | Exploration and optional conversations | Allow ordinary variation without punishing learning |

Completion earlier or later is a playtest observation, not automatically a player failure. Do not add busywork to force a stopwatch target. Tutorials, paused interfaces, and cinematics cannot secretly consume departure deadlines or survival resources.

### M3 — Chapters 2–4 and the reunion

| Task ID | Work | Status | Dependencies | Acceptance evidence |
| --- | --- | --- | --- | --- |
| ATS-M3-01 | Consolidate journey reports, preparation blocks, and promises | Not started | M2 accepted | Origin and receipt times are distinct; unknown age remains unknown; only accepted promises create consequences. UI presents route costs and fallback arrangements before commitment. |
| ATS-M3-02 | Complete Chapter 2, Names on Paper | Not started | ATS-M3-01 | One preparation errand and the separate departure choice have distinct costs. Bus assignment is corroborated without falsely claiming arrival; documents and zero battery have valid alternatives. |
| ATS-M3-03 | Complete Chapter 3, The Road Between | Not started | ATS-M3-02 | Both Toma and early-transfer branches reach Halden with their actual costs and relationships. Toma can be met there regardless of the earlier transport branch. |
| ATS-M3-04 | Complete Chapter 4, A City Still Standing | Not started | ATS-M3-03 | Mira's arrival and reunion occur in Halden. Rest/preparation changes Chapter 5 starting condition and available planning blocks; cinematic replay cannot grant these twice. |
| ATS-M3-05 | Validate the first campaign segment on both platforms | Not started | ATS-M3-04 | Route, save, input, accessibility, information-age, companion, and sustained-performance cases cover Chapters 1–4. A continuous playthrough reaches the reunion on each platform. |

### M4 — Chapters 5–8 and the epilogues

| Task ID | Work | Status | Dependencies | Acceptance evidence |
| --- | --- | --- | --- | --- |
| ATS-M4-01 | Complete Chapter 5 and Lights in the Hall | Not started | M3 accepted | Battery route, staffed corridor, and guided fallback work. Mira uses the agreed meeting point. The selected onward service is preserved. |
| ATS-M4-02 | Complete Chapter 6, What We Carry | Not started | ATS-M4-01 | Short crossing and longer village routes support the stated load and condition limits. Dialogue follows the actual current group; no path assumes Toma was chosen. |
| ATS-M4-03 | Complete Chapter 7, The Waiting City | Not started | ATS-M4-02 | Both recognized departure options and public verification remain usable without optional favors. Toma's Sorel objective is acknowledged. Costs and group arrangements are visible. |
| ATS-M4-04 | Complete Chapter 8 and the playable epilogues | Not started | ATS-M4-03 | Successful campaign paths reach Lydan with both siblings. Housing/community and Mira's education decisions remain independent; final scenes and overlays reflect the recorded state. |
| ATS-M4-05 | Validate the full campaign matrix on both platforms | Not started | ATS-M4-04 | Complete the defined route/ending matrix, targeted invalid-state cases, continuous campaign playthroughs, save-upgrade checks, and representative worst-scene performance runs. Report actual campaign times. |

### R — release candidate and launch gating

| Task ID | Work | Status | Dependencies | Acceptance evidence |
| --- | --- | --- | --- | --- |
| ATS-R-01 | Verify release packaging and local update behavior | Not started | M4 accepted | Install, cold start, exit, update, and offline play work for the intended distribution packages. Saves and settings survive a supported update. Signing is verified without placing secrets in the repository or reports. |
| ATS-R-02 | Close launch-blocking defects and complete recovery coverage | Not started | ATS-R-01 | No known blocker involving progress loss, campaign completion, crashes, unreadable required input, or unsupported save corruption remains. All critical regression cases have evidence tied to the candidate revision. |
| ATS-R-03 | Validate final visuals, controls, accessibility, and localization | Not started | ATS-R-01 | Every required interaction works with supported inputs; text is readable on the smallest supported display; captions and reduced effects preserve required information; no placeholder or untranslated essential content remains in the advertised languages. |
| ATS-R-04 | Validate sustained performance and supported hardware claims | Not started | ATS-R-02, ATS-R-03 | Final content passes accepted budgets on each reference device under the agreed sustained procedure. Supported specifications and quality settings are based on recorded results. |
| ATS-R-05 | Review rights, credits, support, distribution, and launch decision | Not started | ATS-R-01 through ATS-R-04 | Asset and audio provenance, credits, notices, player-facing controls/help, known issues, and distribution requirements are reviewed. Confirm the actual storefront and launch scope before setting a release date. |

## 4. Cross-platform quality goals

The initial design goals are **60 frames per second on the selected Windows reference profile** and **sustained 30 frames per second on the selected Android support-floor profile**. These are targets, not guarantees or measurements. M0 must define the devices, resolution/render scale, settings, and exact accepted thresholds. The proposed test procedure and initial acceptance bands are in [QA and acceptance](QA_AND_ACCEPTANCE.md#8-performance-and-sustained-device-testing).

Story choices, saves, critical hazards, route availability, and interaction outcomes must remain equivalent across platforms. Quality tiers may change texture resolution, lighting, effect density, background population, and similar presentation costs, but cannot hide a required cue, alter a route's difficulty unintentionally, or remove a promised action. Local save parity does not promise cross-device cloud synchronization.

## 5. Work that can proceed in parallel

After M0, divide work by ownership rather than allowing multiple contributors to change shared state definitions independently:

- **Gameplay and state:** player control, interactions, checkpoints, route state, promises, and event application.
- **Art and animation:** measured character and environment assets, collision proxies, animation, quality tiers, and export review.
- **Narrative and cinematic content:** dialogue, source/time labels, explicit decision consequences, subtitles, and cinematic handoffs.
- **Verification and platform integration:** builds, reference-device runs, lifecycle behavior, input coverage, save recovery, and evidence collection.

Each milestone needs an integration pass on both Windows and Android. Define interfaces first, use small reviewable changes, and record who owns a shared file or scene. The production tracker should follow actual repository state rather than the number of assigned tasks.

## 6. Change control and launch planning

Record scope, toolchain, device, route, and save-schema changes in [decisions and risks](DECISIONS_AND_RISKS.md), including the affected task IDs and required revalidation. A tool upgrade is not a routine formatting change: evaluate exports, save compatibility, inputs, and rendering before accepting it into the release baseline.

Build schedule estimates after M1 and revise them after the measured M2 vertical slice. Do not derive a full-campaign launch date from a document count or assume that one polished street establishes the production rate for every chapter. Optional features must not displace save integrity, playable routes, clear touch controls, or sustained device performance.

The next authorized implementation phase, once the pre-production package is reviewed, should resolve M0 and then build M1. This document itself does not start those tasks or claim their completion.
