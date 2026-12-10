extends SceneTree
## Real file-I/O checks in an isolated test directory, never the user's M0 slot.

const State = preload("res://src/domain/m0_state.gd")
const Store = preload("res://src/persistence/m0_save_store.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _test_root: String


func _initialize() -> void:
	_test_root = "user://m0_save_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(_test_root)
	_test_roundtrip_and_corruption()
	_test_retention_and_temporary_files()
	_test_newer_versions()
	_test_valid_checksum_invalid_state()
	_test_envelope_and_io_errors()
	_remove_test_directory(_test_root)
	print(JSON.stringify({"suite": "m0_save_integration", "passed": _passed, "failed": _failures.size(), "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


func _test_roundtrip_and_corruption() -> void:
	var directory: String = _test_root.path_join("roundtrip")
	var store = Store.new(directory)
	_check(store.load_state()["code"] == "not_found", "missing save has an explicit not-found result")
	_check(not DirAccess.dir_exists_absolute(directory), "reading a missing save creates no files")
	var first: Dictionary = store.save_state(State.fresh())
	_check(first["ok"] and first["generation"] == 1, "first checkpoint is published as generation one")
	var state: Dictionary = State.repair_radio(State.fresh())
	state["player_position"] = {"x": 2.5, "y": 0.0, "z": -3.0}
	_check(store.save_state(state)["ok"], "repaired checkpoint saves successfully")
	var loaded: Dictionary = Store.new(directory).load_state()
	_check(loaded["ok"] and not loaded["recovered"] and loaded["state"] == state, "new store instance restores position and repair exactly")
	_check(typeof(loaded["state"]["interaction_count"]) == TYPE_INT, "loaded count remains an integer")
	var saved_bytes: String = _read(_path(directory, 2))
	var bad_state: Dictionary = state.duplicate(true)
	bad_state["player_position"]["x"] = INF
	_check(not store.save_state(bad_state)["ok"], "invalid snapshot is not written")
	_check(_read(_path(directory, 2)) == saved_bytes and not FileAccess.file_exists(_path(directory, 3)), "invalid save leaves previous bytes and generation intact")
	_write(_path(directory, 2), "{interrupted")
	loaded = store.load_state()
	_check(loaded["ok"] and loaded["recovered"] and loaded["generation"] == 1 and loaded["state"] == State.fresh(), "truncated latest save recovers the previous complete transaction")
	_check(_read(_path(directory, 2)) == "{interrupted", "recovery preserves the corrupt file")
	_check(store.save_state(state)["generation"] == 3, "new checkpoint never reuses a corrupt final generation")


func _test_retention_and_temporary_files() -> void:
	var directory: String = _test_root.path_join("retention")
	var store = Store.new(directory)
	for index: int in range(5):
		var state: Dictionary = State.fresh()
		state["player_position"]["x"] = float(index)
		_check(store.save_state(state)["ok"], "retention checkpoint " + str(index + 1))
	_check(not FileAccess.file_exists(_path(directory, 1)) and not FileAccess.file_exists(_path(directory, 2)), "only verified older generations are rotated")
	_check(FileAccess.file_exists(_path(directory, 3)) and FileAccess.file_exists(_path(directory, 4)) and FileAccess.file_exists(_path(directory, 5)), "three valid generations remain")
	var temporary: String = directory.path_join("generation_0000000006.json.tmp.interrupted")
	_write(temporary, "unfinished temporary snapshot")
	_write(directory.path_join("notes.txt"), "unrelated file")
	var loaded: Dictionary = store.load_state()
	_check(loaded["ok"] and not loaded["recovered"] and loaded["generation"] == 5, "unfinished temporary files are ignored")
	_write(_path(directory, 6), "bad final file")
	_check(store.save_state(State.fresh())["generation"] == 7, "corrupt final generation is skipped when allocating")
	_check(_read(temporary) == "unfinished temporary snapshot" and _read(directory.path_join("notes.txt")) == "unrelated file", "rotation leaves temporary and unrelated files untouched")
	_check(_read(_path(directory, 6)) == "bad final file", "rotation never deletes corrupt recovery evidence")
	_check(FileAccess.file_exists(_path(directory, 4)) and FileAccess.file_exists(_path(directory, 5)) and FileAccess.file_exists(_path(directory, 7)), "corrupt files do not count against three valid backups")


func _test_newer_versions() -> void:
	for kind: String in ["envelope", "domain", "content"]:
		var directory: String = _test_root.path_join("newer_" + kind)
		var store = Store.new(directory)
		store.save_state(State.fresh())
		var envelope: Dictionary = JSON.parse_string(_read(_path(directory, 1)))
		envelope["generation"] = 2
		if kind == "envelope":
			envelope["schema_version"] = Store.SCHEMA_VERSION + 1
		elif kind == "domain":
			var future_state: Dictionary = State.fresh()
			future_state["domain_version"] = State.DOMAIN_VERSION + 1
			envelope["payload_json"] = JSON.stringify(future_state)
			envelope["payload_sha256"] = envelope["payload_json"].sha256_text()
		else:
			envelope["content_version"] = "unrecognized-content"
		var bytes: String = JSON.stringify(envelope)
		_write(_path(directory, 2), bytes)
		var loaded: Dictionary = store.load_state()
		var expected_code: String = "incompatible_content" if kind == "content" else "newer_version"
		_check(not loaded["ok"] and loaded["code"] == expected_code and loaded["state"].is_empty(), kind + " incompatibility is not silently downgraded")
		var result: Dictionary = store.save_state(State.fresh())
		_check(not result["ok"] and result["code"] == expected_code, kind + " incompatibility blocks accidental overwrite")
		_check(_read(_path(directory, 2)) == bytes and FileAccess.file_exists(_path(directory, 1)) and not FileAccess.file_exists(_path(directory, 3)), kind + " incompatibility preserves all existing files")


func _test_valid_checksum_invalid_state() -> void:
	var directory: String = _test_root.path_join("validated_payload")
	var store = Store.new(directory)
	store.save_state(State.fresh())
	var good_envelope: Dictionary = JSON.parse_string(_read(_path(directory, 1)))
	for kind: String in ["bounds", "type", "phase", "count"]:
		var state: Dictionary = State.fresh()
		if kind == "bounds":
			state["player_position"]["x"] = 100000.0
		elif kind == "type":
			state["radio_repaired"] = "false"
		elif kind == "phase":
			state["scene_phase"] = "invalid_phase"
		else:
			state["interaction_count"] = 1
		var envelope: Dictionary = good_envelope.duplicate(true)
		envelope["generation"] = 2
		envelope["payload_json"] = JSON.stringify(state)
		envelope["payload_sha256"] = envelope["payload_json"].sha256_text()
		_write(_path(directory, 2), JSON.stringify(envelope))
		var loaded: Dictionary = store.load_state()
		_check(loaded["ok"] and loaded["recovered"] and loaded["generation"] == 1, "valid checksum cannot bypass state validation: " + kind)


func _test_envelope_and_io_errors() -> void:
	var directory: String = _test_root.path_join("envelope_errors")
	var store = Store.new(directory)
	store.save_state(State.fresh())
	var good: Dictionary = JSON.parse_string(_read(_path(directory, 1)))
	for kind: String in ["hash", "generation", "revision", "version_type", "size", "depth"]:
		var envelope: Dictionary = good.duplicate(true)
		envelope["generation"] = 2
		if kind == "hash":
			envelope["payload_sha256"] = "not-the-payload-hash"
		elif kind == "generation":
			envelope["generation"] = 3
		elif kind == "revision":
			envelope["state_revision"] = 1
		elif kind == "version_type":
			envelope["schema_version"] = true
		var text: String = JSON.stringify(envelope)
		if kind == "size":
			text = "x".repeat(Store.MAX_FILE_BYTES + 1)
		elif kind == "depth":
			text = "[".repeat(32) + "0" + "]".repeat(32)
		_write(_path(directory, 2), text)
		var loaded: Dictionary = store.load_state()
		_check(loaded["ok"] and loaded["recovered"] and loaded["generation"] == 1, "invalid envelope recovers safely: " + kind)
	_write(_path(directory, Store.MAX_GENERATION), "occupied generation")
	_check(store.save_state(State.fresh())["code"] == "generation_limit", "generation overflow cannot wrap and overwrite old saves")
	var blocked_path: String = _test_root.path_join("file_instead_of_directory")
	_write(blocked_path, "preserve this file")
	_check(not Store.new(blocked_path).save_state(State.fresh())["ok"] and _read(blocked_path) == "preserve this file", "directory creation failure preserves the existing file")
	var corrupt_directory: String = _test_root.path_join("only_corrupt")
	DirAccess.make_dir_recursive_absolute(corrupt_directory)
	_write(_path(corrupt_directory, 1), "bad")
	_check(Store.new(corrupt_directory).load_state()["code"] == "corrupt", "all-corrupt saves produce an explicit error, not fresh progress")


func _path(directory: String, generation: int) -> String:
	return directory.path_join("generation_%010d.json" % generation)


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("test fixture could not be written: " + path)
		return
	file.store_string(text)
	file.close()


func _remove_test_directory(path: String) -> void:
	if not path.begins_with(_test_root):
		return
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		return
	for child: String in directory.get_directories():
		_remove_test_directory(path.path_join(child))
	for filename: String in directory.get_files():
		DirAccess.remove_absolute(path.path_join(filename))
	DirAccess.remove_absolute(path)


func _check(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
	else:
		_failures.append(description)
