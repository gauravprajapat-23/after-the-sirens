extends SceneTree
## ATS-M1-06 scene exercise without completed story/quest side effects.
const Companion := preload("res://src/companions/m1_companion.gd")
const State := preload("res://src/domain/m0_state.gd")
const Graph := preload("res://src/world/m1_route_graph.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var world := Node3D.new()
	world.name = "CompanionAcceptanceFixture"
	root.add_child(world)
	var leader := CharacterBody3D.new()
	leader.name = "Leader"
	leader.position = Vector3(0.0, 0.05, 4.0)
	world.add_child(leader)
	var proxy = Companion.new()
	proxy.configure(leader, world)
	proxy.position = Vector3(-1.1, 0.05, 3.7)
	world.add_child(proxy)
	await process_frame
	_check(proxy.mode() == "follow", "companion starts following")
	_check(proxy.cycle_order(false) == "wait", "first order is wait")
	_check(proxy.cycle_order(false) == "help", "second order is help")
	_check(proxy.route_id() == Graph.SAFE_ROUTE, "help chooses conservative west corridor")
	var help_state: Dictionary = State.set_companion(State.fresh(), proxy.checkpoint_state())
	_check(State.validate(help_state) and help_state["companion"]["mode"] == "help", "help order snapshots without modifying quest state")
	_check(help_state["interaction_count"] == 0 and not help_state["radio_repaired"], "help does not automatically repair radio")
	_check(proxy.cycle_order(false) == "follow", "help cycles to follow")
	_check(proxy.order_help(false), "explicit help order accepted in ordinary state")
	proxy.on_world_phase("disrupted")
	_check(proxy.mode() == "regroup", "world destruction cancels help and regroups")
	_check(proxy.route_id() == Graph.SAFE_ROUTE, "regroup stays on the safe route")
	_check(not proxy.order_help(false), "help rejected in disrupted phase")
	var damaged: Dictionary = State.advance_phase(help_state, "disrupted")
	_check(damaged["companion"]["mode"] == "regroup", "domain atomic phase transition matches runtime")
	_check(proxy.restore_checkpoint(damaged["companion"], "disrupted"), "restores saved group intent")
	_check(proxy.mode() == "regroup", "regroup persists through restoration")
	_check(proxy.fallback_active(), "restored regroup retains a dedicated safe waypoint")
	var initial_waypoint: Vector3 = proxy.target_position()
	_check(Graph.routes_for_phase("disrupted").has(Graph.SAFE_ROUTE), "fallback waypoint comes from valid west route")
	_check(initial_waypoint == Graph.closest_safe_anchor(proxy.global_position, "disrupted"), "regroup waypoint is an authored safe anchor")
	# A leader movement must not override the active fallback waypoint.
	leader.global_position = Vector3(5.3, 0.05, -3.12)
	proxy._target_elapsed = 1.0
	proxy._physics_process(0.016)
	_check(proxy.target_position() == initial_waypoint or not proxy.fallback_active(), "leader movement cannot immediately replace safe regroup target")
	_check(not proxy.set_route_choice(Graph.EAST_ROUTE), "blocked east route cannot be selected")
	_check(proxy.set_route_choice(Graph.SAFE_ROUTE), "west route remains selectable")
	_check(proxy.mode() == "follow", "successful regroup route choice resumes follow")
	proxy.set_waiting(true)
	_check(proxy.mode() == "wait" and proxy.velocity == Vector3.ZERO, "wait zeroes movement")
	_check(not proxy.order_help(false), "wait cannot bypass destroyed phase")
	var revision: int = int(help_state["state_revision"])
	_check(revision == 1 and damaged["state_revision"] == revision + 1, "help plus destruction use bounded state revisions")
	print("M1_COMPANION_LIFECYCLE: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(value: bool, label: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("M1_COMPANION_LIFECYCLE_FAIL: " + label)
