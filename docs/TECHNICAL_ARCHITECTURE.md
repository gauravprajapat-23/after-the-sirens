# Technical Architecture

**Status:** Pre-production decisions; implementation and device validation remain pending.  
**Platforms:** Windows PC and Android together from M0.  
**Related:** [Game design](After_the_Sirens_Game_Design.md), [Save data and state](SAVE_DATA_AND_STATE.md).

## 1. Baseline and M0 decisions

Use Godot 4.x with typed GDScript for an offline, single-player 3D game. Public functions, state models, and module boundaries require explicit types; parsed external data is validated before entering those models. Godot supports type annotations on variables, parameters, and return values.[A1]

Provisionally use the **Mobile renderer on both platforms**. Godot documents Mobile as suitable for mobile and desktop hardware; Compatibility offers a different feature set and broader hardware coverage.[A2] This establishes a shared rendering baseline, not a claim that every Android phone or PC can run the game. M0 must test the intended hardware and drivers. If Compatibility is necessary, approve and test that baseline before creating dependent art. A PC-only Forward+ option is deferred until profiling justifies a separate visual tier.

M0 locks an exact stable engine patch, corresponding export templates, Android toolchain, supported architectures, and reproducible import settings after a minimal golden-asset import and native-export smoke check works on both platforms. Godot requires export templates and platform setup; Android additionally needs the documented Java and Android SDK configuration.[A3][A4] Windows x86_64 and Android arm64 are initial validation candidates, not final minimum specifications. The Windows exporter supports architecture-specific packages.[A5]

Record the engine version, template checksums, toolchain versions, device/driver details, and export results in the M0 evidence. This document does not assert that those tools are installed or that an executable exists. Release credentials remain outside source control; Godot distinguishes export presets from confidential export credentials.[A3]

## 2. Proposed repository boundaries

The future Godot project root is `game/`; no engine project is created by this documentation change.

| Future path | Responsibility |
| --- | --- |
| `game/src/app/` | Bootstrap, session lifetime, pause coordination, scene transitions |
| `game/src/domain/` | Campaign state, commands, quest rules, inventory, promises, route evidence |
| `game/src/player/`, `game/src/interaction/` | Locomotion, camera, target selection, contextual action requests |
| `game/src/world/`, `game/src/companions/` | District state projection, navigation, companion behavior |
| `game/src/cinematics/`, `game/src/ui/` | Story presentation, dialogue, HUD, menus, input prompts |
| `game/src/persistence/`, `game/src/platform/` | Save codec/storage and lifecycle/input/platform adapters |
| `game/scenes/`, `game/content/`, `game/assets/`, `game/materials/` | Scene composition, authored definitions, runtime art/audio, external Godot materials |
| `game/tests/`, `tools/` | Focused automated checks and repository validation utilities |
| `assets_source/`, `docs/` | Editable source art/audio and production/design documentation |

Scenes compose small modules. Content definitions describe identities and rules; scene files provide presentation. Domain rules must remain testable without loading an entire district. Keep dependencies explicit; avoid a universal manager that owns quests, animation, storage, and interface behavior together.

## 3. Authority and module contracts

| Owner | Contract |
| --- | --- |
| Campaign state | Sole authority for inventory, completed actions, accepted promises, route commitments, chapter facts, and narrative clock |
| Interaction | Proposes a command with a stable target ID; cannot deduct supplies or complete a quest directly |
| Quest rules | Evaluates committed domain events; produces validated follow-up commands rather than independently rewriting state |
| Player | Owns current movement/camera simulation; supplies validated checkpoint placement to the session |
| World | Applies the saved district variant, collision, routes, and entity availability before play resumes |
| Companion | Projects saved group membership, load, role, and rendezvous into local behavior; pathfinding cannot change narrative outcomes |
| Cinematic | Controls presentation and a named transition; watch, skip, and recovery reach the same committed outcome |
| Persistence | Validates, migrates, writes, and restores snapshots; has no authority to invent narrative facts |

A command is validated against a state revision, committed as one transaction, then announced to presentation subscribers. UI, animation callbacks, and dialogue cannot each award the same repair reward. Transaction receipts and world changes enter the same snapshot; details are in the save specification.

