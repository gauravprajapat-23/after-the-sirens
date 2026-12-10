class_name M0State
extends RefCounted
## The M0 fixture state only. Scene code owns collider-safe placement on restore.

const DOMAIN_VERSION: int = 1
const PHASES: Array[String] = ["ordinary", "disrupted", "aftermath"]
const MAX_REVISION: int = 2147483647
const POSITION_LIMIT: float = 7.5
const MAX_HEIGHT: float = 4.0
const FIELDS: Array[String] = [
	"domain_version", "state_revision", "radio_repaired", "interaction_count",
	"player_position", "scene_phase",
]


static func fresh() -> Dictionary:
	return {
		"domain_version": DOMAIN_VERSION,
		"state_revision": 0,
		"radio_repaired": false,
		"interaction_count": 0,
		"player_position": {"x": 0.0, "y": 0.05, "z": 4.0},
		"scene_phase": "ordinary",
	}


static func validate(payload: Dictionary) -> bool:
	if payload.size() != FIELDS.size():
		return false
	for field: String in FIELDS:
		if not payload.has(field):
			return false
	if not integer_in_range(payload["domain_version"], DOMAIN_VERSION, DOMAIN_VERSION):
		return false
	if typeof(payload["radio_repaired"]) != TYPE_BOOL:
		return false
	if typeof(payload["scene_phase"]) != TYPE_STRING or not payload["scene_phase"] in PHASES:
		return false
	if not integer_in_range(payload["interaction_count"], 0, 1):
		return false
	var count: int = int(payload["interaction_count"])
	if count != (1 if payload["radio_repaired"] else 0):
		return false
	# Leave room for the sole repair transaction when it has not happened yet.
	var revision_limit: int = MAX_REVISION if payload["radio_repaired"] else MAX_REVISION - 1
	if not integer_in_range(payload["state_revision"], count, revision_limit):
		return false
	if typeof(payload["player_position"]) != TYPE_DICTIONARY:
		return false
	var position: Dictionary = payload["player_position"]
	if position.size() != 3 or not position.has_all(["x", "y", "z"]):
		return false
	return (
		_number_in_range(position["x"], -POSITION_LIMIT, POSITION_LIMIT)
		and _number_in_range(position["z"], -POSITION_LIMIT, POSITION_LIMIT)
		and _number_in_range(position["y"], 0.0, MAX_HEIGHT)
	)


static func normalized(payload: Dictionary) -> Dictionary:
	if not validate(payload):
		return {}
	var position: Dictionary = payload["player_position"]
	return {
		"domain_version": DOMAIN_VERSION,
		"state_revision": int(payload["state_revision"]),
		"radio_repaired": payload["radio_repaired"],
		"interaction_count": int(payload["interaction_count"]),
		"player_position": {
			"x": float(position["x"]), "y": float(position["y"]), "z": float(position["z"]),
		},
		"scene_phase": payload["scene_phase"],
	}


static func repair_radio(payload: Dictionary) -> Dictionary:
	var next_state: Dictionary = normalized(payload)
	if next_state.is_empty() or next_state["radio_repaired"]:
		return next_state
	# The repaired flag is the receipt for the single M0 radio operation.
	next_state["radio_repaired"] = true
	next_state["interaction_count"] = 1
	next_state["state_revision"] = int(next_state["state_revision"]) + 1
	return next_state

## One-way authored world transition; same phase does not duplicate a revision.
static func advance_phase(payload: Dictionary, phase: String) -> Dictionary:
	var state: Dictionary = normalized(payload)
	if state.is_empty() or not phase in PHASES:
		return {}
	var old_index: int = PHASES.find(state["scene_phase"])
	var next_index: int = PHASES.find(phase)
	if old_index == next_index:
		return state
	if next_index != old_index + 1 or int(state["state_revision"]) >= MAX_REVISION:
		return {}
	state["scene_phase"] = phase
	state["state_revision"] = int(state["state_revision"]) + 1
	return state


static func integer_in_range(value: Variant, minimum: int, maximum: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number: float = float(value)
	return is_finite(number) and number == floor(number) and number >= minimum and number <= maximum


static func _number_in_range(value: Variant, minimum: float, maximum: float) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number: float = float(value)
	return is_finite(number) and number >= minimum and number <= maximum
