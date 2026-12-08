# Art and Blender pipeline

**Status:** Pre-production specification; no assets have been produced or imported.  
**Platforms:** Windows PC and Android, developed together in Godot.  
**Scope:** Chapter 1, “The Last Ordinary Morning,” before campaign-wide asset production.

## 1. Visual promise

Use grounded, simplified realism: credible adult proportions, everyday clothes, recognizable shops, and restrained materials. Neral begins with warm daylight, painted shutters, trees, and laundry. After the attack, preserve familiar landmarks beneath dust, damaged signs, and blocked routes.

Ayan is a neighborhood repairman. His posture, bag, phone, and gestures communicate that identity. Avoid tactical clothing, heroic combat poses, exaggerated musculature, and a permanent sprint. Close views emphasize hands and readable expressions; distant crowds convey a populated place without requiring individual simulation.

## 2. Source and runtime ownership

Planned production paths:

| Purpose | Canonical location | Owner of changes |
| --- | --- | --- |
| Editable Blender masters | `assets_source/blender/` | Artist |
| Texture painting masters and export recipes | `assets_source/textures/`, adjacent asset recipe | Artist |
| Exported models | `game/assets/models/` | Rebuilt from approved masters |
| Runtime texture images | `game/assets/textures/` | Rebuilt from approved masters |
| Godot materials and assembled scenes | `game/materials/`, `game/scenes/` | Godot integration |

Keep `.blend` files outside `game/`. Deliver explicit `.glb` exports so a runtime build does not depend on opening an artist's Blender installation. Godot supports configurable scene importing; use its import settings and an assembled wrapper scene to separate imported art from game behavior. [G1]

Record each asset's source revision, exact Blender version, export collection/options, animation sampling rate, output path, checksum, and review result in an adjacent export recipe. Re-export into a clean checkout and compare geometry, materials, animation names, and dimensions. Document every required correction.

## 3. Scale, pivots, and assembly

Project conventions are one Blender unit per meter and a 0.25 m snapping grid. Begin with 2 m and 4 m facade sections. Ayan's proposed height is 1.75 m; other adults vary naturally. Prototype doors at approximately 0.95 m wide by 2.1 m high and passages at least 1.6 m wide. These are art starting dimensions, subject to controller and camera clearance tests.

Place character origins at ground contact, modular building origins at a documented snapping corner, and door origins at their hinge. The assembled Godot character faces its agreed local forward direction, `-Z`; verify orientation using a labeled axis fixture and a one-meter cube instead of repairing mistakes with negative scales. Create simplified collision shapes separately from decorative detail.

Apply object rotation and scale before rigging. Do not indiscriminately apply transforms to an animated armature: Blender warns that applying armature transforms does not update pose locations, animation curves, or constraints. Preserve useful pivots rather than applying every object's location. [B1]

## 4. Chapter 1 asset package

The manifest is [ASSET_REGISTER.csv](ASSET_REGISTER.csv). The original production entries remain **planned**. The appended M0 fixture entries identify actual original source, runtime export, and generator files; their provenance and measured geometry are recorded in [the M0 asset recipe](M0_ASSET_RECIPE.md). In-engine device approval remains a separate gate.

| Package | Concrete first delivery |
| --- | --- |
| Characters | Ayan; neighbor; Lena at shelter; three reusable background adult bases |
| Street kit | Straight/corner facades, doors, shutters, windows, pavement, curb, alley wall, roof cap |
| Play spaces | Repair shop interior, courtyard junction, library entrance and small arrival area |
| Recognizable props | Repair bench, radio, phone, stool, shelf, handcart, bags, shelter sign, noticeboard |
| Changed environment | Matching intact/damaged facade sets; one collapsed background section; three readable route blockers |
| Skyline and effects | Distant transport silhouette, missile trails, impact flash, bounded dust, falling fragments |
| Performance variants | Simplified meshes, reduced texture sets, and grouped distant dressing |

Build the scale fixture and one complete street segment first. Approve it in both platform builds before multiplying buildings. Mira needs a voice asset for the initial phone conversation, not a completed on-screen character for this slice.

## 5. Materials, meshes, and export

Share plaster, concrete, metal, glass, cloth, wood, and asphalt materials. Reuse trim sheets; reserve unique textures for Ayan and close interaction props. Bake unsupported procedural appearances into textures. Blender exports meshes, materials, textures, skinning, and animation to glTF, whose material system differs from Blender's. Inspect the exported result. [B2]

