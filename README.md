# After the Sirens

A third-person 3D civilian survival adventure about finding family, escaping an invasion, and rebuilding a life.

**Current phase:** Pre-production documentation. No playable Godot project, models, build artifacts, or measured performance results are included yet.

**Release targets:** Windows PC and Android together, as requested by the project owner on 8 December 2026. Both platforms are required at every playable milestone. Gameplay, story decisions, and save semantics are shared; controls and presentation adapt to the device.

## Start here

| Document | Purpose |
| --- | --- |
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
| [Asset register](docs/ASSET_REGISTER.csv) | Planned assets and their future source, rights, import, and review records |

Read the charter before the original design when deciding implementation scope. Its platform and chapter-pacing refinements are current production direction. Other unresolved choices remain explicitly recorded.

## Working stack

Godot 4 with typed GDScript; Blender for 3D source assets; explicit GLB exports; Krita for 2D artwork; Audacity for audio; GitHub for source and review. Exact production versions and reference devices are locked at M0 after Windows and Android smoke checks. See the tool document for verified candidate versions.

The provisional renderer baseline is Godot Mobile on both platforms. Realistic scale, materials, animation, lighting, and sound carry the visual direction. Device tiers vary decorative density and effects while preserving gameplay.

## Repository use

See [Contributing](CONTRIBUTING.md) before adding binary assets. Git LFS attributes are prepared, but LFS installation, object transfer, and clean-clone recovery still require validation before the first binary asset commit.

Future authoring files belong in `assets_source/`. The future runnable Godot project belongs in `game/`. These directories are planned structure, not evidence of an implemented game.

The next production gate is M0: establish the reproducible toolchain and named reference devices, then prove a small shared scene on Windows and Android. The first complete playable chapter targets 25–35 minutes.
