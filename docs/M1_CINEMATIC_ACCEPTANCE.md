# ATS-M1-05 — Local acceptance matrix (Windows and Android)

**Status: UNVERIFIED.** The connector environment cannot execute Godot 4.7.2, Blender, Android ADB or a physical Windows GPU; none of the below checks has been reported as passed.

## Host parser and regression

Use Godot 4.7.2 with exported import resources. On Windows PowerShell, from repository root:

```powershell
godot --headless --editor --path game --quit
godot --headless --path game --script res://tests/test_m1_cinematic_lifecycle.gd
godot --headless --path game --script res://tests/test_m1_cinematic.gd
godot --headless --path game --script res://tests/test_m1_progress_save.gd
godot --headless --path game --script res://tests/test_m1_group_save.gd
godot --headless --path game --script res://tests/test_m0_integration.gd
godot --headless --path game -- --smoke-test
```

Stop acceptance if the parser or any suite reports failure. Preserve stdout/stderr and exact Godot version.

## Interactive Windows acceptance

1. Open the game, repair the radio, press **F7**. Verify the player and companion cannot move and the cinematic camera takes over.
2. Press Esc and verify elapsed time, subtitles and camera are frozen. Resume and check the sequence continues rather than jumping to its end.
3. Restart a test session. Press Space or controller A to skip. Verify the final district, objective, supply count, timer value and companion route match a fully watched sequence.
4. Force-close the game after cinematic start but before completion. Restart. Confirm the pending cinematic begins at its safe opening without a second start receipt.
5. Force-close immediately after a verified completion. Restart. Confirm it does not play again.
6. Simulate storage failure (on a disposable test slot only), finish the intro and verify movement stays disabled, retry is visible and normal Skip is disabled. Restore writes, select Retry, confirm exactly one completion receipt.
7. Check whether camera shots clip facades or rubble, subtitles remain readable, and keyboard/controller focus reaches the settings and Pause/Resume controls.

## Android acceptance

1. Export an APK **locally**, install on the physical medium-spec phone, start a **test session**, repair the radio, then use the on-screen cinematic buttons.
2. At narrow portrait and landscape sizes, verify all controls reflow without overlap and every touch target responds once.
3. Background the game during the intro, return to foreground, verify it stays paused and buttons/held movement reset.
4. On a disposable test slot, force-stop the app after the pending checkpoint is verified. Restart and confirm restart-from-beginning semantics, not unintended completion.
5. On successful completion, force-stop and reopen; verify exact final phase, companion route, supplies, timer and event receipt.
6. Record prolonged frame time, thermal performance, accessible subtitles, reduced-effects display and safe area offsets.

Suggested manual ADB commands (user must supply package ID and paths):

```powershell
adb install -r .\path\to\after_the_sirens.apk
adb logcat -c
adb logcat -d > cinematic-android-logcat.txt
```

Never use a production save for corruption or disk-failure experiments. If the app fails to read a newer save, retain files and use a separate disposable session. Do not mark ATS-M1-05 Accepted unless all acceptance evidence is recorded.
