extends RefCounted
## Authored phase contract: world packages must switch geometry/collision as a unit.
const DISTRICT_ID := "ch01.neral.repair_courtyard"
const PHASES := ["ordinary", "disrupted", "aftermath"]
const VALID_VARIANTS := ["intact", "damaged", "collapsed"]

static func definition(phase: String) -> Dictionary:
	match phase:
		"ordinary":
			return {"district_id": DISTRICT_ID, "phase": phase, "facade": "intact", "route": "open", "debris": false}
		"disrupted":
			return {"district_id": DISTRICT_ID, "phase": phase, "facade": "damaged", "route": "blocked", "debris": true}
		"aftermath":
			return {"district_id": DISTRICT_ID, "phase": phase, "facade": "damaged", "route": "blocked", "debris": true}
		_:
			return {}

static func valid(phase: String) -> bool:
	var value: Dictionary = definition(phase)
	return not value.is_empty() and value.get("facade", "") in VALID_VARIANTS and value.get("route", "") in ["open", "blocked"]

static func transit_allowed(phase: String, route_id: String) -> bool:
	if not valid(phase):
		return false
	if route_id == "courtyard_east_passage":
		return definition(phase)["route"] == "open"
	return false
