extends SceneTree
## ATS-M1-04 additive, strict checkpoint companion schema.
const State := preload("res://src/domain/m0_state.gd")
const Store := preload("res://src/persistence/m0_save_store.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var legacy: Dictionary = State.fresh()
	legacy.erase("companion")
	_check(State.validate(legacy), "six-field M0 snapshot validates")
	var forged: Dictionary = legacy.duplicate(true)
	forged["unrecognized"] = "extra"
	_check(not State.validate(forged), "legacy migration still rejects unknown fields")
	var upgraded: Dictionary = State.normalized(legacy)
	_check(State.validate(upgraded) and upgraded["companion"] == State.default_companion(), "old snapshot receives safe companion default")
	var fresh: Dictionary = State.fresh()
	var waiting: Dictionary = fresh["companion"].duplicate(true)
	waiting["mode"] = "wait"
	waiting["position"] = {"x": -3.25, "y": 0.05, "z": 2.5}
	var applied: Dictionary = State.set_companion(fresh, waiting)
	_check(State.validate(applied) and applied["state_revision"] == 1, "wait and position transaction increments revision")
	_check(State.set_companion(applied, waiting) == applied, "same command does not duplicate revision")
	var following: Dictionary = waiting.duplicate(true)
	following["mode"] = "follow"
	var reordered: Dictionary = State.set_companion(applied, following)
	_check(reordered["state_revision"] == 2 and reordered["companion"]["mode"] == "follow", "follow/wait change commits a new revision")
	_check(State.set_companion(reordered, following) == reordered, "replaying identical order has no new revision")
	var invalid: Dictionary = waiting.duplicate(true)
	invalid["position"]["x"] = INF
	_check(State.set_companion(applied, invalid).is_empty(), "non-finite actor position rejected")
	invalid = waiting.duplicate(true)
	invalid["route"] = "unknown"
	_check(State.set_companion(applied, invalid).is_empty(), "unknown route rejected")
	var east: Dictionary = State.fresh()
	east["companion"]["route"] = "courtyard_east_passage"
	var disrupted: Dictionary = State.advance_phase(east, "disrupted")
	_check(disrupted["companion"]["route"] == "courtyard_west_shelter", "damage forces safe route in same revision")
	_check(State.validate(disrupted), "world and group transaction consistent")
	var dir: String = "user://m1_group_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store = Store.new(dir)
	_check(store.save_state(applied).get("ok", false), "group checkpoint saves")
	var load: Dictionary = Store.new(dir).load_state()
	_check(load.get("ok", false) and load["state"]["companion"] == waiting, "group wait and position reload")
	var legacy_dir: String = "user://m1_group_tests/legacy_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var legacy_store = Store.new(legacy_dir)
	_check(legacy_store.save_state(legacy).get("ok", false), "six-field legacy input upgraded when writing")
	_check(legacy_store.load_state()["state"]["companion"] == State.default_companion(), "legacy companion default round trip")
	var helper: Dictionary = fresh["companion"].duplicate(true)
	helper["mode"] = "help"
	var helping: Dictionary = State.set_companion(fresh, helper)
	_check(helping["companion"]["mode"] == "help", "help mode participates in validated checkpoint")
	var help_damaged: Dictionary = State.advance_phase(helping, "disrupted")
	_check(help_damaged["companion"]["mode"] == "regroup", "destruction cancels helper intent atomically")
	var help_fixed: Dictionary = State.repair_radio(helping)
	_check(help_fixed["companion"]["mode"] == "follow", "successful repair stops help without duplicate reward")
	_check(help_fixed["interaction_count"] == 1 and help_fixed["progress"]["objective"] == "reach_shelter", "help never grants an extra repair receipt")
	print("M1_GROUP_SAVE: %d passed %d failed" % [passed,failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		push_error("M1_GROUP_SAVE_FAIL: " + label)
