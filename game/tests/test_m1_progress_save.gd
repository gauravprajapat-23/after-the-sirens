extends SceneTree
## ATS-M1-04 bounded progress, receipts, and backward-compatible save contract.
const State := preload("res://src/domain/m0_state.gd")
const Store := preload("res://src/persistence/m0_save_store.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var original: Dictionary = State.fresh()
	_check(State.validate(original) and original["progress"]["objective"] == "repair_radio", "fresh objective valid")
	var old: Dictionary = original.duplicate(true)
	old.erase("progress")
	_check(State.validate(old), "seven-field checkpoint accepted")
	_check(State.normalized(old)["progress"]["timer_remaining"] == 300.0, "legacy timer defaulted")
	old.erase("companion")
	_check(State.validate(old) and State.normalized(old)["progress"]["supplies"]["water"] == 2, "six-field checkpoint still upgrades")
	var repaired: Dictionary = State.repair_radio(original)
	_check(repaired["progress"]["objective"] == "reach_shelter" and repaired["state_revision"] == 1, "repair updates objective in same transaction")
	_check(State.repair_radio(repaired) == repaired, "repair receipt idempotent")
	var spent: Dictionary = State.use_supply(repaired, "water", 1)
	_check(spent["progress"]["supplies"]["water"] == 1 and spent["state_revision"] == 2, "supply cost once")
	_check(State.use_supply(spent, "water", 3).is_empty(), "insufficient supply rejected")
	_check(State.use_supply(spent, "unknown", 1).is_empty(), "unregistered supply rejected")
	var timed: Dictionary = State.set_timer_remaining(spent, 215.5)
	_check(timed["progress"]["timer_remaining"] == 215.5 and timed["state_revision"] == 3, "timer saved as gameplay seconds")
	_check(State.set_timer_remaining(timed, 215.5) == timed, "same time value no duplicate revision")
	_check(State.set_timer_remaining(timed, INF).is_empty(), "infinite time rejected")
	var pending: Dictionary = State.start_event(timed, "attack_intro")
	_check(pending["progress"]["pending_event"] == "attack_intro" and pending["state_revision"] == 4, "event pending persisted")
	_check(State.start_event(pending, "attack_intro") == pending, "duplicate event start no-op")
	_check(State.finish_event(timed, "attack_intro").is_empty(), "cannot complete unstarted event")
	var complete: Dictionary = State.finish_event(pending, "attack_intro")
	_check(complete["progress"]["applied_events"] == ["attack_intro"] and complete["progress"]["pending_event"] == "", "completion receipt stored")
	_check(State.finish_event(complete, "attack_intro") == complete, "event completed once")
	_check(State.start_event(complete, "attack_intro") == complete, "replay cannot restart completed event")
	var bad: Dictionary = complete.duplicate(true)
	bad["progress"]["applied_events"] = ["attack_intro", "attack_intro"]
	_check(not State.validate(bad), "duplicate receipts rejected")
	bad = complete.duplicate(true)
	bad["progress"]["supplies"]["water"] = -1
	_check(not State.validate(bad), "negative inventory rejected")
	bad = complete.duplicate(true)
	bad["progress"]["unrecognized"] = 7
	_check(not State.validate(bad), "unknown campaign fields rejected")
	var path: String = "user://m1_progress_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var storage = Store.new(path)
	_check(storage.save_state(pending).get("ok", false), "pending transition checkpoint stored")
	var result: Dictionary = Store.new(path).load_state()
	_check(result.get("ok", false) and result["state"]["progress"] == pending["progress"], "pending transition restored")
	_check(storage.save_state(complete).get("ok", false), "completed transition checkpoint stored")
	result = Store.new(path).load_state()
	_check(result.get("ok", false) and result["state"]["progress"]["applied_events"] == ["attack_intro"], "completed receipt restored")
	print("M1_PROGRESS: %d passed %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("M1_PROGRESS_FAIL: " + label)
