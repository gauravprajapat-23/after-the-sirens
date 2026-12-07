# M0 evidence — 8 December 2026

The final local `tools/build_m0.py` run exited 0. It ran 42 state checks,
45 storage checks, and 21 scene assertions, exported Windows x86_64 and
Android arm64 debug packages, and verified APK signature, 16 KB library
alignment, package identity, manifest SDK levels, ABI, and no Internet permission.

`local-results.json` records the observed steps and build digests.
`source-manifest.json` records each source file's SHA-256 after import, including
the exact `.import` and `.uid` metadata used by the builds. This local run was
made before the implementation commit: its base revision is the documentation
commit and `working_tree_dirty` is honestly true. Do not interpret that base SHA
as containing the implementation. The per-file manifest identifies the actual
build inputs; a clean repository/CI run is separate evidence.

The two layout captures used the actual Godot Mobile renderer with Vulkan
1.4.305 on Linux llvmpipe/LLVM 19.1.7, a local virtual display, and Dummy audio.
Their sizes are 1280×720 and 1440×648. Logs and image digests are recorded here;
PNG images are kept in the build artifact's `captures/` directory. These are
rendered desktop/touch-layout checks, not Windows GPU or physical phone tests.

Physical Windows launch/input/close, Android install/touch/suspension/restart,
named reference devices, and sustained representative performance remain open.
Injected touch events establish routing only. Simulated corrupt files do not
establish recovery from an actual OS interruption while writing.

The original story remains unchanged. This scene is the M0 scale and export
fixture, not a completed campaign chapter. Use [M0 validation](../../M0_VALIDATION.md)
for the physical smoke procedure and current milestone status.

## Published source and CI

Implementation commit `1fe35d2cf85674014b5f27d70d8ac27cdbaa95ba` passed a clean-checkout run and [GitHub Actions run 47907259109](https://github.com/gauravprajapat-23/after-the-sirens/actions/runs/47907259109). `clean-checkout-results.json` records the former; `ci-build-results.json`, `ci-source-manifest.json`, `ci-capture-results.json`, and `github-run.json` record the latter. Both CI jobs passed. `windows-native-smoke.log` contains the 21 successful assertions emitted by the exported executable on Windows Server 2022. This proves headless native execution and leaves physical GPU/input behavior open.

The captured CI images were downloaded and visually inspected. Desktop and wide touch layouts show the imported courtyard, proxy, HUD, and appropriately placed controls. Physical cutouts, touch feel, heat, and sustained performance remain untested.
