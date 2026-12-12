class_name M0State
extends RefCounted
## The M0 fixture state only. Scene code owns collider-safe placement on restore.

const DOMAIN_VERSION: int = 1
const PHASES: Array[String] = ["ordinary", "disrupted", "aftermath"]
const MAX_REVISION: int = 2147483647
const POSITION_LIMIT: float = 7.5
const MAX_HEIGHT: float = 4.0
const COMPANION_ID: String = "civilian_trial_01"
const COMPANION_MODES: Array[String] = ["follow", "wait", "regroup", "help"]
const COMPANION_ROUTES: Array[String] = ["courtyard_west_shelter", "courtyard_east_passage"]
const FIELDS: Array[String] = [
	"domain_version", "state_revision", "radio_repaired", "interaction_count",
	"player_position", "scene_phase", "companion", "progress",
]


static func fresh() -> Dictionary:
	return {
		"domain_version": DOMAIN_VERSION,
		"state_revision": 0,
		"radio_repaired": false,
		"interaction_count": 0,
		"player_position": {"x": 0.0, "y": 0.05, "z": 4.0},
		"scene_phase": "ordinary",
		"companion": default_companion(),
		"progress": default_progress(false),
	}


static func default_companion() -> Dictionary:
	return {"id": COMPANION_ID, "mode": "follow", "route": "courtyard_west_shelter", "position": {"x": -1.1, "y": 0.05, "z": 3.7}}

static func valid_companion(item: Variant, phase: String) -> bool:
	if typeof(item) != TYPE_DICTIONARY:
		return false
	var companion: Dictionary = item
	if companion.size() != 4 or not companion.has_all(["id", "mode", "route", "position"]):
		return false
	if typeof(companion["id"]) != TYPE_STRING or companion["id"] != COMPANION_ID:
		return false
	if typeof(companion["mode"]) != TYPE_STRING or not companion["mode"] in COMPANION_MODES:
		return false
	if typeof(companion["route"]) != TYPE_STRING or not companion["route"] in COMPANION_ROUTES:
		return false
	if phase != "ordinary" and companion["route"] == "courtyard_east_passage":
		return false
	if typeof(companion["position"]) != TYPE_DICTIONARY:
		return false
	var at: Dictionary = companion["position"]
	return at.size() == 3 and at.has_all(["x", "y", "z"]) and _number_in_range(at["x"], -POSITION_LIMIT, POSITION_LIMIT) and _number_in_range(at["y"], 0.0, MAX_HEIGHT) and _number_in_range(at["z"], -POSITION_LIMIT, POSITION_LIMIT)

## M1 fixture campaign layer. Explicit IDs only; no resource paths or live nodes.
static func default_progress(repaired: bool) -> Dictionary:
	return {
		"objective": "reach_shelter" if repaired else "repair_radio",
		"supplies": {"water": 2, "bandages": 1},
		"timer_remaining": 300.0,
		"pending_event": "",
		"applied_events": [],
	}