Export only the approved collection with required UVs, normals, tangents where needed, and approved animation clips. Verify applied modifiers, triangulation, texture references, material slot names, and absence of accidental cameras, lights, hidden high-detail meshes, or unused animation takes. Blender converts exported polygons to triangles, and UV or shading splits can increase exported vertex counts; inspect the runtime asset rather than trusting the authoring viewport count. [B2]

Use stable material names. Extract materials or assign external Godot materials when engine-specific tuning is needed. Godot preserves extracted material edits on reimport, but renaming a source material breaks that association; rename deliberately and reconnect it. Review the assembled scene because the import preview can show source materials instead of external overrides. [G2]

## 6. Character and animation conventions

Use one documented humanoid bone hierarchy, a neutral rest pose, consistent attachment sockets, and stable clip names. Bake the exported deformation animation and verify it in Godot; control rigs stay in the Blender master. Initial clips: idle, walk, cautious walk, short run, crouch idle/move, inspect phone, repair, carry, handcart assist, flinch, stand recovery, talk, and seated rest.

Prefer in-place locomotion driven by the controller. Any authored root movement requires explicit ownership and collision review. Begin with 30 fps animation sampling as an unverified production target. Test foot contact, transitions, bag clipping, stair traversal, and close camera proportions on both input schemes. Cinematic posing never silently changes gameplay capsule dimensions.

## 7. Authored destruction and environment states

Use named `intact`, `damaged`, and selected `collapsed` states. Each state package owns its matching visuals, static collision, navigation data, route markers, occluders, and lighting assumptions. A persistent story event changes that package once; checkpoint restoration loads its resulting state directly.

Large collapsing silhouettes use authored animation and finite effects. Small fragments are cosmetic, capped, and removed after a bounded lifetime. Required traversal depends on stable authored surfaces rather than random debris. Switch navigation and collision coherently before returning control; confirm no characters remain inside newly solid geometry. Bake or validate lighting separately where the changed geometry makes the previous lighting visibly incorrect.

## 8. Initial profiling hypotheses

These unmeasured starting budgets require hardware and renderer profiling. Godot documents LOD, visibility ranges, occlusion, lighting, transparency, and skinned-animation tradeoffs. [G3]

| Item | Android starting target | Windows starting target |
| --- | --- | --- |
| Performance scene | 30 fps; roughly 720p internal | 60 fps; 1080p |
| Nearby fully animated civilians, excluding Ayan | 6 | 12 |
| Distant crowd groups | 4 simplified groups | 8 simplified groups |
| Local lights affecting the active street | 2 unshadowed | 4 unshadowed |
| Shadowed directional lights | 1 | 1 |
| Usual texture size | 512–1024; selected 2048 | 1024–2048 |
| Dust/lighting treatment | Bounded particles; no volumetrics | Optional additional atmosphere after profiling |

Use mesh LOD and grouped distant geometry; lower update frequency for background animation. Set actual triangle, draw-call, texture-memory, and effects budgets after profiling the representative street. Essential characters, obstacles, interaction readability, and cinematic outcomes stay identical across tiers.

## 9. Art acceptance gates

1. **Blockout:** Correct scale; shop-to-shelter routes and camera clearance work with touch and keyboard/controller.
2. **Export:** Fresh import has correct orientation, clips, materials, textures, and bounds; a re-export preserves wrapper behavior.
3. **State transition:** Every destruction state has correct collision/navigation; skip, replay, and reload produce matching routes.
4. **Readability:** Phone-sized screenshots preserve signs, faces, silhouettes, and interactable contrast with reduced effects.
5. **Performance and provenance:** Representative Android and PC builds record sustained frame times and memory; every shipped asset has documented authorship or permission.

## Primary references

Checked 8 December 2026. Reference versions explain behavior; installed tool versions must be recorded before production.

- [B1 — Blender: Apply transforms](https://docs.blender.org/manual/en/4.5/scene_layout/object/editing/apply.html).
- [B2 — Blender: glTF 2.0 export](https://docs.blender.org/manual/en/latest/addons/scene_gltf2.html).
- [G1 — Godot: Importing 3D scenes](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/index.html).
- [G2 — Godot: Advanced Import Settings](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/advanced_import_settings.html).
- [G3 — Godot: Optimizing 3D performance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html).
