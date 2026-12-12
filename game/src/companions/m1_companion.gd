extends CharacterBody3D
## ATS-M1-06 temporary civilian proxy; never commits story or inventory changes.
const Policy := preload("res://src/companions/m1_companion_policy.gd")
const Graph := preload("res://src/world/m1_route_graph.gd")
const SPEED := 2.15
const STOP_DISTANCE := 1.75
const REGROUP_DISTANCE := 0.62
const STALL_TIMEOUT := 3.0
var _leader: CharacterBody3D
var _world: Node3D
var _agent: NavigationAgent3D
var _mode: String = Policy.FOLLOW
var _phase: String = "ordinary"
var _route: String = Graph.SAFE_ROUTE
var _destination: Vector3 = Vector3.ZERO
var _target_elapsed: float = 0.0
var _stuck_elapsed: float = 0.0
var _last_sample_position: Vector3 = Vector3.ZERO
var _fallback_active: bool = false
var _fallback_stalls: int = 0

func configure(leader: CharacterBody3D, scene_world: Node3D) -> void:
	_leader = leader
	_world = scene_world

func _ready() -> void:
	name = "TemporaryCompanion_Proxy"
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.3
	var shape := CapsuleShape3D.new()
	shape.radius = 0.26
	shape.height = 1.66
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.83
	add_child(collider)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.26
	mesh.height = 1.66
	var visual := MeshInstance3D.new()
	visual.name = "TemporaryCompanionVisual_NotFinalArt"
	visual.mesh = mesh
	visual.position.y = 0.83
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("957c62")
	visual.material_override = cloth
	add_child(visual)
	var label := Label3D.new()
	label.text = "CIVILIAN - TEST COMPANION"
	label.position.y = 2.05
	label.font_size = 26
	label.pixel_size = 0.0028
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	_agent = NavigationAgent3D.new()
	_agent.name = "CompanionNavigator"
	_agent.navigation_layers = 1
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 1.3
	_agent.avoidance_enabled = false
	add_child(_agent)

func checkpoint_state() -> Dictionary:
	return {"id": "civilian_trial_01", "mode": _mode, "route": _route, "position": {"x": global_position.x, "y": maxf(global_position.y, 0.0), "z": global_position.z}}

func restore_checkpoint(payload: Dictionary, phase: String) -> bool:
	if not payload.has_all(["id", "mode", "route", "position"]) or payload["id"] != "civilian_trial_01":
		return false
	_phase = phase
	var chosen: String = Policy.route_for_phase(phase, str(payload["route"]))
	if chosen.is_empty():
		return false
	_route = chosen
	_mode = str(payload["mode"])
	if _route != str(payload["route"]) and _mode != Policy.WAIT:
		_mode = Policy.REGROUP
	var at: Dictionary = payload["position"]
	var requested := Vector3(float(at["x"]), float(at["y"]), float(at["z"]))
	var safe: Vector3 = Policy.target_for_player(requested, phase)
	global_position = safe
	velocity = Vector3.ZERO
	_stuck_elapsed = 0.0
	_fallback_stalls = 0
	_fallback_active = (_mode == Policy.REGROUP)
	_destination = Policy.regroup_target(global_position, phase) if _fallback_active else Vector3.ZERO
	_last_sample_position = global_position
	_target_elapsed = 1.0
	reset_physics_interpolation()
	return true

func fallback_active() -> bool:
	return _fallback_active

func target_position() -> Vector3:
	return _destination

## Keep the fallback target pinned until arrival; no automatic teleport.
func begin_safe_regroup() -> void:
	_mode = Policy.REGROUP
	_route = Graph.SAFE_ROUTE
	_fallback_active = true
	_destination = Policy.regroup_target(global_position, _phase)
	_stuck_elapsed = 0.0
	_target_elapsed = 0.0
	if _agent != null:
		_agent.target_position = _destination

func mode() -> String:
	return _mode

func route_id() -> String:
	return _route

func order_help(radio_repaired: bool) -> bool:
	if not Policy.help_available(_phase, radio_repaired):
		return false
	_mode = Policy.HELP
	_route = Graph.SAFE_ROUTE
	_fallback_active = false
	_fallback_stalls = 0
	_stuck_elapsed = 0.0
	_target_elapsed = 1.0
	return true

func cycle_order(radio_repaired: bool) -> String:
	var requested: String = Policy.next_order(_mode)
	if requested == Policy.HELP and not order_help(radio_repaired):
		requested = Policy.FOLLOW
	if requested == Policy.FOLLOW:
		set_waiting(false)
	elif requested == Policy.WAIT:
		set_waiting(true)
	return _mode

