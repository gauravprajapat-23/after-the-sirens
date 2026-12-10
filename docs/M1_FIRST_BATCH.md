# ATS-M1-01/02 — first implementation batch

Source baseline: M0 review branch `feat/m0-cross-platform-smoke`; see `docs/PRODUCTION_PLAN.md`, `docs/TECHNICAL_ARCHITECTURE.md`, and `docs/M0_VALIDATION.md`.

## Implemented in this patch
- A reusable, typed camera-relative locomotion model separated from player scene and touch HUD.
- Crouch on keyboard C, controller B, and a hold-to-crouch native touch control.
- Consistent crouch-over-sprint priority; ceiling-space validation before standing.
- Camera pivot and capsule height follow crouch pose without altering persistent M0 save schema.
- Seven deterministic movement assertions in a headless Godot test script.

## Limitations and verification gates
The visible character remains the M0 **scale proxy**, not a rigged production civilian. Crouching is a simple prototype pose; obstacle vaulting, climbing, refined animation blends, contextual target registry, and the full reusable campaign architecture are **not yet implemented**. The M0 courtyard remains the main scene.

This environment cannot execute Godot or native Windows/Android binaries, so tests have **not been run here**. Run in order:
```sh
godot --headless --path game --script res://tests/test_m1_locomotion.gd
godot --headless --path game --script res://tests/test_m0_state.gd
godot --headless --path game --script res://tests/test_m0_integration.gd
godot --headless --path game -- --smoke-test
```
Then inspect standing clearance under overhead geometry and crouch-touch behavior on a real Android phone. Do not merge until the M0 suites and paired device smoke checks pass. No Actions run, deployment, or main-branch modification was requested or performed.

## ATS-M1-02 continuation — contextual selection (10 December 2026)

Implemented a read-only, stable-ID selector in `game/src/interaction/m1_target_selector.gd`. The radio now uses the selector for reach, while the existing physics raycast still enforces line-of-sight. It does not mutate the radio repair transaction, save format or story state. Added nine new pure selector assertions.

**Validation pending:** Godot is unavailable in the current execution environment; tests and builds have not run. Execute `godot --headless --path game --script res://tests/test_m1_target_selector.gd` followed by the earlier M0 and M1 tests, then review Windows and Android controls on actual hardware. A full registry of interactions, traversal, production animations and device acceptance remain outstanding.

## M1-03 import and phase smoke assertions

The runtime smoke suite now requires all three GLB street packages to import and verifies ordinary-to-disrupted-to-aftermath transitions, presentation and checkpoint restoration. These assertions have been added but **not executed** in this environment. `M1-03` remains In progress until Godot imports, Blender source regeneration and both physical platform checks pass. No CI has been triggered.
