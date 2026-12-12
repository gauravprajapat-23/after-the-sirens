extends SceneTree
## ATS-M1-04 recovery is isolated from normal rotating generations.
const Store := preload("res://src/persistence/m0_save_store.gd")
const State := preload("res://src/domain/m0_state.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	var dir: String = "user://m1_chapter_recovery/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store = Store.new(dir)
	_check(store.load_chapter_start().get("code", "") == "not_found", "no implicit chapter-start")
	var fresh: Dictionary = State.fresh()
	_check(store.save_chapter_start(fresh).get("ok", false), "protected anchor saved")
	var changed: Dictionary = State.repair_radio(fresh)
	changed = State.advance_phase(changed, "disrupted")
	var first: Dictionary = store.save_state(changed)
	_check(first.get("ok", false), "current progress saves independently")
	_check(store.save_chapter_start(changed).get("code", "") == "already_exists", "anchor cannot be replaced")
	for index: int in range(5):
		_check(store.save_state(changed).get("ok", false), "rotation %d" % index)
	var protected: Dictionary = store.load_chapter_start()
	_check(protected.get("ok", false) and protected["state"] == fresh, "anchor survives rotating generations")
	var latest: Dictionary = store.load_state()
	_check(latest.get("ok", false) and latest["state"]["scene_phase"] == "disrupted", "normal state stays disrupted")
	var final_path: String = dir.path_join("generation_%010d.json" % int(latest["generation"]))
	var output: FileAccess = FileAccess.open(final_path, FileAccess.WRITE)
	if output != null:
		output.store_string("{interrupted")
		output.close()
	latest = store.load_state()
	_check(latest.get("ok", false) and latest.get("recovered", false), "truncated latest generation recovers")
	protected = store.load_chapter_start()
	_check(protected.get("ok", false) and protected["state"] == fresh, "protected chapter start survives corruption")
	var other: Dictionary = fresh.duplicate(true)
	other["player_position"]["x"] = 1.5
	_check(store.save_chapter_start(other).get("code", "") == "already_exists", "anchor immutable after corruption elsewhere")
	# A corrupt protected copy is evidence, not a slot we can silently reset.
	var guard_dir: String = "user://m1_chapter_recovery/corrupt_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var guarded = Store.new(guard_dir)
	_check(guarded.save_chapter_start(fresh).get("ok", false), "corrupt-fixture anchor created")
	var anchor_path: String = guard_dir.path_join("chapter_start").path_join("generation_0000000001.json")
	var anchor_file: FileAccess = FileAccess.open(anchor_path, FileAccess.WRITE)
	if anchor_file != null:
		anchor_file.store_string("{bad data")
		anchor_file.close()
	_check(guarded.load_chapter_start().get("code", "") == "corrupt", "corrupt protected copy reported explicitly")
	_check(guarded.save_chapter_start(changed).get("code", "") == "protected_unavailable", "corrupt protected copy cannot be overwritten")
	var reread: FileAccess = FileAccess.open(anchor_path, FileAccess.READ)
	_check(reread != null and reread.get_as_text() == "{bad data", "corrupt evidence bytes preserved")
	if reread != null:
		reread.close()
	print("M1_CHAPTER_RECOVERY: %d passed %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error("M1_CHAPTER_FAIL: " + label)
