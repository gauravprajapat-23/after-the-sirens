extends RefCounted
## Companion intent and route fallback, no quest or relationship authority.
const RouteGraph := preload("res://src/world/m1_route_graph.gd")
const FOLLOW := "follow"
const WAIT := "wait"
const REGROUP := "regroup"
const HELP := "help"
const HELP_ANCHOR := Vector3(-1.85, 0.05, -1.0)

## Help is a navigation/order state, not permission to grant radio rewards.
static func help_available(phase: String, radio_repaired: bool) -> bool:
	return phase == "ordinary" and not radio_repaired

static func help_target(phase: String) -> Vector3:
	return HELP_ANCHOR if phase == "ordinary" else RouteGraph.closest_safe_anchor(HELP_ANCHOR, phase)

static func next_order(mode: String) -> String:
	match mode:
		FOLLOW: return WAIT
		WAIT: return HELP
		_: return FOLLOW

static func route_for_phase(phase: String, requested: String) -> String:
	if RouteGraph.can_use(phase, requested):
		return requested
	if RouteGraph.can_use(phase, RouteGraph.SAFE_ROUTE):
		return RouteGraph.SAFE_ROUTE
	return ""

static func next_mode(mode: String, phase: String, requested_route: String) -> String:
	if not mode in [FOLLOW, WAIT, REGROUP, HELP] or route_for_phase(phase, requested_route).is_empty():
		return WAIT
	if mode == HELP and phase != "ordinary":
		return REGROUP
	if requested_route != route_for_phase(phase, requested_route):
		return REGROUP
	return mode

## Select an authored safe waypoint, without immediately restoring leader pursuit.
static func regroup_target(at: Vector3, phase: String) -> Vector3:
	return RouteGraph.closest_safe_anchor(at, phase)

static func target_for_player(player_at: Vector3, phase: String) -> Vector3:
	if not player_at.is_finite():
		return RouteGraph.closest_safe_anchor(Vector3(INF, 0, 0), phase)
	if RouteGraph.position_blocked(player_at, phase, 0.35):
		return RouteGraph.closest_safe_anchor(player_at, phase)
	return player_at
