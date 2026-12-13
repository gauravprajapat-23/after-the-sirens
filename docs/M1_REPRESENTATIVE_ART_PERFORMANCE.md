# ATS-M1-07 — representative artwork and performance baseline

Status **In progress**; M1-05/M1-06 Windows and Android acceptance **not run**. No accepted asset or sustained performance measurements are claimed.

## Implemented

- `game/src/art/m1_representative_civilian.gd` builds an original, lightweight character silhouette with torso, head, clothing, backpack and articulated arms/legs from basic meshes. Used by the temporary M1 companion instead of its original capsule visual. Collision remains unchanged. The procedural model is a **representative placeholder**, not Blender-authored final art, rig or animation.
- `game/src/performance/m1_perf_sampler.gd` collects 120 active half-second samples (approximately 60 seconds of unpaused scene time) of Godot's main-thread process/physics monitors and static memory. Stores only local report `user://m1_performance_report.json` when explicitly started by `--profile-m1`. It does not measure GPU total frame time or phone temperature; record those separately.
- `game/tests/test_m1_representative_art.gd` asserts parts, movement, sample percentile, and absence of invented data.

## Test locally (Windows)

```powershell
godot --headless --editor --path game --quit
godot --headless --path game --script res://tests/test_m1_representative_art.gd
godot --headless --path game --script res://tests/test_m1_companion_lifecycle.gd
godot --headless --path game --script res://tests/test_m1_cinematic_lifecycle.gd
godot --path game -- --profile-m1
```

In the final run, move around, open the destroyed phase and trigger the cinematic; retain the report and record actual Windows hardware/GPU and FPS/frame-time observations. On Android use a locally exported debug APK, check CPU/GPU capture via Android Profiler or platform tools, record phone model, temperature trend, touch and visual observations. Repeat a longer 10–15 minute stress session; the opt-in 60s sampler is not a substitute for a sustained thermal test. Never delete or overwrite live user save data for performance tests.

## Remaining acceptance gaps

Representative Blender source model; actual authored modular environment review; headless engine parser/import; physical Windows and Android character/camera/collider inspection; GPU frame time, heap memory, sustained thermal trends, device input tests. See `docs/M1_CINEMATIC_ACCEPTANCE.md`. Task cannot be accepted without evidence.

## Modular environment and staged effects

Added a procedural storefront (walls, window, door, awning, rubble) as a lightweight representative scene, instantiated only when the existing Blender street package is missing. It does not duplicate authored art or alter collision/navigation. The cinematic drives its bounded ambient glow and dust from the deterministic timeline and resets the effects on handoff. This remains placeholder art.

Run `godot --headless --path game --script res://tests/test_m1_modular_environment.gd` then existing M1 suites. Visual overlap, performance, original Blender assets, mobile GPU and thermal results remain unverified.

## M1-07 validation fixes

The imported Blender street now renders only when all three required fragments load. Partial packages are hidden before the fallback storefront is added, avoiding duplicate meshes in the preview. This affects visuals only, not physics or navigation. The opt-in performance report now also includes observed frame-interval peaks per 0.5-second sample, separate from Godot's CPU process/physics monitor. These values can reveal stutter but do not constitute true GPU frame time, FPS percentile, Android temperature, or a sustained performance acceptance result. Re-run an engine import and visual inspection before marking the batch verified.

## Shared lightweight ambient effects, full import parity

`m1_ambient_impact.gd` now provides the same original 2-quad, no-strobe impact layer regardless of whether the Blender street package is complete, partial, or absent. The renderer uses explicitly alpha-transparent unshaded materials and reduced-effects opacity limits; setting intensity to zero hides both quads. Existing collision and navigation remain untouched. The older fallback-specific glow/dust are kept disabled to avoid double-rendering. `test_m1_ambient_impact.gd` checks opacity bounds, invalid inputs, visibility reset, and standalone operation. Art review and both physical device gate results remain Not run.

## Civilian silhouette iteration

Added small backpack straps, jacket patch, basic facial markers and shoes to the low-poly companion. Walking swing transitions ease toward the pose instead of snapping on a walk-to-idle change. These primitive details are temporary reference geometry and do not replace reviewed character art, facial animation or a Blender rig. Companion body collision is unchanged; updated art fixture assertions cover representative parts.

## Extended local performance capture

A new **opt-in** `--profile-m1-extended` mode records 1,800 half-second sampling buckets (15 minutes of unpaused scene time) and writes `user://m1_performance_extended.json` only when all buckets are captured. The existing `--profile-m1` mode remains a 60-second run with its previous output path. Reports include the target bucket count, elapsed unpaused sampling time, and count of half-second buckets containing a frame interval over 33.3 ms. These values are diagnostic, **not** GPU profiling or a claim that 30 FPS was continuously sustained. Engine pause excludes samples; thermal readings and device information must still be logged manually. No telemetry, uploads or game saves are touched.

```powershell
godot --path game -- --profile-m1-extended
```
