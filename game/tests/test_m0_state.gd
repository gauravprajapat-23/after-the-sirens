extends SceneTree
## Run: godot --headless --path game --script res://tests/test_m0_state.gd

const State = preload("res://src/domain/m0_state.gd")
var _passed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	var original: Dictionary = State.fresh()
	_check(State.validate(original), "fresh state is valid")
	_check(original["player_position"] == {"x": 0.0, "y": 0.05, "z": 4.0}, "fresh placement is the agreed safe anchor")
	var repaired: Dictionary = State.repair_radio(original)
	_check(State.validate(repaired), "repair produces valid state")
	_check(repaired["radio_repaired"] and repaired["interaction_count"] == 1 and repaired["state_revision"] == 1, "repair commits one effect and one revision")
	_check(original == State.fresh(), "repair does not mutate the previous snapshot")
	_check(State.repair_radio(repaired) == repaired, "repeated repair is idempotent")
	repaired["player_position"]["x"] = 2.0
	_check(original["player_position"]["x"] == 0.0, "snapshots do not share nested position dictionaries")
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(State.fresh(), "", true, true))
	_check(State.validate(decoded), "JSON numeric representation is accepted without coercing strings or booleans")
	_check(typeof(State.normalized(decoded)["state_revision"]) == TYPE_INT, "decoded revision is normalized to integer")
	var invalid: Dictionary = State.fresh()
	invalid.erase("scene_phase")
	_check(not State.validate(invalid), "missing state fields are rejected")
	invalid = State.fresh()
	invalid["unexpected"] = "not part of M0"
	_check(not State.validate(invalid), "unknown state fields are rejected")
	for version: Variant in [0, 2, "1", true, 1.5]:
		invalid = State.fresh()
		invalid["domain_version"] = version
		_check(not State.validate(invalid), "invalid domain version: " + str(version))
	for revision: Variant in [-1, 0.5, "0", true, NAN, INF, State.MAX_REVISION]:
		invalid = State.fresh()
		invalid["state_revision"] = revision
		_check(not State.validate(invalid), "invalid unrepaired revision: " + str(revision))
	for coordinate: Variant in [NAN, INF, -INF, 7.5001, -7.5001, "0", true]:
		invalid = State.fresh()
		invalid["player_position"]["x"] = coordinate
		_check(not State.validate(invalid), "unsafe or mistyped x coordinate: " + str(coordinate))
	for height: float in [-0.001, 4.001]:
		invalid = State.fresh()
		invalid["player_position"]["y"] = height
		_check(not State.validate(invalid), "height outside fixture bounds: " + str(height))
	invalid = State.fresh()
	invalid["player_position"]["z"] = 7.5001
	_check(not State.validate(invalid), "z coordinate uses the same bounded contract")
	invalid = State.fresh()
	invalid["player_position"] = [0, 0, 4]
	_check(not State.validate(invalid), "position must be a named coordinate object")
	invalid = State.fresh()
	invalid["radio_repaired"] = "true"
	_check(not State.validate(invalid), "repair receipt must be a boolean")
	invalid = State.fresh()
	invalid["interaction_count"] = 1
	_check(not State.validate(invalid), "count cannot disagree with the repair receipt")
	invalid = State.fresh()
	invalid["interaction_count"] = 2
	_check(not State.validate(invalid), "duplicate reward count is invalid")
	invalid = State.repair_radio(State.fresh())
	invalid["state_revision"] = 0
	_check(not State.validate(invalid), "repair cannot exist before its revision")
	invalid = State.fresh()
	invalid["scene_phase"] = "invalid_phase"
	_check(not State.validate(invalid), "M0 rejects unimplemented world phases")
	_check(State.repair_radio(invalid).is_empty(), "invalid input cannot be repaired into a trusted snapshot")
	var near_limit: Dictionary = State.fresh()
	near_limit["state_revision"] = State.MAX_REVISION - 1
	var at_limit: Dictionary = State.repair_radio(near_limit)
	_check(State.validate(at_limit) and at_limit["state_revision"] == State.MAX_REVISION, "last supported revision is applied without overflow")
	_check(State.repair_radio(at_limit) == at_limit, "idempotence holds at the revision limit")
	print(JSON.stringify({"suite": "m0_state", "passed": _passed, "failed": _failures.size(), "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
	else:
		_failures.append(description)
