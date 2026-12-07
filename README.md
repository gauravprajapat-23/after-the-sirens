# After the Sirens

A third-person 3D civilian survival adventure about finding family, escaping an invasion, and rebuilding a life.

**Current milestone: M0 — cross-platform foundation, in progress.** The repository now contains a Godot validation courtyard, original Blender/GLB scale fixture, movement and input adapters, one radio-repair state transition, and versioned local checkpoint storage. The state, file-persistence, and scene suites passed **108 automated assertions**. Windows and Android debug builds passed the [automated build run](https://github.com/gauravprajapat-23/after-the-sirens/actions/runs/47907259109), including execution of the exported Windows game in headless mode. Physical Windows/Android smoke checks remain open; see [M0 validation](docs/M0_VALIDATION.md) for the evidence table.

**Release targets:** Windows PC and Android together, as requested by the project owner on 8 December 2026. Both platforms are required at every playable milestone. Gameplay, story decisions, and save semantics are shared; controls and presentation adapt to the device.

The owner selected a **mid-range Windows PC and phone** as the intended device tier. Exact hardware and supported minimum specifications remain unverified. M0 is a foundation scene; the eight-chapter campaign, attacks, companions, and complete Chapter 1 remain future milestones.

## Start here

| Document | Purpose |
| --- | --- |
| [M0 validation](docs/M0_VALIDATION.md) | Current evidence, run/build instructions, and physical device acceptance |
| [M0 asset recipe](docs/M0_ASSET_RECIPE.md) | Reproduce the created Blender source, GLB, and collider metadata |
| [Original game design](docs/After_the_Sirens_Game_Design.md) | The original story, eight chapters, survival systems, and endings, preserved unchanged for reference |
| [Project charter](docs/PROJECT_CHARTER.md) | Current scope, simultaneous platforms, realism goals, and production refinements to the original concept |
| [Technical architecture](docs/TECHNICAL_ARCHITECTURE.md) | Godot boundaries, scene ownership, inputs, renderer strategy, and platform separation |
| [Save and world state](docs/SAVE_DATA_AND_STATE.md) | Durable decisions, checkpoint consistency, recovery, and interrupted mobile sessions |
| [Art and Blender pipeline](docs/ART_AND_BLENDER_PIPELINE.md) | Scale, modular environments, characters, GLB delivery, materials, and destruction variants |
| [Audio and cinematics](docs/AUDIO_AND_CINEMATICS.md) | Sound, subtitles, authored attacks, cinematic skipping, and safe gameplay handoff |
| [Production plan](docs/PRODUCTION_PLAN.md) | Ordered milestones, task IDs, dependencies, and exit evidence |
| [QA and acceptance](docs/QA_AND_ACCEPTANCE.md) | Functional, narrative, device, accessibility, and performance verification |
| [Tools and ChatGPT plugins](docs/TOOLS_AND_CHATGPT_PLUGINS.md) | Software recommendations, verified sources, plugin availability, and setup decisions |
| [Decisions and risks](docs/DECISIONS_AND_RISKS.md) | Accepted requirements, provisional engineering choices, and remaining unknowns |
| [Asset register](docs/ASSET_REGISTER.csv) | Planned production assets and separately identified created M0 fixtures |

Read the charter before the original design when deciding implementation scope. Its platform and chapter-pacing refinements are current production direction. Other unresolved choices remain explicitly recorded.

## Working stack

Godot with typed GDScript, Blender source assets, explicit GLB exports, and GitHub source/review. The current implementation uses **Godot 4.7.2** and its golden asset was generated with **Blender 4.3.2**. Final production versions and named reference devices are locked after paired Windows/Android smoke checks. Other tools remain candidates until their work is needed.

The provisional renderer baseline is Godot Mobile on both platforms. Realistic scale, materials, animation, lighting, and sound carry the visual direction. Device tiers vary decorative density and effects while preserving gameplay.

## Clone, open, and run

```sh
git clone --branch feat/m0-cross-platform-smoke https://github.com/gauravprajapat-23/after-the-sirens.git
cd after-the-sirens
```

Import `game/project.godot` in Godot 4.7.2, allow asset import to finish, and press F5 to run. With the executable available as `godot`, run `godot --editor --path game` to open the editor or `godot --path game` to launch the scene.

Blender is needed to regenerate source art; opening the project uses the checked-in GLB. The two tiny M0 `.blend`/`.glb` fixtures have the narrow ordinary-Git exception described in [ADR-013](docs/DECISIONS_AND_RISKS.md#adr-013--temporary-storage-exception-for-the-m0-fixture). Broader Git LFS transfer remains unverified. See [Contributing](CONTRIBUTING.md) before adding more binary content.

## Courtyard controls

| Action | Windows keyboard/mouse | Controller mapping | Android touch |
| --- | --- | --- | --- |
| Move | WASD | Left stick | Lower-left movement pad |
| Look | Hold right mouse button and drag; arrow keys | Right stick | Drag right-side look area |
| Run | Hold Shift | Hold left shoulder/LB | Hold Run |
| Repair nearby radio | E | A / primary face button | Interact |
| Save / load | F5 / F9; HUD buttons | HUD/menu focus and activation | Save / Load buttons |
| Pause / resume | Esc; menu buttons | Start; menu buttons | Pause / Resume buttons |
| Separate fresh session | New session button | Menu navigation | New session button |

Mappings come from the current source; physical controller models and multitouch behavior still need verification. The playable character is a labeled scale proxy. New sessions preserve earlier save files, although M0 has no full save-slot browser.

Walk to the workbench, restore the radio, save, move away, and load. The repair should remain one completed action. Then close and reopen the exported build to check persistence across processes. Use the full [Windows/Android smoke procedure](docs/M0_VALIDATION.md) before accepting M0.

## Tests and builds

From the repository root:

```sh
godot --headless --path game --script res://tests/test_m0_state.gd
godot --headless --path game --script res://tests/test_m0_integration.gd
godot --headless --path game -- --smoke-test
```

The suites use isolated test sessions. The 42 state, 45 file-persistence, and 21 scene assertions establish the tested logic and injected-input contracts; physical input, lifecycle behavior, and performance have separate gates.

The M0 workflow is [m0-validation.yml](.github/workflows/m0-validation.yml). Local native exports use `python tools/build_m0.py --godot godot`, with `ATS_JAVA_SDK` and `ATS_ANDROID_SDK` pointing to the prepared Android tools. Presets are `Windows Desktop` and `Android Debug`; expected outputs are `builds/m0/windows/AfterTheSirens-M0.exe` and `builds/m0/android/AfterTheSirens-M0.apk`. The published source passed a fresh-checkout verification and both workflow jobs. The [successful run](https://github.com/gauravprajapat-23/after-the-sirens/actions/runs/47907259109) contains a downloadable build bundle, screenshots, notices, and logs. Exact artifacts and remaining physical gates are recorded in the M0 guide.

Editable sources live in `assets_source/`; the runnable Godot project is in `game/`. The first complete playable chapter targets 25–35 minutes after the earlier shared-system gates are accepted.
