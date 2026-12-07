# M0 validation and physical smoke guide

**Milestone:** In progress. **Evidence date:** 8 December 2026.  
**Branch:** `feat/m0-cross-platform-smoke`.  
**Scope:** Shared Windows/Android courtyard testing asset import, scale, movement, one interaction, and local checkpoints.

The owner selected a **mid-range Windows PC and phone** as the intended tier. Exact reference machines and supported minimum specifications remain pending. M0 closes after matching exports pass physical acceptance and the tool/device decisions are recorded; the eight-chapter campaign remains future work.

## 1. Current evidence

| Area | Result | Evidence and remaining boundary |
| --- | --- | --- |
| State/file-persistence suites | **87 checks passed** | 42 state + 45 storage checks; [logs and exact source manifest](evidence/m0/README.md) |
| Blender source/export | **Passed** | Actual Blender 4.3.2 generated editable source and self-contained GLB |
| Fixture scale | **Passed in source/export checks** | 1 m cube; 1.75 m mannequin; exported cube and radio/spawn coordinates checked |
| Fixture rebuild | **Passed** | Independent output-directory regeneration produced byte-identical GLB/runtime metadata |
| Godot integration/import | **Passed headless** | 21 scene assertions; real GLB/metadata loading, radio/save loop, safe restore, startup protection, and injected touch routing |
| Rendered layouts | **Captured and inspected** | Actual Godot Mobile renderer at 1280×720 and 1440×648 on Linux software Vulkan/llvmpipe; audio disabled for captures; not physical Windows/Android evidence |
| Windows native export | **Exported** | x86_64 debug executable; final build hashes and checks recorded below |
| Android native export | **Exported and package checked** | ARM64 debug APK; signature, 16 KB library alignment, AAPT2 manifest inspection; installation remains untested |
| Workflow execution | **Passed** | [Both jobs succeeded](https://github.com/gauravprajapat-23/after-the-sirens/actions/runs/47907259109); tested implementation commit `1fe35d2cf85674014b5f27d70d8ac27cdbaa95ba` |
| Fresh repository checkout | **Passed** | 108 assertions from a clean checkout of the published commit; [result](evidence/m0/clean-checkout-results.json) |
| Native Windows execution | **Passed headless** | Exported EXE ran on Windows Server 2022; 21 scene checks passed; [runtime log](evidence/m0/windows-native-smoke.log). Physical GPU/input playtest remains open |
| Physical Windows smoke | **Not run** | Named machine, graphics driver, input devices, and results pending |
| Physical Android smoke | **Not run** | Named phones, OS/API, touch/lifecycle results, and observations pending |
| Sustained representative performance | **Not run** | M0 courtyard alone cannot establish finished-chapter performance |
| Final production baseline | **Not locked** | Depends on paired smoke and reference hardware |

The source manifest is `assets_source/blender/m0_export_manifest.json`; runtime metadata is `game/assets/models/m0_scale_courtyard.metadata.json`. The GLB has 2,412 triangles, 4,652 exported vertices, 114 meshes, 118 nodes, and 15 materials. Source/GLB total approximately 329 KB. These are asset measurements, not frame-rate claims.

## 2. Toolchain and export record

| Component | Current value | Status |
| --- | --- | --- |
| Godot | 4.7.2 | Executed for M0; final production lock pending |
| Blender | 4.3.2 | Actual fixture generator; production candidate remains a separate decision |
| Java | 17.0.21.1+2 | Installed and used for debug APK signing |
| Android command-line tools | 13114758 | Installed; SDK packages managed locally |
| Android SDK platform | android-36 | Installed; matches the exact Godot 4.7.2 template target |
| Android build tools | 36.1.0 | Installed; apksigner, zipalign, and AAPT2 executed |
| Export templates | Matching Godot 4.7.2 | Installed after checking the official release SHA-256; both debug templates exported |

The exact candidate versions and download hashes are in [`tools/toolchain.lock.json`](../tools/toolchain.lock.json). Godot 4.7.2's [versioned Android configuration](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/app/config.gradle) specifies SDK 36 and build-tools 36.1.0; these supersede the older SDK 35 example on the general stable export guide for this candidate. No NDK/custom native code is compiled in this built-in-template export.

The built-in APK declares minimum API 24 and targets API 36. Initial mid-range device trials should use Android 10/API 29 or newer with suitable Vulkan support; that is a provisional test profile, not a proven support floor. The engine's default graphics fallback remains available. Final renderer behavior must be recorded on each device. The package has only `arm64-v8a` libraries and requests no Internet permission. SDK overrides require a custom Gradle build; this M0 preset deliberately uses the matching built-in template.

Package inspection uses the current SDK's AAPT2. The older `aapt` tool rejected the engine-generated string-valued `android:required` attributes; AAPT2 reads the same APK and manifest successfully. This tool compatibility finding does not substitute for physical installation.

Export presets are `Windows Desktop` and `Android Debug`. Local orchestration is:

```sh
python tools/build_m0.py --godot godot
```

Set `ATS_JAVA_SDK` to the JDK root and `ATS_ANDROID_SDK` to the Android SDK root before Android export. Expected outputs are `builds/m0/windows/AfterTheSirens-M0.exe` and `builds/m0/android/AfterTheSirens-M0.apk`. These paths describe the build contract; the evidence table records whether files were actually produced and checked. Debug packages are development artifacts, with final release signing and store preparation outside M0.

## 3. Open the source and run tests

Clone the working branch, import `game/project.godot` in Godot 4.7.2, and run the project. The checked-in GLB avoids a Blender dependency during ordinary engine import. The two small binary fixtures have [ADR-013's ordinary-Git exception](DECISIONS_AND_RISKS.md#adr-013--temporary-storage-exception-for-the-m0-fixture); broader LFS transfer remains open.

With `godot` available on the command line, from the repository root:

```sh
godot --editor --path game
godot --path game
godot --headless --path game --script res://tests/test_m0_state.gd
godot --headless --path game --script res://tests/test_m0_integration.gd
godot --headless --path game -- --smoke-test
```

Run commands separately and retain test exit codes/suite summaries. The integration suite creates isolated test directories; do not modify an active gameplay save to reproduce its corruption cases. Rebuild art using [M0 asset recipe](M0_ASSET_RECIPE.md).

## 4. Controls and expected loop

Windows uses WASD movement, Shift run, right-mouse drag or arrow-key look, E interaction, F5 save, F9 load, and Esc pause. Controller mappings use left/right sticks, A interaction, left shoulder/LB run, and Start pause; menu focus exposes save/load. Record actual tested controller models.

Android uses the lower-left movement pad, right-side look drag, Run/Interact controls, and Save/Load/Pause buttons. Native touch handling still needs physical multitouch and lifecycle verification.

Restore the radio once, save, move away, and load. Position and repaired state should restore together; repeating interaction must keep the completed-action count at one. “New session” selects a separate save directory and retains earlier files. M0 does not include a full save-slot browser.

## 5. Physical Windows smoke

Use the exported executable independently of the editor. Record CPU, GPU, RAM, Windows/driver versions, resolution, renderer, controller if used, source revision, and executable/package SHA-256.

| Case | Procedure | Pass condition |
| --- | --- | --- |
| W-01 Launch | Start the export from a fresh extraction | Courtyard/HUD appear without missing GLB/material errors |
| W-02 Scale/traversal | Compare proxy, cube, mannequin; traverse doorway and steps | Credible scale; no invisible wall, fall-through, or stuck controller |
| W-03 Input/camera | Walk/run/look, release controls, approach walls | Responsive motion that stops; usable camera and correct mouse release |
| W-04 Repair | Approach radio and interact repeatedly | Exactly one completed action; distant/unavailable interaction does not complete it |
| W-05 Save/load | Save at a landmark, move away, load | Position and repair restore consistently; errors are visible if saving fails |
| W-06 New process | Save, exit, launch export again | Latest valid selected-session checkpoint is recoverable |
| W-07 Pause/focus | Pause while moving, release keys, resume; switch application focus | No stuck movement/look; usable pause menu |
| W-08 Controller | Test sticks, repair, run, pause, and menu focus | Correct behavior on the named model; otherwise record Not run |
| W-09 Separate session | Start a new session after saving the first | New state begins and earlier files remain |

Attach a launch screenshot and short traversal/repair/save recording. Record available frame-time/memory observations with the device and scene; do not infer universal performance from this courtyard.

## 6. Physical Android smoke

Install the matching debug APK and retain its package identity/SHA-256. Record phone model, SoC/GPU, RAM, Android/API, display, battery/charging state, and any system game mode. An exported APK or emulator result does not complete these checks.

| Case | Procedure | Pass condition |
| --- | --- | --- |
| A-01 Install/launch | Install and open in landscape | Startup succeeds with readable UI and required assets |
| A-02 Multitouch | Move and look together; add Run; vary finger-release order | Independent controls; no stuck movement, running, or looking |
| A-03 Edges/UI | Use controls near gestures/cutout; tap HUD | Essential information/actions remain reachable without accidental input |
| A-04 Traversal/repair | Traverse doorway/steps; repair; repeat Interact | Same collision and one-repair result as Windows |
| A-05 Save/load | Save, move away, load through native buttons | Position/repair restore with readable feedback |
| A-06 Background | Save; hold movement, press Home, return/resume | Touch state is cleared; no unexpected motion; checkpoint remains valid |
| A-07 Restart | Save successfully, close/force-stop through OS controls, relaunch | Last committed checkpoint is recovered; do not clear app storage |
| A-08 Back/pause | Use Android Back and app Pause/Resume | Predictable navigation without trapped input |
| A-09 Observe | Repeat the loop for 10–15 minutes | Record stutter, memory, heat/battery, and restarts as preliminary evidence |

Unsaved movement is not promised after abrupt process termination. Check the last successfully committed state and record interruption timing when investigating failures.

## 7. Recording and acceptance

For each run record tester/date, source commit, build filename/hash, tools/templates, device/input details, executed case IDs, pass/fail/not-run, screenshots/logs, observed metrics, and defects. Keep headless tests, native exports, and physical results distinct.

M0 remains open until required Windows/Android cases pass on named reference hardware, export outcomes are recorded, source/assets survive clean checkout, and the coordinator locks tools and provisional budgets. Broader LFS materialization remains explicitly unverified until separately tested. Record unresolved failures and next actions before expanding into later content milestones.

## 8. Local build evidence

The final paired command exited **0**. [Recorded results](evidence/m0/local-results.json) identify all steps and artifact digests; the [source manifest](evidence/m0/source-manifest.json) identifies the exact working files used before publication. [Evidence notes](evidence/m0/README.md) explain provenance and limitations.

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `windows/AfterTheSirens-M0.exe` | 103,308,944 | `cb8f437f4315de327af0c46b660b4ff0b1a4f01264743000ac5e3966ccd76a8c` |
| `android/AfterTheSirens-M0.apk` | 28,453,374 | `b5c4d19a33f1b2258a24e1c25d70682d3299c737345ed2726b9385ebfb7fc750` |

## 9. Published-source build

[GitHub run 47907259109](https://github.com/gauravprajapat-23/after-the-sirens/actions/runs/47907259109) passed both jobs for implementation commit `1fe35d2cf85674014b5f27d70d8ac27cdbaa95ba`. Its source checkout was clean. The Windows runner executed the actual exported EXE and passed all 21 scene checks. The Linux job repeated all 108 source assertions, exported both platforms, checked the APK, and captured both actual layouts.

The downloadable artifact is `after-the-sirens-m0-1fe35d2cf85674014b5f27d70d8ac27cdbaa95ba` in that run. It includes Windows/Android builds, runtime notices, captured PNGs, source manifest, and logs. GitHub retention is 14 days; rerunning the workflow regenerates development artifacts. The downloaded archive was checked against GitHub's SHA-256: `a23a235d5f2349d248a1fc35f0ac89673ef066ff5cec823d21fdf6d705d77cf2`.

| Published build | Bytes | SHA-256 |
| --- | ---: | --- |
| `windows/AfterTheSirens-M0.exe` | 103,308,944 | `c620448f761f23eb88ff435e672ba94eb2164b5c6c08af63225e707b3b35fd41` |
| `android/AfterTheSirens-M0.apk` | 28,453,374 | `61e9d5e86be8003e880d5d3d421900e645b11357eddca8bdac8f295eeeff7d7d` |

[CI results](evidence/m0/ci-build-results.json), [CI source manifest](evidence/m0/ci-source-manifest.json), [capture results](evidence/m0/ci-capture-results.json), and [workflow/job metadata](evidence/m0/github-run.json) preserve the evidence. Local and CI package hashes are recorded separately; compare a downloaded build with its corresponding record. No physical-device case was marked passed by these jobs.
