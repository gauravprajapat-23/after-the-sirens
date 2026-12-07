# Decisions and risks

**As of:** 8 December 2026  
**Status:** Planning record. Accepted requirements and proposed technical choices are intentionally distinguished.

## Decision register

| ID | Decision | State | Reason / reconsider when |
| --- | --- | --- | --- |
| ADR-001 | Windows PC and Android developed together | Owner requirement | Every playable milestone has both exports and platform evidence |
| ADR-002 | Godot 4 and Blender as core tools | Owner preference / adopted baseline | Revisit only for a measured blocker that cannot be resolved within scope |
| ADR-003 | Typed GDScript and one shared gameplay model | Proposed technical baseline | Keeps platform adapters separate from story and survival logic |
| ADR-004 | Mobile renderer first on both platforms | Provisional, M0/M1 validation | A measured device issue may justify renderer or device-floor changes |
| ADR-005 | Small authored districts and state-based destruction | Adopted production approach | Supports memorable change while controlling art, navigation, and device cost |
| ADR-006 | Offline single-player and local versioned saves | Adopted scope | Cloud or multiplayer additions require an explicit new scope decision |
| ADR-007 | Editable assets_source/ plus exported game/ runtime content | Adopted pipeline | Keeps authoring dependencies away from normal engine imports and builds |
| ADR-008 | Git LFS for selected binary sources and runtime assets | Configuration prepared; transfer unverified | Validate the first asset through a clean checkout before bulk content |
| ADR-009 | First full chapter lasts approximately 25–35 minutes | Playtest hypothesis | Closing call moved to chapter end; refine using pacing evidence |
| ADR-010 | 60 fps Windows and sustained 30 fps Android | Unmeasured performance goals | Set named hardware and representative scenes before changing budgets |
| ADR-011 | Tool versions frozen after paired smoke checks | Required M0 gate | Candidate versions in tool doc are recommendations, not an installed lock |
| ADR-012 | GitHub is the source of project decisions and task IDs | Adopted workflow | Linear may mirror tasks if connected; avoid two competing trackers |

Record later amendments with the date, evidence, affected files, platform consequences, and the decision maker. Do not silently rewrite owner requirements to close a milestone.

## Risk register

| ID | Risk | Early evidence / signal | Mitigation and exit evidence |
| --- | --- | --- | --- |
| R-01 | Art exceeds Android frame or memory budget | Representative street slows or reloads after sustained play | Profile both devices; reduce decorative complexity, texture cost, overdraw, and light count; repeat the same capture |
| R-02 | Realistic presentation lacks believable scale or animation | Character feels too large, feet slide, camera hides hazards | Meter-based scale board; human movement and camera review before dressing a whole city |
| R-03 | Destruction visuals disagree with physics or navigation | Invisible walls, obsolete paths, stuck companion | State bundle owns meshes, collision, navigation, and spawn anchors; test transition and reload together |
| R-04 | Cutscene skip or retry applies a decision twice | Duplicate supplies, repeated promises, changed world twice | Idempotent outcome application and checkpoint boundary fixtures |
| R-05 | Android interruption damages or loses a save | Relaunch loses critical progress or opens invalid state | Rotating checkpoint recovery, validated envelope, failure injection, physical-device process-stop cases |
| R-06 | Optional travel choice assumes the wrong companion | Toma appears without context or Mira is absent | Branch matrix and stable character-state IDs; verify converged chapter entrances |
| R-07 | Direct Blender imports or materials drift across machines | Different exports, textures missing after reimport | Explicit GLB deliverables, pinned authoring/export versions, golden-asset clean import |
| R-08 | Asset rights or source history are unclear | A file has no source record or public-repository redistribution status | Complete asset register before accepting external content; use appropriate storage for restricted source material |
| R-09 | Repository fills with caches, builds, or unresolved LFS pointers | Clean checkout cannot import required assets | Ignore generated outputs; validate LFS materialization in author and future CI environments |
| R-10 | Eight chapters grow faster than production capacity | Chapter 1 cannot meet quality with known effort | Finish the shared vertical slice first; estimate later chapters from measured throughput |
| R-11 | Mobile inputs hide information or change decisions | Touch blocks prompts or causes accidental commitments | Safe-area tests, readable targets, explicit choice confirmation, identical action semantics |
| R-12 | An assumed ChatGPT integration cannot control local tools | No callable Blender/Godot integration exists in the session | Use reviewed files and documented local exports; validate any future integration with a disposable sample |

## Open decisions

| ID | Needed decision or evidence | Current treatment |
| --- | --- | --- |
| OD-01 | Named Windows and Android reference machines | M0 requirement; no invented minimum specs |
| OD-02 | Actual installed Godot/Blender versions and exporter compatibility | Owner reports tools available; version and execution status unknown |
| OD-03 | Final supported Android floor and distribution requirements | Determine after the first paired export; recheck requirements before release |
| OD-04 | English-only or English plus Hindi at release | Separate source strings and subtitles; full localization scope unresolved |
| OD-05 | Voice recording budget and casting | Prototype with subtitles and clearly temporary audio |
| OD-06 | Commercial model and release stores | No ad SDK, analytics SDK, online account, or store integration planned in this package |
| OD-07 | Publication license for original game work | Owner decision pending; no new project license has been selected |
| OD-08 | Production headcount and available work time | No dates or total cost promised; derive schedule after slice evidence |

## Current evidence

The creative design and this pre-production package exist as documents. No playable project, installed toolchain verification, exported APK/Windows build, performance result, modeled character, or completed gameplay test is implied by the presence of a plan.

Use [QA and acceptance](QA_AND_ACCEPTANCE.md) to attach actual evidence as implementation proceeds. Planned test IDs remain Not run until execution produces a result.
