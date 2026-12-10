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
