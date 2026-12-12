extends SceneTree
const State := preload("res://src/domain/m0_state.gd")
const Store := preload("res://src/persistence/m0_save_store.gd")
const Cinematic := preload("res://src/cinematics/m1_attack_intro.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	_check(Cinematic.shot_index(0.0) == 0 and Cinematic.shot_index(2.5) == 1 and Cinematic.shot_index(5.5) == 2, "shot boundaries deterministic")
	_check(Cinematic.impact_strength(3.0, true) == 0.0 and Cinematic.impact_strength(8.0, true) == 0.0, "no impact pulse outside authored window")
	_check(Cinematic.impact_strength(5.0, true) < Cinematic.impact_strength(5.0, false), "reduced-effects intensity is lower")
	var seed: Dictionary = State.repair_radio(State.fresh())
	seed["companion"]["route"] = "courtyard_east_passage"
	var pending: Dictionary = State.start_event(seed, "attack_intro")
	_check(pending["progress"]["pending_event"] == "attack_intro", "intro has durable pending receipt")
	var watched: Dictionary = State.complete_attack_intro(pending)
	var skipped: Dictionary = State.complete_attack_intro(pending)
	_check(watched == skipped, "watch and skip produce identical logical results")
	_check(watched["progress"]["timer_remaining"] == pending["progress"]["timer_remaining"], "cinematic does not consume game time")
	_check(watched["scene_phase"] == "disrupted", "intro changes district phase")
	_check(watched["companion"]["route"] == "courtyard_west_shelter", "companion rerouted atomically")
	_check(watched["progress"]["applied_events"] == ["attack_intro"], "event receipt stored once")
	_check(watched["state_revision"] == pending["state_revision"] + 1, "completion is one revision")
	_check(State.complete_attack_intro(watched) == watched, "repeat completion idempotent")
	_check(State.complete_attack_intro(seed).is_empty(), "cannot finish before pending checkpoint")
	_check(State.validate(watched), "completed snapshot validates")
	_check(watched["progress"]["supplies"] == pending["progress"]["supplies"], "watch/skip do not spend supplies")
	_check(watched["companion"]["mode"] == "regroup", "blocked route regroups after handoff")
	var help_seed: Dictionary = State.repair_radio(State.fresh())
	help_seed["companion"]["mode"] = "help"
	var help_pending: Dictionary = State.start_event(help_seed, "attack_intro")
	var help_completed: Dictionary = State.complete_attack_intro(help_pending)
	_check(help_completed["companion"]["mode"] == "regroup" and State.validate(help_completed), "cinematic destruction cancels help mode atomically")
	var directory := "user://m1_cinematic_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store = Store.new(directory)
	_check(store.save_state(pending).get("ok", false), "pending cinematic checkpoint saved")
	var interrupted: Dictionary = Store.new(directory).load_state()
	_check(interrupted.get("ok", false) and interrupted["state"]["progress"]["pending_event"] == "attack_intro", "interrupted cinematic restores pending")
	var resumed: Dictionary = State.complete_attack_intro(interrupted["state"])
	_check(store.save_state(resumed).get("ok", false), "completion checkpoint saved")
	var restored: Dictionary = Store.new(directory).load_state()
	_check(restored.get("ok", false) and restored["state"]["scene_phase"] == "disrupted", "completed cinematic restores damaged world")
	_check(restored.get("ok", false) and restored["state"]["progress"]["pending_event"] == "", "no pending event after completion")
	print("M1_CINEMATIC: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		push_error("M1_CINEMATIC_FAIL: " + label)