func set_waiting(waiting: bool) -> void:
	_mode = Policy.WAIT if waiting else Policy.FOLLOW
	_fallback_active = false
	_fallback_stalls = 0
	_stuck_elapsed = 0.0
	velocity = Vector3.ZERO

func toggle_waiting() -> String:
	set_waiting(_mode != Policy.WAIT)
	return _mode

func on_world_phase(phase: String) -> void:
	_phase = phase
	var selected: String = Policy.route_for_phase(phase, _route)
	if selected.is_empty():
		_mode = Policy.WAIT
		velocity = Vector3.ZERO
		return
	if _mode == Policy.HELP and phase != "ordinary":
		begin_safe_regroup()
	if selected != _route:
		begin_safe_regroup()
	elif _mode == Policy.REGROUP:
		begin_safe_regroup()

func set_route_choice(route: String) -> bool:
	if not Graph.can_use(_phase, route):
		return false
	_route = route
	if _mode == Policy.REGROUP:
		_mode = Policy.FOLLOW
	_fallback_active = false
	_fallback_stalls = 0
	_stuck_elapsed = 0.0
	return true

func _physics_process(delta: float) -> void:
	if _leader == null or _world == null or _agent == null:
		return
	if _mode == Policy.WAIT or NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map) == 0:
		velocity = Vector3.ZERO
		return
	# In ordinary streets a companion can infer the chosen east corridor
	# from the leader's location; a later destruction phase revokes it.
	if _phase == "ordinary" and not _fallback_active and _mode == Policy.FOLLOW:
		if _leader.global_position.x > 3.5:
			_route = Graph.EAST_ROUTE
		elif _leader.global_position.x < 1.0:
			_route = Graph.SAFE_ROUTE
	_target_elapsed += delta
	if _target_elapsed >= 0.45:
		_target_elapsed = 0.0
		if not _fallback_active:
			_destination = Policy.help_target(_phase) if _mode == Policy.HELP else Policy.target_for_player(_leader.global_position, _phase)
		_agent.target_position = _destination
	var destination: Vector3 = _destination
	var arrival_distance: float = REGROUP_DISTANCE if _fallback_active else STOP_DISTANCE
	if global_position.distance_to(destination) <= arrival_distance:
		if _mode == Policy.HELP:
			velocity.x = 0.0
			velocity.z = 0.0
			_stuck_elapsed = 0.0
		if _fallback_active:
			_fallback_active = false
			_fallback_stalls = 0
			_stuck_elapsed = 0.0
			_target_elapsed = 1.0
		if _mode == Policy.REGROUP:
			_mode = Policy.FOLLOW
		velocity.x = move_toward(velocity.x, 0.0, delta * 8.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 8.0)
	elif not _agent.is_navigation_finished():
		var next_point: Vector3 = _agent.get_next_path_position()
		var vector: Vector3 = next_point - global_position
		vector.y = 0.0
		if vector.length_squared() > 0.01:
			var heading: Vector3 = vector.normalized() * SPEED
			velocity.x = move_toward(velocity.x, heading.x, delta * 8.0)
			velocity.z = move_toward(velocity.z, heading.z, delta * 8.0)
	else:
		# No route: stop. Do not teleport across destroyed geometry.
		velocity.x = move_toward(velocity.x, 0.0, delta * 8.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 8.0)
	# A prolonged lack of horizontal progress switches to the authored west
	# fallback, never teleporting and never changing story or inventory.
	if _mode == Policy.FOLLOW or _mode == Policy.REGROUP or _mode == Policy.HELP:
		var moved: float = Vector2(global_position.x - _last_sample_position.x, global_position.z - _last_sample_position.z).length()
		if global_position.distance_to(destination) > arrival_distance and moved < 0.012:
			_stuck_elapsed += delta
		else:
			_stuck_elapsed = 0.0
		if _stuck_elapsed >= STALL_TIMEOUT:
			if _fallback_active:
				# A second blocked path is not a reason to repeatedly retry.
				_fallback_stalls += 1
				_mode = Policy.WAIT
				_fallback_active = false
				velocity = Vector3.ZERO
				_stuck_elapsed = 0.0
			else:
				begin_safe_regroup()
	_last_sample_position = global_position
	if is_on_floor():
		velocity.y = -0.1
	else:
		velocity.y -= 9.8 * delta
	move_and_slide()
