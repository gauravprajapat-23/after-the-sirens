# ATS-M1-04 — Group checkpoint integration

Based on `docs/SAVE_DATA_AND_STATE.md`, `docs/TECHNICAL_ARCHITECTURE.md` and `docs/QA_AND_ACCEPTANCE.md`.

**Scope committed:** the existing checksum-verified, versioned, generation-retaining save store now accepts a strictly validated additive `companion` subobject in the snapshot. The original six-field M0 snapshot remains readable; on load it receives a known, explicitly identified test companion with an authored safe spawn. The companion state saves a stable ID, following/waiting/regroup intent, valid route and bounded position. It does not serialize a NavigationAgent or live node.

Route transitions revise the world state and group route together, preserving wait intent and converting blocked east routes to the west corridor. G/controller X/touch companion commands request an immediate checkpoint, and app focus-loss keeps the existing best-effort snapshot path. New-session and load restore the saved companion intent, not the last visible proxy. Unsafe debris positions are redirected to the phase's safe anchor.

**Limitations:** this remains an M1 prototype additive domain schema rather than the full future campaign's explicit migration system. It has one mandatory temporary test companion; it does not yet persist optional group membership, supplies, timers, pending events, chapter-start recovery, story commitments or cinematic handoff. Corrupt/newer-version recovery protections remain in the existing store. It cannot be marked ATS-M1-04 Accepted.

**Unexecuted local checks:**
```sh
godot --headless --path game --script res://tests/test_m1_group_save.gd
godot --headless --path game --script res://tests/test_m0_state.gd
godot --headless --path game --script res://tests/test_m0_integration.gd
godot --headless --path game --script res://tests/test_m1_phase_persistence.gd
godot --headless --path game -- --smoke-test
```
Run these and a full physical Windows/Android interruption/restart test before acceptance. No CI, merge or deployment.

## Protected chapter-start continuation

A protected checkpoint is now kept in the separate `chapter_start/` directory under each session. It uses exactly the existing validated save format and separate generation numbering; ordinary rotation never touches it. It is write-once: a valid existing protected copy cannot be overwritten, and an unreadable/incompatible protected copy is preserved instead of reset. Fresh sessions require a protected copy before activation. On first launch of a previously empty session, the initial ordinary state is protected; existing sessions with progress are not retroactively assigned a fictitious chapter start.

F8 is an **explicit** chapter-start recovery preview: it restores the protected state into the running scene, without automatically publishing it over ordinary save generations. F9 still loads regular progress. If an older save is corrupt or newer than this build, its files are retained. A player must deliberately save recovered play to publish a new normal generation, subject to the existing read-only guard. There is not yet a mobile chapter-start recovery button or an irreversible-choice confirmation dialog.

Test `res://tests/test_m1_chapter_recovery.gd` and prior M0/M1 tests; this is not evidence of platform-level crash durability until interrupted writes are exercised on Windows and Android.

## M1-04 bounded campaign facts (13 December 2026)

Added a validated additive `progress` object to the existing single-writer state, with an objective ID (`repair_radio` / `reach_shelter`), bounded water and bandage counts, a remaining gameplay timer in seconds, one pending transition ID and a deduplicated list of applied event receipts. Existing six- and seven-field snapshots migrate in memory without touching their original bytes. Radio repair now changes the active objective in its existing idempotent operation. Domain transactions `use_supply`, `set_timer_remaining`, `start_event`, and `finish_event` validate before updating revision. The existing store persists and restores those fields as a single checkpoint. Timer time is *logical duration only*: no wall-clock subtraction; automatic timer simulation and cinematic orchestration remain pending. This is a deliberately small chapter 1 model, not full inventory, evidence, or later campaign semantics.

Run `godot --headless --path game --script res://tests/test_m1_progress_save.gd` and all M0/M1 suites. Not executed in this environment.
