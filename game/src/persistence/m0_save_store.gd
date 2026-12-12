class_name M0SaveStore
extends RefCounted
## Synchronous, single-writer M0 storage. Never overwrites an existing final save.
## Preserved generations provide recovery; rename is not a power-loss guarantee.

const StateModel = preload("res://src/domain/m0_state.gd")
const FORMAT_ID: String = "after-the-sirens.m0"
const SCHEMA_VERSION: int = 1
const CONTENT_VERSION: String = "m0-smoke.1"
const RETAIN_GENERATIONS: int = 3
const MAX_GENERATION: int = 2147483647
const MAX_FILE_BYTES: int = 16384
const MAX_PAYLOAD_BYTES: int = 4096
const ENVELOPE_FIELDS: Array[String] = [
	"format_id", "schema_version", "content_version", "generation", "state_revision",
	"saved_at_utc", "payload_json", "payload_sha256",
]

var _base_dir: String
var _busy: bool = false


func _init(base_dir: String = "user://m0_saves") -> void:
	_base_dir = base_dir.trim_suffix("/")


func save_state(payload: Dictionary) -> Dictionary:
	if _busy:
		return _save_error("busy", "A save is already in progress. Please try again.")
	_busy = true
	var result: Dictionary = _save_state(payload)
	_busy = false
	return result


## Chapter-start lives outside the rotating generation directory. This write-once
## snapshot is never pruned or replaced, including when the existing copy is corrupt.
func save_chapter_start(payload: Dictionary) -> Dictionary:
	if _busy:
		return _save_error("busy", "Save operation in progress.")
	var protected_store := M0SaveStore.new(_base_dir.path_join("chapter_start"))
	var existing: Dictionary = protected_store.load_state()
	if existing.get("ok", false):
		return _save_error("already_exists", "Chapter-start checkpoint already exists and is protected.")
	if existing.get("code", "") != "not_found":
		return _save_error("protected_unavailable", "Chapter-start recovery files are unreadable or incompatible; they were preserved.")
	return protected_store.save_state(payload)

func load_chapter_start() -> Dictionary:
	if _busy:
		return _load_error("busy", "Save operation in progress.")
	return M0SaveStore.new(_base_dir.path_join("chapter_start")).load_state()

func load_state() -> Dictionary:
	if _busy:
		return _load_error("busy", "A save is still in progress. Please try again.")
	var scan: Dictionary = _scan_directory()
	if not scan["ok"]:
		return _load_error(scan["code"], scan["message"])
	var records: Array = scan["valid"]
	if records.is_empty():
		if int(scan["maximum"]) == 0:
			return _load_error("not_found", "No M0 checkpoint has been saved yet.")
		return _load_error("corrupt", "No valid M0 checkpoint was found. Existing files were preserved.")
	var latest: Dictionary = records[0]
	var recovered: bool = int(latest["generation"]) < int(scan["maximum"])
	return {
		"ok": true, "code": "recovered" if recovered else "loaded",
		"message": "Recovered an older valid checkpoint; the latest save was unreadable." if recovered else "M0 checkpoint loaded.",
		"state": latest["state"].duplicate(true), "recovered": recovered,
		"generation": int(latest["generation"]),
	}


