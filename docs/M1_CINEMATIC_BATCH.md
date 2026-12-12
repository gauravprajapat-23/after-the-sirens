# ATS-M1-05 — Attack intro cinematic test slice

Implemented a short original title-card/subtitle sequence triggered with F7 and skippable with Space or a touch/click Skip button. It deliberately uses low-cost fade/title visuals rather than pretending final attack art, animation or voice assets exist.

The main controller saves a pending event before disabling movement, and watch/skip both call a single completion domain transaction that marks the receipt, switches the district to disrupted and closes the east companion route. Only a successfully saved completion is projected into the scene. On load, an unfinished pending event replays from the beginning; an applied receipt never replays. Pause holds the sequence timer, and the handoff restores the player's validated safe position and normal UI/control. Ordinary-world time does not tick during the sequence.

Still pending before milestone acceptance: authored camera shots and impact VFX, full controller/touch accessibility and back/pause test, interruption recovery under native Android process termination, Windows/Android device runs, subtitle accessibility/reduced-flash settings, measured frame pacing and a passing full regression run. The sequence is a **functional prototype**, not production cinematics.

## ATS-M1-05 camera and accessibility continuation

Added a world-camera track with three authored observation shots in the courtyard, deterministic 9-second timing, and return to the prior player camera at handoff. The original 3D scene renders behind a legible dark overlay and captions. The default is **reduced effects enabled** (no strobing), with adjustable larger subtitles and on-screen switches. A distinct cinematic input layer now receives pause/skip before HUD GUI interception; Escape/controller Start toggles pause, Space/controller A skips, with click/touch buttons for both. Pause holds cinematic elapsed time without altering the stored gameplay timer. These options are provisional session options; saved accessibility preferences remain pending.

The camera shot geometry, engine GUI focus, button layout, world import and animation need manual Windows/Android visual validation. Rendering cannot be certified through static assertions. Added extra state-parity checks, but still need engine execution, Android process-termination tests and actual GPU measurements.

## Handoff and effects follow-up

A pending intro loaded from a validated checkpoint now reuses that receipt without another redundant 'start' generation. Starting the demo intro requires the radio to have been repaired. Added bounded non-strobing impact glow and dust-horizon bands, driven by deterministic shot/timeline functions; reduced-effects mode substantially lowers intensity. Headless assertions cover camera-shot boundaries and effect intensity limits, but visual inspection is still required. No proprietary cinematics, sound or finished animation assets have been added.

## Save-failure hardening and lifecycle behavior

When completion cannot be committed, the cinematic remains active with player and companion movement disabled, retaining the verified pending receipt and presenting a retry button; successful retry completes the same event once. Focus/background changes during playback pause and clear inputs but do not write new mid-cinematic actor snapshots. A later load still replays the saved pending event. The UI needs physical touch and controller verification, particularly the retry button under failed I/O. This behavior deliberately prevents gameplay from continuing in the ordinary phase after an unsaved destruction handoff.

## Automated scene-level lifecycle suite

`game/tests/test_m1_cinematic_lifecycle.gd` constructs an actual CanvasLayer, Camera3D and Node3D world; it asserts accessible defaults, camera takeover/release, pause freezing, exactly-once completion, checkpoint-failure retry and restart from zero. Run with Godot headless and retain stdout/stderr as test evidence. It does not replace device touch, GUI layout or Android kill/restart testing.

## ATS-M1-05 save/load and focus isolation

Normal Save calls now explicitly decline while the cinematic is active, avoiding a corrupted logical timeline from a live actor snapshot. The only valid persistent transitions remain the pending-start transaction and the atomic final completion. A pending cinematic loaded while the pause menu is open unpauses and replays from the beginning; normal rendering/camera controls are restored before replay. Cinematic pause uses its visible own controls instead of focusing the hidden HUD pause layer. Save-and-exit during an active cinematic reports the protected pending checkpoint instead of writing inconsistent state. Added assertions that failure feedback clears at handoff.

These are source-level changes awaiting a Godot parser and lifecycle run. Device suspension/force termination and real input tests are still required for acceptance.

## Responsive cinematic controls and retry gating

The cinematic toolbar is now an anchored `HFlowContainer` that wraps focusable minimum-52px actions instead of stacking fixed pixel coordinates. On narrow mobile viewports, skip/pause, reduced effects, subtitle size and retry reflow. Ordinary skip is disabled after a completion-write failure; only the explicit retry button may request that completion again. Tests assert the real toolbar/control hierarchy. Physical 360–640 logical-pixel layout and focus navigation still require a Godot GUI pass; there is no claim of visual QA success.

## Acceptance execution

See `docs/M1_CINEMATIC_ACCEPTANCE.md` for host-parser tests, Windows and Android scenario matrix, safe failure injection boundaries, expected outputs and required evidence. All items remain unchecked until run on the actual engine and devices.
