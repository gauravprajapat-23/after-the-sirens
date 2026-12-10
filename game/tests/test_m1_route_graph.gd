extends SceneTree
const Graph := preload("res://src/world/m1_route_graph.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	_check(Graph.can_use("ordinary", Graph.EAST_ROUTE), "east route open before damage")
	_check(Graph.can_use("ordinary", Graph.SAFE_ROUTE), "safe route open before damage")
	_check(not Graph.can_use("disrupted", Graph.EAST_ROUTE), "east route closed on disruption")
	_check(not Graph.can_use("aftermath", Graph.EAST_ROUTE), "east route remains closed in aftermath")
	_check(Graph.can_use("disrupted", Graph.SAFE_ROUTE), "shelter fallback preserved")
	_check(Graph.routes_for_phase("undefined").is_empty(), "unknown phase closed")
	_check(Graph.path_points(Graph.ROUTES[Graph.EAST_ROUTE]).size() == 4, "authored route markers preserved")
	_check(Graph.closest_safe_anchor(Vector3(-4.6, 0.05, 0), "aftermath").distance_to(Vector3(-4.7, 0.05, 0)) < 0.2, "recovery anchor in safe corridor")
	_check(Graph.closest_safe_anchor(Vector3(INF, 0, 0), "aftermath") == Vector3(0, 0.05, 4), "invalid position safe fallback")
	_check(Graph.position_blocked(Vector3(5.25, 0.05, -3.12), "aftermath"), "debris footprint blocks player")
	_check(not Graph.position_blocked(Vector3(5.25, 0.05, -3.12), "ordinary"), "ordinary route has no rubble blocker")
	_check(not Graph.position_blocked(Vector3(0, 0.05, 4), "disrupted"), "spawn stays outside rubble")
	_check(Graph.position_blocked(Vector3(INF, 0, 0), "disrupted"), "invalid checkpoint placement rejected")
	print("M1_ROUTE_GRAPH: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(result: bool, label: String) -> void:
	if result:
		passed += 1
	else:
		failed += 1
		push_error("M1_ROUTE_FAIL: " + label)