Use authored stable IDs such as `ch01.neral.shop.radio`, not runtime instance IDs or scene-tree paths. A content registry maps those IDs to current definitions and scenes. Renaming an asset must not rename its narrative identity.

## 4. Story, time, and world continuity

District phases and physical asset variants use separate identifiers. The narrative phases `ordinary`, `disrupted`, and `aftermath` describe a district's story condition. Art package variants `intact`, `damaged`, and `collapsed` describe individual authored structures; they are not interchangeable with the narrative phases.

| Narrative phase | Example physical composition |
| --- | --- |
| `ordinary` | Intact shop, intact library, normal street routes |
| `disrupted` | Damaged shop, selected collapsed skyline section, intact library, emergency route changes |
| `aftermath` | Retained damage and collapse, intact refuge, relocated civilians and settled passage arrangements |

Each district manifest explicitly maps its phase ID to entity variant IDs, collision/navigation packages, NPC placements, and route availability. Persist that manifest identity and any allowed entity overrides, such as a later repair; never infer a collapsed district from the word `aftermath`. Validate the complete combination before a transition or restore, and apply it coherently before control returns. Large collapses use authored sequences; decorative debris never decides whether an essential exit is traversable.

The narrative clock advances through explicit planning-block transactions and announced active sequences. Menus, cinematics, application suspension, and ordinary untimed exploration do not consume departure time. Evidence records separate observed/sent time from received time, including an explicit unknown original time. A delayed message must not become fresh merely because it just arrived.

Travel commits the chosen service, current group, destination, and fallback arrangements together. Toma can reappear in Halden after either Vesta route; subsequent dialogue must follow the actual service taken. Mira's reunion, Toma's Sorel destination, and later housing/education choices remain independent explicit facts.

A cinematic records its transition before presentation. Interruption reloads its safe start, or its completed safe handoff when already committed. Skipping cannot bypass resource changes, duplicate rewards, or leave the world half destroyed.

## 5. Input, presentation, and performance

Keyboard/mouse, controller, and touch feed the same semantic actions. Godot's InputMap supports mapping different inputs to named actions.[A6] Touch adds virtual movement/look controls and reachable contextual buttons; it does not use simplified quest rules. Pause, interaction cancellation, subtitles, camera comfort, and assisted repairs are supported on both platforms.

Design targets are **60 fps on the selected PC baseline** and **sustained 30 fps on the selected Android baseline**. These are unmeasured goals. M0 selects reference hardware, verifies basic rendering, and records provisional budgets. M1 measures CPU/GPU frame behavior, memory, loading, and warmed-device performance using representative prototype content, then confirms or revises those budgets. A lightweight M0 smoke scene cannot establish full-scene performance or minimum hardware claims.

Bound active companions, crowd simulation, dynamic lights, particles, and movable debris. Stream authored districts at safe transitions. Graphics tiers can reduce resolution, shadows, effects, and background density; collision, danger cues, active characters, routes, timers, and decisions remain equivalent. PC visual upgrades must not introduce gameplay dependencies.

## 6. Acceptance before expansion

M0 must import one golden asset, launch both native exports, and demonstrate basic input, a contextual interaction, and a minimal save/reload cycle in a small validation fixture. Check Android suspension and desktop close behavior without treating this fixture as production-ready gameplay or persistence. M0 is incomplete if either platform remains only an export configuration.

M1 implements the technical/visual prototype, full planned checkpoint behavior, cinematic transition, temporary companion, and representative sustained profiling. The M2 Chapter 1 slice gate then requires the same opening route, optional assistance choice, cinematic skip, and checkpoint reload on both platforms. Validate touch interaction, route variants, and zero-resource recovery. Measure actual device sessions rather than inferring performance from the editor.

## Official sources

Reviewed 8 December 2026. Stable documentation can change; recheck the selected patch during M0.

- [A1 — Static typing in GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)
- [A2 — Overview of renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
- [A3 — Exporting projects](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html)
- [A4 — Exporting for Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)
- [A5 — Exporting for Windows](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)
- [A6 — Using InputEvent and InputMap](https://docs.godotengine.org/en/stable/tutorials/inputs/inputevent.html)