func _save_state(payload: Dictionary) -> Dictionary:
	if not StateModel.validate(payload):
		return _save_error("invalid_state", "The checkpoint contains invalid M0 state. Nothing was saved.")
	if _base_dir.is_empty() or _base_dir == "user:/" or _base_dir == "res:/":
		return _save_error("invalid_directory", "The checkpoint directory is invalid.")
	var scan: Dictionary = _scan_directory()
	if not scan["ok"] and scan["code"] != "not_found":
		return _save_error(scan["code"], scan["message"])
	if int(scan.get("maximum", 0)) >= MAX_GENERATION:
		return _save_error("generation_limit", "The checkpoint generation limit was reached. Existing files were preserved.")
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(_base_dir)
	if directory_error != OK:
		return _save_error("write_failed", "Cannot create the checkpoint directory. Existing saves were preserved.")
	var generation: int = int(scan.get("maximum", 0)) + 1
	var state: Dictionary = StateModel.normalized(payload)
	var payload_json: String = JSON.stringify(state, "", true, true)
	var envelope: Dictionary = {
		"format_id": FORMAT_ID, "schema_version": SCHEMA_VERSION,
		"content_version": CONTENT_VERSION, "generation": generation,
		"state_revision": state["state_revision"],
		"saved_at_utc": Time.get_datetime_string_from_system(true) + "Z",
		"payload_json": payload_json, "payload_sha256": payload_json.sha256_text(),
	}
	var final_path: String = _generation_path(generation)
	var temporary_path: String = final_path + ".tmp." + str(Time.get_ticks_usec())
	if FileAccess.file_exists(final_path) or FileAccess.file_exists(temporary_path):
		return _save_error("write_conflict", "A checkpoint already occupies this generation. Please try again.")
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return _save_error("write_failed", "Cannot open a new checkpoint file. Existing saves were preserved.")
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temporary_path)
		return _save_error("write_failed", "Checkpoint write failed. Previous saves remain available.")
	var verified: Dictionary = _read_record(temporary_path, generation)
	if not verified["ok"]:
		DirAccess.remove_absolute(temporary_path)
		return _save_error("verification_failed", "The new checkpoint could not be verified. Previous saves remain available.")
	# One store/writer owns this directory. Still check before a potentially overwriting rename.
	if FileAccess.file_exists(final_path):
		DirAccess.remove_absolute(temporary_path)
		return _save_error("write_conflict", "Another checkpoint used this generation. Existing saves were preserved.")
	if DirAccess.rename_absolute(temporary_path, final_path) != OK:
		DirAccess.remove_absolute(temporary_path)
		return _save_error("write_failed", "The checkpoint could not be published. Previous saves remain available.")
	if not _read_record(final_path, generation)["ok"]:
		return _save_error("verification_failed", "The published checkpoint was unreadable. Previous saves remain available.")
	_prune_valid_generations()
	return {"ok": true, "code": "saved", "message": "M0 checkpoint saved.", "generation": generation}


func _scan_directory() -> Dictionary:
	if not DirAccess.dir_exists_absolute(_base_dir):
		return {"ok": false, "code": "not_found", "message": "No M0 checkpoint has been saved yet.", "maximum": 0}
	var directory: DirAccess = DirAccess.open(_base_dir)
	if directory == null:
		return {"ok": false, "code": "read_failed", "message": "The checkpoint directory cannot be read. Existing files were preserved."}
	var entries: Array[Dictionary] = []
	for filename: String in directory.get_files():
		var generation: int = _filename_generation(filename)
		if generation > 0:
			entries.append({"generation": generation, "path": _base_dir.path_join(filename)})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["generation"]) > int(b["generation"]))
	var valid: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var record: Dictionary = _read_record(entry["path"], int(entry["generation"]))
		if record["ok"]:
			record["path"] = entry["path"]
			valid.append(record)
		elif record["code"] == "newer_version" or record["code"] == "incompatible_content":
			# Do not load an older save and then accidentally erase a newer game's progress.
			return record
	return {"ok": true, "valid": valid, "maximum": 0 if entries.is_empty() else int(entries[0]["generation"])}


