# M1-03: Neral repair street segment

This is **early modular scene geometry**, not final production-level Blender artwork.
It includes a two-storey repair-shop facade, apartment frontage, balcony, shutters,
windows, signage, lighting props and phase-specific fallen sign and rubble.

Files:
- `tools/blender/create_m1_street.py` is the editable **Blender reconstruction recipe**.
- `game/assets/models/m1_neral_street_{shared,intact,damaged}.glb` are initial glTF/GLB test exports produced with a minimal generator and uploaded to the repository.
- **No .blend file was generated or verified in this environment**, because Blender is absent. To establish true Blender source provenance, execute the generator below in Blender, inspect source and exports, record Blender version and rebuilt hashes, and commit the .blend after validating.
- `game/src/app/m0_world.gd` imports the 3 GLB packages; shared geometry remains fixed, and intact/damaged meshes switch with narrative phase. The M0 courtyard remains playable.
- The separate route blocker uses authored collision; the visual mesh and collision are aligned only approximately at this stage. Navigation baking and variant-safe companion routing remain pending.

Rebuild with Blender:

```sh
blender --background --python tools/blender/create_m1_street.py -- --output .
```

Open `game/project.godot` in Godot 4.7.2 to import GLBs; use **F6** to advance `ordinary -> disrupted -> aftermath` and F9 to restore a checkpoint. Input is a prototype authoring shortcut, not an authored story trigger. Run `test_m1_phase_persistence.gd` and the M0 regression tests. Inspect camera occlusion, scale, imported materials and obstacles on Windows/Android. No device or Blender runtime checks have yet passed for this batch.

Follow-up: replace cuboid blockout with authored bevels, facade trims, UVs, readable signs, believable irregular rubble meshes, original texture work, and coherent collision/navigation packages. Confirm unchanged M0 radio and player spawn, and correct phase persistence across app restart.

## Collision and route-graph continuation

The temporary damaged debris collision now uses the same center and box extents as the `rubble_main` GLB mesh: center `(5.25, 0.325, -3.12)`, dimensions `(1.55, 0.65, 0.75)` in meters. This aligns the dominant obstruction but **does not** supply mesh-accurate collision for smaller fragments. The blocker is disabled and enabled on the physics frame boundary while a phase transition is requested.

A deterministic route graph (`game/src/world/m1_route_graph.gd`) now exposes authored west shelter and east passage routes. `ordinary` opens both; `disrupted` and `aftermath` close east but preserve the west fallback. The graph is projected when `set_preview_phase` runs and restored from checkpoints. These are **gameplay navigation route contracts**, not a baked Godot NavigationMesh. NPC NavigationAgent3D, dynamic navigation map updates and paired-device traversal verification are still pending.

Run `res://tests/test_m1_route_graph.gd` and `--smoke-test` in the engine. The route graph is testable without Blender. Exact collision alignment still requires import and in-engine review.

## Restore safety for changed geometry

The M1 route graph now owns the same measured primary rubble footprint as the visible GLB and collision body. Before a loaded player is positioned, and before committing a phase transition, the session checks whether their saved position overlaps the new obstruction and requests a safe authored waypoint. This avoids relying solely on the timing of deferred physics collision changes. The scene still validates ground support and clearance before moving the character. This is a prototype safety layer; compound obstacles and detailed NavMesh validation are pending.

## Blender authoring refinement (source changes only)

The editable Blender recipe now defines additional shop door framing, facade trims, apartment pilasters, roof drainage, balcony spindles, shutter details, step details, bounded two-segment bevels and more natural icosphere-style fallen masonry. A Blender run would produce a master with independent shared/intact/damaged collections. **These additions are not yet present in the checked-in runtime GLBs**; they must be rebuilt from the source on a machine with Blender, imported in Godot, and compared against collision before acceptance. The conservative primary debris collision box remains intentionally distinct from irregular fragment display geometry. Do not claim the environment is photorealistic; this is a detailed modular low-poly prototype.

## ATS-M1-03 navigation surface prototype

`game/src/world/m1_navigation_surface.gd` now creates shared-vertex ground polygons in the M0 courtyard, excluding the radio workbench and the damaged debris footprint. The world owns a `NavigationRegion3D` and assigns a new phase-specific mesh when `set_preview_phase` changes the authored route availability. This is a **runtime-generated test surface**, not a Blender/NavigationMesh bake, and is deliberately conservative near visible obstructions. Do not mark M1-03 accepted until the resulting path corridors and collision are visually verified in Godot and on actual Android/Windows hardware. Pure geometry tests: `test_m1_navigation_surface.gd`.
