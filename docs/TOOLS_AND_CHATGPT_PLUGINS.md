# Tools and ChatGPT plugins

**Verified/recommended:** 8 December 2026  
**Purpose:** A practical toolchain for Windows PC and Android developed together.  
**Execution status:** Software recommendations and a setup plan; no engine installation, asset production, export, or device benchmark has been performed for this repository.

## 1. Recommended core stack

| Tool | Project job | Recommendation and current state |
| --- | --- | --- |
| Godot 4 standard build | Gameplay, scenes, UI, physics, animation, cinematics, profiling, and exports | Typed GDScript; candidate 4.7.2 stable as shown on the official download page at verification time; exact production lock pending M0 |
| Blender | Models, UVs, rigs, character animation, collision proxies, and authored damage variants | Candidate 5.2.5 LTS; official LTS listing also maintains 4.5.17. Owner reports Blender available; installed build and pipeline compatibility remain unverified |
| Krita | Concept paintovers, signage, icons, texture painting, and 2D masters | Add when art authoring starts; no paid painting application is required by this baseline |
| Audacity | Record, trim, edit, clean, and export audio sources | Suitable baseline audio editor; version locked when the first audio deliverable is accepted |
| Android SDK tools, optionally managed through Android Studio | Device installation, Android export prerequisites, and logs | Godot's current Android guide recommends OpenJDK 17 and lists SDK prerequisites; record exact tested packages at M0 |
| GitHub with Git LFS | Text source, review history, task IDs, and selected binary assets | GitHub repository accessible; LFS patterns prepared, installation and clean-clone materialization pending |
| Godot's own script editor and profiler | Initial coding and runtime measurements | Start here; add another IDE only for a concrete workflow need |