static func valid_progress(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = value
	if data.size() != 5 or not data.has_all(["objective", "supplies", "timer_remaining", "pending_event", "applied_events"]):
		return false
	if typeof(data["objective"]) != TYPE_STRING or not data["objective"] in ["repair_radio", "reach_shelter"]:
		return false
	if typeof(data["supplies"]) != TYPE_DICTIONARY:
		return false
	var supplies: Dictionary = data["supplies"]
	if supplies.size() != 2 or not supplies.has_all(["water", "bandages"]):
		return false
	for item: String in ["water", "bandages"]:
		if not integer_in_range(supplies[item], 0, 99):
			return false
	if not _number_in_range(data["timer_remaining"], 0.0, 3600.0):
		return false
	if typeof(data["pending_event"]) != TYPE_STRING or not data["pending_event"] in ["", "attack_intro"]:
		return false
	if typeof(data["applied_events"]) != TYPE_ARRAY:
		return false
	var events: Array = data["applied_events"]
	if events.size() > 8:
		return false
	var seen: Dictionary = {}
	for event: Variant in events:
		if typeof(event) != TYPE_STRING or not event in ["attack_intro"] or seen.has(event):
			return false
		seen[event] = true
	if data["pending_event"] != "" and seen.has(data["pending_event"]):
		return false
	return true

static func normalized_progress(value: Dictionary) -> Dictionary:
	var supplies: Dictionary = value["supplies"]
	return {"objective": value["objective"], "supplies": {"water": int(supplies["water"]), "bandages": int(supplies["bandages"])}, "timer_remaining": float(value["timer_remaining"]), "pending_event": value["pending_event"], "applied_events": value["applied_events"].duplicate()}

static func _commit_progress(payload: Dictionary, next_progress: Dictionary) -> Dictionary:
	var state: Dictionary = normalized(payload)
	if state.is_empty() or not valid_progress(next_progress):
		return {}
	var value: Dictionary = normalized_progress(next_progress)
	if state["progress"] == value:
		return state
	if int(state["state_revision"]) >= MAX_REVISION:
		return {}
	state["progress"] = value
	state["state_revision"] = int(state["state_revision"]) + 1
	return state

static func use_supply(payload: Dictionary, item: String, amount: int) -> Dictionary:
	if not item in ["water", "bandages"] or amount <= 0 or amount > 99:
		return {}
	var state: Dictionary = normalized(payload)
	if state.is_empty() or int(state["progress"]["supplies"][item]) < amount:
		return {}
	var progress: Dictionary = state["progress"].duplicate(true)
	progress["supplies"][item] = int(progress["supplies"][item]) - amount
	return _commit_progress(state, progress)

static func set_timer_remaining(payload: Dictionary, seconds: float) -> Dictionary:
	var state: Dictionary = normalized(payload)
	if state.is_empty() or not _number_in_range(seconds, 0.0, 3600.0):
		return {}
	var progress: Dictionary = state["progress"].duplicate(true)
	progress["timer_remaining"] = seconds
	return _commit_progress(state, progress)

static func start_event(payload: Dictionary, event_id: String) -> Dictionary:
	if event_id != "attack_intro":
		return {}
	var state: Dictionary = normalized(payload)
	if state.is_empty():
		return {}
	var progress: Dictionary = state["progress"].duplicate(true)
	if progress["applied_events"].has(event_id):
		return state
	if progress["pending_event"] != "" and progress["pending_event"] != event_id:
		return {}
	progress["pending_event"] = event_id
	return _commit_progress(state, progress)

static func finish_event(payload: Dictionary, event_id: String) -> Dictionary:
	if event_id != "attack_intro":
		return {}
	var state: Dictionary = normalized(payload)
	if state.is_empty():
		return {}
	var progress: Dictionary = state["progress"].duplicate(true)
	if progress["applied_events"].has(event_id):
		return state
	if progress["pending_event"] != event_id:
		return {}
	progress["pending_event"] = ""
	progress["applied_events"].append(event_id)
	return _commit_progress(state, progress)

## Watch and skip share a single atomic completion; phase and group route move
## with the event receipt, never in separately saved intermediate states.
static func complete_attack_intro(payload: Dictionary) -> Dictionary:
	var state: Dictionary = normalized(payload)
	if state.is_empty():
		return {}
	if state["progress"]["applied_events"].has("attack_intro"):
		return state
	if state["progress"]["pending_event"] != "attack_intro" or state["scene_phase"] != "ordinary":
		return {}
	if int(state["state_revision"]) >= MAX_REVISION:
		return {}
	state["progress"]["pending_event"] = ""
	state["progress"]["applied_events"].append("attack_intro")
	state["scene_phase"] = "disrupted"
	if state["companion"]["mode"] == "help":
		state["companion"]["mode"] = "regroup"
	if state["companion"]["route"] == "courtyard_east_passage":
		state["companion"]["route"] = "courtyard_west_shelter"
		if state["companion"]["mode"] != "wait":
			state["companion"]["mode"] = "regroup"
	state["state_revision"] = int(state["state_revision"]) + 1
	return state

static func validate(payload: Dictionary) -> bool:
	# Prior M0/M1 snapshots had six or seven fields; only known additive fields migrate.
	if payload.size() < FIELDS.size() - 2 or payload.size() > FIELDS.size():
		return false
	for field: String in FIELDS:
		if field in ["companion", "progress"] and not payload.has(field):
			continue
		if not payload.has(field):
			return false
	for field: Variant in payload.keys():
		if not FIELDS.has(str(field)):
			return false
	if not integer_in_range(payload["domain_version"], DOMAIN_VERSION, DOMAIN_VERSION):
		return false
	if typeof(payload["radio_repaired"]) != TYPE_BOOL:
		return false
	if typeof(payload["scene_phase"]) != TYPE_STRING or not payload["scene_phase"] in PHASES:
		return false
	if payload.has("companion") and not valid_companion(payload["companion"], str(payload["scene_phase"])):
		return false
	if payload.has("progress") and not valid_progress(payload["progress"]):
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
		"companion": normalized_companion(payload.get("companion", default_companion())),
		"progress": normalized_progress(payload.get("progress", default_progress(bool(payload["radio_repaired"])))),
	}


static func normalized_companion(item: Variant) -> Dictionary:
	var value: Dictionary = item
	var at: Dictionary = value["position"]
	return {"id": value["id"], "mode": value["mode"], "route": value["route"], "position": {"x": float(at["x"]), "y": float(at["y"]), "z": float(at["z"])}}

static func set_companion(payload: Dictionary, candidate: Dictionary) -> Dictionary:
	var state: Dictionary = normalized(payload)
	if state.is_empty() or not valid_companion(candidate, str(state["scene_phase"])):
		return {}
	var updated: Dictionary = normalized_companion(candidate)
	if updated == state["companion"]:
		return state
	if int(state["state_revision"]) >= MAX_REVISION:
		return {}
	state["companion"] = updated
	state["state_revision"] = int(state["state_revision"]) + 1
	return state

static func repair_radio(payload: Dictionary) -> Dictionary:
	var next_state: Dictionary = normalized(payload)
	if next_state.is_empty() or next_state["radio_repaired"]:
		return next_state
	# The repaired flag is the receipt for the single M0 radio operation.
	next_state["radio_repaired"] = true
	next_state["interaction_count"] = 1
	next_state["progress"]["objective"] = "reach_shelter"
	if next_state["companion"]["mode"] == "help":
		next_state["companion"]["mode"] = "follow"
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
	if phase != "ordinary" and state["companion"]["mode"] == "help":
		state["companion"]["mode"] = "regroup"
	if phase != "ordinary" and state["companion"]["route"] == "courtyard_east_passage":
		state["companion"]["route"] = "courtyard_west_shelter"
		if state["companion"]["mode"] != "wait":
			state["companion"]["mode"] = "regroup"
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
