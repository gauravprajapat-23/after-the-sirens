extends SceneTree
const State := preload("res://src/domain/m0_state.gd")
const Store := preload("res://src/persistence/m0_save_store.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var fresh: Dictionary = State.fresh()
	var damaged: Dictionary = State.advance_phase(fresh, "disrupted")
	_check(State.validate(damaged), "disrupted validates")
	_check(damaged["state_revision"] == 1, "revision once")
	_check(State.advance_phase(damaged, "disrupted") == damaged, "repeat idempotent")
	_check(State.advance_phase(fresh, "aftermath").is_empty(), "no skip")
	_check(State.advance_phase(damaged, "ordinary").is_empty(), "no reversal")
	var aftermath: Dictionary = State.advance_phase(damaged, "aftermath")
	_check(State.normalized(aftermath)["scene_phase"] == "aftermath", "normalization preserves world")
	var store = Store.new("user://m1_phase_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	_check(store.save_state(aftermath).get("ok", false), "checkpoint saves")
	var result: Dictionary = store.load_state()
	_check(result.get("ok", false) and result["state"]["scene_phase"] == "aftermath", "checkpoint restores phase")
	_check(result.get("ok", false) and result["state"]["state_revision"] == 2, "checkpoint restores revision")
	print("M1_PHASE_PERSISTENCE: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("M1_PHASE_PERSISTENCE_FAIL: " + label)