Vendor evidence: [Godot Windows downloads](https://godotengine.org/download/windows/), [Godot release archive](https://godotengine.org/download/archive/), [Blender LTS](https://www.blender.org/download/LTS/), [Krita features](https://krita.org/en/features/), [Audacity](https://www.audacityteam.org/), [Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html), and [GitHub LFS](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-git-large-file-storage).

These are candidate selections, not a statement that the user's existing installations match them. The observed Godot page lists 4.7.2 as the stable release; the 4.8 release candidate is not the proposed production baseline. Do not upgrade an active project merely because a newer version appears. Validate upgrades on a separate change using the golden asset and both exports.

## 2. Renderer and language decision

Use Godot Mobile as the provisional renderer on both Windows and Android. Godot documents Mobile for both mobile and desktop. Forward+ can become an optional Windows enhancement after the shared scene passes its targets. Compatibility is a distinct fallback candidate if selected reference devices require it; it must receive its own material, lighting, and gameplay readability review.

The shared art direction cannot depend on Forward+-only features such as SDFGI or volumetric fog. Baked lighting, restrained direct lights, appropriate roughness/normal maps, convincing scale, authored dust, and good audio form the baseline. Decorative effect reductions must not hide hazards, remove story characters, or change outcomes. [Renderer capabilities](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html).

Typed GDScript is the proposed language for the shared game. It keeps the initial pipeline focused on Godot's standard build. The Android export documentation currently labels C# Android support experimental; this project has no requirement that justifies adding that alternative now. [Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).

## 3. Authoring pipeline

1. Build a small reference scene with correct scale and a single representative character in Blender.
2. Keep editable masters in `assets_source/` and record authoring/export versions.
3. Export an explicit GLB and supporting textures into the planned `game/` asset tree.
4. Validate scale, orientation, rig, animation, materials, collision proxies, and lightmap needs in Godot.
5. Build a Windows executable and Android APK with the same stable story data.
6. Measure on the chosen reference devices and revise the asset before producing a whole district.

Direct `.blend` import is not the project's default delivery path. Explicit exports make the delivered model and the artist's export recipe reviewable. The detailed asset and reimport rules live in [Art and Blender pipeline](ART_AND_BLENDER_PIPELINE.md).

For realistic materials and background references, Poly Haven is an optional source. Its asset license page states that its HDRIs, textures, and models are CC0; the page distinguishes those assets from other website content. Record the individual source and license evidence in the asset register before accepting a download. No asset has been downloaded for this package. [Poly Haven asset license](https://polyhaven.com/license).

Large purchased packs, specialized paid painting software, audio middleware, and procedural city generators are optional later choices. Add a tool when a demonstrated production bottleneck requires it, with an export/reimport check and both-platform review. The initial stack is sufficient to validate the concept.

## 4. ChatGPT plugin recommendations

Plugin states below come from the available catalogue, connected tools, and the user's successful Figma connection notification during this session. Availability is account- and workspace-dependent and can change. A suggestion alone is not an installation or a working connection.

| Plugin/capability | Use for this game | Verified state and priority |
| --- | --- | --- |
| GitHub | Read and update source documents, review changes, and maintain repository history | Connected repository access confirmed; use now |
| Figma | Design inventory, notebook, route board, touch controls, menus, and layout variations | Connected by the user during this task; included in the UI design workflow; no Figma design file has been created in this documentation phase |
| Linear | Track art tasks, bugs, milestones, and dependencies using repository task IDs | Catalogue reports available and not installed; optional connection suggestion presented; GitHub remains sufficient if preferred |
| Native image generation | Moodboards, character reference sheets, environment paintovers, and icon exploration | Built-in capability when available in the session; an additional plugin is not needed for this purpose |
| Native web research | Check official engine, exporter, and platform documentation | Use current primary sources; no additional search plugin required |

Use only a small set of integrations. Figma materially helps UI collaboration. Linear is most useful once several people are maintaining a shared backlog; avoid maintaining contradictory task states in both Linear and GitHub.

Exact catalogue searches for **Godot** and **Blender** returned no matching plugins in this session. No direct ChatGPT control of the user's local editor or 3D application has been verified. More integrations may exist in the [plugin directory](https://chatgpt.com/plugins); catalogue results are not an exhaustive statement about every integration.

If a direct bridge is added later, first test a disposable scene, confirm which machine it controls, and verify file save/export/readback. Until then, use reviewed project files, export recipes, and local execution. A generated concept image is a reference asset; a playable character still requires a mesh, rig, animations, materials, and an in-engine validation pass.

Figma is connected. Linear remains an optional suggestion requiring connection before use. Neither is a dependency for the offline game runtime. No paid plugin purchase, software purchase, or additional service setup is implied by this document.

### Figma handoff for the UI milestone

Prepare linked Windows and Android layouts for the gameplay HUD, inventory/shared load, phone/notebook, journey board, dialogue/commitment confirmation, refuge preparation, and pause/accessibility settings. Use a shared component set for typography, controls, status indicators, and spacing, with platform-specific navigation and safe-area behavior.

Each screen's handoff includes its relevant task ID, gameplay state, empty/error/disabled states, keyboard/controller focus order, touch actions, text expansion behavior, and a link or version reference to the reviewed Figma frame. Include a phone-scale legibility review and both input layouts. Figma review complements the actual Godot implementation and device tests; a static design alone does not close a gameplay acceptance gate.

## 5. M0 toolchain lock record

Complete this record after the paired smoke checks. Do not replace Pending with a guessed local version.

| Item | Candidate / needed evidence | Locked value |
| --- | --- | --- |
| Godot build | 4.7.2 standard stable candidate; record full build identifier and download source | Pending |
| Export templates | Exact version matching the chosen engine | Pending |
| Blender | 5.2.5 LTS candidate or explicitly retained supported build; verify GLB recipe | Pending |
| GLB exporter | Record bundled/add-on exporter version and recipe | Pending |
| Java and Android SDK | JDK 17 candidate; exact SDK/build-tools/NDK only as required by chosen export path | Pending |
| Windows reference | Model, OS, GPU, RAM, driver, resolution, and capture method | Pending |
| Android reference set | Intended minimum plus second GPU family; models, OS, RAM, render resolution, thermal conditions | Pending |
| Git LFS | Installed version plus one real binary transfer and clean-checkout result | Pending |
| Golden asset | Scale, orientation, rig, material, animation, and hash record | Pending |
| Paired smoke builds | Windows run plus Android physical-device install, input, and save/reload evidence | Pending |

When implementation begins, confirm store and platform distribution requirements separately from engine export instructions. A successful development APK is not evidence of release readiness. No executable GitHub Actions workflow or signing setup has been added in this documentation phase.

## M0 execution update — 8 December 2026

The candidate now has executable evidence: Godot 4.7.2, Blender 4.3.2 for the original scale fixture, JDK 17.0.21.1+2, and Android SDK 36/build-tools 36.1.0. The Android versions follow the exact engine release's versioned configuration, superseding the general SDK 35 example for this build. [M0 validation](M0_VALIDATION.md) records successful paired exports, clean checkout, native Windows headless execution, rendered layouts, and artifact hashes. These results do not close physical mid-range device or sustained-performance gates, and the final production version lock remains open.
