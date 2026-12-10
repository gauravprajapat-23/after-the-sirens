extends RefCounted
## Companion intent and route fallback, no quest or relationship authority.
const RouteGraph := preload("res://src/world/m1_route_graph.gd")
const FOLLOW := "follow"
const WAIT := "wait"
const REGROUP := "regroup"

static func route_for_phase(phase: String, requested: String) -> String:
	if RouteGraph.can_use(phase, requested):
		return requested
	if RouteGraph.can_use(phase, RouteGraph.SAFE_ROUTE):
		return RouteGraph.SAFE_ROUTE
	return ""

static func next_mode(mode: String, phase: String, requested_route: String) -> String:
	if not mode in [FOLLOW, WAIT, REGROUP] or route_for_phase(phase, requested_route).is_empty():
		return WAIT
	if requested_route != route_for_phase(phase, requested_route):
		return REGROUP
	return mode

static func target_for_player(player_at: Vector3, phase: String) -> Vector3:
	if not player_at.is_finite():
		return RouteGraph.closest_safe_anchor(Vector3(INF, 0, 0), phase)
	if RouteGraph.position_blocked(player_at, phase, 0.35):
		return RouteGraph.closest_safe_anchor(player_at, phase)
	return player_at
