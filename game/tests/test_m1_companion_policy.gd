extends SceneTree
const Policy := preload("res://src/companions/m1_companion_policy.gd")
const Graph := preload("res://src/world/m1_route_graph.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	_check(Policy.route_for_phase("ordinary", Graph.EAST_ROUTE) == Graph.EAST_ROUTE, "east accepted before destruction")
	_check(Policy.route_for_phase("disrupted", Graph.EAST_ROUTE) == Graph.SAFE_ROUTE, "destroyed east converts to west fallback")
	_check(Policy.next_mode(Policy.FOLLOW, "disrupted", Graph.EAST_ROUTE) == Policy.REGROUP, "blocked follow requires regroup")
	_check(Policy.next_mode(Policy.WAIT, "ordinary", Graph.SAFE_ROUTE) == Policy.WAIT, "wait remains paused")
	_check(Policy.next_mode(Policy.FOLLOW, "ordinary", Graph.SAFE_ROUTE) == Policy.FOLLOW, "valid follow preserved")
	_check(Policy.route_for_phase("unknown", Graph.SAFE_ROUTE).is_empty(), "unknown district does not invent path")
	_check(Policy.target_for_player(Vector3(5.25, 0.05, -3.12), "aftermath") != Vector3(5.25, 0.05, -3.12), "companion does not follow leader into rubble")
	_check(Policy.target_for_player(Vector3(0, 0.05, 4), "ordinary") == Vector3(0, 0.05, 4), "valid leader target preserved")
	_check(Policy.next_order(Policy.FOLLOW) == Policy.WAIT and Policy.next_order(Policy.WAIT) == Policy.HELP, "follow wait help rotation")
	_check(Policy.next_order(Policy.HELP) == Policy.FOLLOW, "help cycles back to follow")
	_check(Policy.regroup_target(Vector3(5.2, 0.05, -3.1), "disrupted") == Graph.closest_safe_anchor(Vector3(5.2, 0.05, -3.1), "disrupted"), "regroup uses stable authored safe anchor")
	_check(Policy.help_available("ordinary", false), "radio assistance can be requested before repair")
	_check(not Policy.help_available("disrupted", false) and not Policy.help_available("ordinary", true), "assistance cannot bypass chapter prerequisites")
	_check(Policy.next_mode(Policy.HELP, "disrupted", Graph.SAFE_ROUTE) == Policy.REGROUP, "damage revokes help intent")
	_check(not Graph.position_blocked(Policy.help_target("ordinary"), "ordinary"), "help waypoint is outside debris")
	print("M1_COMPANION_POLICY: %d passed %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("M1_COMPANION_POLICY_FAIL: " + label)
