extends RefCounted
## Only selects a save directory. Gameplay snapshots belong to M0SaveStore.

const SESSION_ROOT := "user://m0_sessions/"
const SELECTOR_PREFIX := "selection_"

static func current_directory() -> String:
	return current_selection()["directory"]

static func current_selection() -> Dictionary:
	var records := _selectors()
	if records.is_empty():
		return {"ok": true, "directory": SESSION_ROOT + "primary", "recovered": false, "message": ""}
	for index: int in records.size():
		var name_value := _read_selector(SESSION_ROOT + records[index])
		if not name_value.is_empty() and DirAccess.dir_exists_absolute(SESSION_ROOT + name_value):
			return {"ok": true, "directory": SESSION_ROOT + name_value, "recovered": index > 0, "message": "Recovered an earlier valid session selection." if index > 0 else ""}
	return {"ok": false, "directory": SESSION_ROOT + "primary", "recovered": false, "message": "Session selection could not be recovered. Earlier save files are preserved; start a separate new session."}

static func new_directory(prefix: String = "session") -> String:
	return SESSION_ROOT + "%s_%d_%d" % [prefix, int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]

static func select_directory(directory: String) -> Error:
	if not directory.begins_with(SESSION_ROOT):
		return ERR_INVALID_PARAMETER
	var session_name := directory.trim_prefix(SESSION_ROOT)
	if not _valid_name(session_name):
		return ERR_INVALID_PARAMETER
	var directory_error := DirAccess.make_dir_recursive_absolute(SESSION_ROOT)
	if directory_error != OK:
		return directory_error
	var records := _selectors()
	var generation := 1
	if not records.is_empty():
		generation = int(records[0].trim_prefix(SELECTOR_PREFIX).trim_suffix(".cfg")) + 1
	var final_path := SESSION_ROOT + SELECTOR_PREFIX + "%016d.cfg" % generation
	var temporary_path := final_path + ".tmp." + str(Time.get_ticks_usec())
	var config := ConfigFile.new()
	config.set_value("session", "version", 1)
	config.set_value("session", "name", session_name)
	config.set_value("session", "name_sha256", session_name.sha256_text())
	var write_error := config.save(temporary_path)
	if write_error != OK:
		return write_error
	if _read_selector(temporary_path) != session_name:
		DirAccess.remove_absolute(temporary_path)
		return ERR_FILE_CORRUPT
	if FileAccess.file_exists(final_path):
		DirAccess.remove_absolute(temporary_path)
		return ERR_ALREADY_EXISTS
	return DirAccess.rename_absolute(temporary_path, final_path)

static func _selectors() -> Array[String]:
	var records: Array[String] = []
	if not DirAccess.dir_exists_absolute(SESSION_ROOT):
		return records
	for file_name: String in DirAccess.get_files_at(SESSION_ROOT):
		if file_name.begins_with(SELECTOR_PREFIX) and file_name.ends_with(".cfg"):
			var digits := file_name.trim_prefix(SELECTOR_PREFIX).trim_suffix(".cfg")
			if digits.length() == 16 and digits.is_valid_int() and int(digits) > 0:
				records.append(file_name)
	records.sort()
	records.reverse()
	return records

static func _read_selector(path: String) -> String:
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_value("session", "version", 0) != 1:
		return ""
	var name_value: Variant = config.get_value("session", "name", "")
	if not name_value is String or not _valid_name(name_value):
		return ""
	if config.get_value("session", "name_sha256", "") != String(name_value).sha256_text():
		return ""
	return name_value

static func _valid_name(value: String) -> bool:
	if value.is_empty() or value.length() > 100:
		return false
	for character: String in value:
		if not (character.is_valid_int() or character in "abcdefghijklmnopqrstuvwxyz_"):
			return false
	return true

