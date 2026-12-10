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
