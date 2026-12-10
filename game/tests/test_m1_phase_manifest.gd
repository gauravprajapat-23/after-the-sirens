extends SceneTree
const Rules := preload("res://src/world/m1_phase_manifest.gd")
var ok: int = 0
var failed: int = 0

func _initialize() -> void:
	for phase: String in Rules.PHASES:
		_check(Rules.valid(phase), "phase exists: " + phase)
		_check(Rules.definition(phase)["district_id"] == Rules.DISTRICT_ID, "stable district: " + phase)
	_check(not Rules.valid("collapsed"), "physical variant is not narrative phase")
	_check(Rules.transit_allowed("ordinary", "courtyard_east_passage"), "ordinary passage open")
	_check(not Rules.transit_allowed("disrupted", "courtyard_east_passage"), "damage closes authored passage")
	_check(not Rules.transit_allowed("aftermath", "courtyard_east_passage"), "aftermath retains route closure")
	_check(not Rules.transit_allowed("ordinary", "unknown"), "unknown route denied")
	print("M1_PHASE_RESULT: %d passed; %d failed" % [ok, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if condition:
		ok += 1
	else:
		failed += 1
		push_error("M1_PHASE_FAIL: " + label)