func _read_record(path: String, expected_generation: int) -> Dictionary:
	var invalid: Dictionary = {"ok": false, "code": "corrupt", "message": "Invalid checkpoint data."}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return invalid
	if file.get_length() <= 0 or file.get_length() > MAX_FILE_BYTES:
		file.close()
		return invalid
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = _parse_bounded_json(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return invalid
	var envelope: Dictionary = parsed
	if envelope.get("format_id") != FORMAT_ID:
		return invalid
	if StateModel.integer_in_range(envelope.get("schema_version"), SCHEMA_VERSION + 1, MAX_GENERATION):
		return _newer_version_error()
	if envelope.size() != ENVELOPE_FIELDS.size() or not envelope.has_all(ENVELOPE_FIELDS):
		return invalid
	if not StateModel.integer_in_range(envelope["schema_version"], SCHEMA_VERSION, SCHEMA_VERSION):
		return invalid
	if typeof(envelope["content_version"]) != TYPE_STRING:
		return invalid
	if envelope["content_version"] != CONTENT_VERSION:
		return {"ok": false, "code": "incompatible_content", "message": "This checkpoint belongs to a different content version. Use the matching game build; no files were changed."}
	if not StateModel.integer_in_range(envelope["generation"], expected_generation, expected_generation):
		return invalid
	if typeof(envelope["saved_at_utc"]) != TYPE_STRING or envelope["saved_at_utc"].length() > 40:
		return invalid
	if typeof(envelope["payload_json"]) != TYPE_STRING or typeof(envelope["payload_sha256"]) != TYPE_STRING:
		return invalid
	var payload_json: String = envelope["payload_json"]
	if payload_json.to_utf8_buffer().size() > MAX_PAYLOAD_BYTES or payload_json.sha256_text() != envelope["payload_sha256"]:
		return invalid
	var payload_value: Variant = _parse_bounded_json(payload_json)
	if typeof(payload_value) != TYPE_DICTIONARY:
		return invalid
	var payload: Dictionary = payload_value
	if StateModel.integer_in_range(payload.get("domain_version"), StateModel.DOMAIN_VERSION + 1, MAX_GENERATION):
		return _newer_version_error()
	if not StateModel.validate(payload):
		return invalid
	if not StateModel.integer_in_range(envelope["state_revision"], int(payload["state_revision"]), int(payload["state_revision"])):
		return invalid
	return {"ok": true, "state": StateModel.normalized(payload), "generation": expected_generation}


func _prune_valid_generations() -> void:
	var scan: Dictionary = _scan_directory()
	if not scan["ok"]:
		return
	var records: Array = scan["valid"]
	for index: int in range(RETAIN_GENERATIONS, records.size()):
		# Only recognized, verified older generations are rotated. Unknown/corrupt files stay.
		DirAccess.remove_absolute(records[index]["path"])


func _generation_path(generation: int) -> String:
	return _base_dir.path_join("generation_%010d.json" % generation)


func _filename_generation(filename: String) -> int:
	if not filename.begins_with("generation_") or not filename.ends_with(".json"):
		return 0
	var digits: String = filename.trim_prefix("generation_").trim_suffix(".json")
	if digits.length() != 10 or not digits.is_valid_int():
		return 0
	var generation: int = digits.to_int()
	if generation < 1 or generation > MAX_GENERATION or filename != "generation_%010d.json" % generation:
		return 0
	return generation


func _parse_bounded_json(text: String) -> Variant:
	# Reject excessive nesting before calling the parser. Brackets inside strings do not count.
	var depth: int = 0
	var quoted: bool = false
	var escaped: bool = false
	for index: int in range(text.length()):
		var character: int = text.unicode_at(index)
		if quoted:
			if escaped:
				escaped = false
			elif character == 92:
				escaped = true
			elif character == 34:
				quoted = false
		elif character == 34:
			quoted = true
		elif character == 123 or character == 91:
			depth += 1
			if depth > 8:
				return null
		elif character == 125 or character == 93:
			depth -= 1
			if depth < 0:
				return null
	if depth != 0 or quoted:
		return null
	var parser: JSON = JSON.new()
	if parser.parse(text) != OK:
		return null
	return parser.data


func _newer_version_error() -> Dictionary:
	return {"ok": false, "code": "newer_version", "message": "This checkpoint was created by a newer game version. Open it with that version; saving is blocked and existing files were preserved."}


func _save_error(code: String, message: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "generation": 0}


func _load_error(code: String, message: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "state": {}, "recovered": false, "generation": 0}
