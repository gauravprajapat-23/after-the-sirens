extends CharacterBody3D
## A 1.75 m playable scale proxy, not a finished Ayan character asset.

const Motion := preload("res://src/player/m1_locomotion.gd")
const HEIGHT := 1.75
const RADIUS := 0.28
const WALK_SPEED := Motion.WALK_SPEED
const RUN_SPEED := Motion.RUN_SPEED
const LOOK_SENSITIVITY := 0.003

var _touch_move := Vector2.ZERO
var _touch_run: bool = false
var _touch_crouch: bool = false
var _hop_queued: bool = false
var _crouched: bool = false
var _body_collider: CollisionShape3D
var _mouse_look: bool = false
var _wait_for_neutral: bool = false
var _yaw: float = 0.0
var _pitch: float = -0.23
var _walk_phase: float = 0.0
var _camera_pivot: Node3D
var _visual: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D

func _ready() -> void:
	name = "PlayableScaleProxy"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 2
	collision_mask = 5
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	_body_collider = collider
	collider.position.y = HEIGHT * 0.5
	add_child(collider)
	_build_scale_proxy()
	_build_camera()

func _physics_process(delta: float) -> void:
	var move_input := Input.get_vector("m0_left", "m0_right", "m0_forward", "m0_back")
	var look_input := Input.get_vector("m0_look_left", "m0_look_right", "m0_look_up", "m0_look_down")
	if _wait_for_neutral:
		if move_input.length() < 0.1 and look_input.length() < 0.1 and _touch_move.length() < 0.1:
			_wait_for_neutral = false
		move_input = Vector2.ZERO
		look_input = Vector2.ZERO
	if _touch_move.length() > move_input.length():
		move_input = _touch_move
	apply_look(look_input * delta * 480.0)
	var direction: Vector3 = Motion.planar_direction(move_input, _yaw)
	var crouch_requested := _touch_crouch or Input.is_action_pressed("m0_crouch")
	_set_crouched(crouch_requested)
	var running := (_touch_run or Input.is_action_pressed("m0_run")) and not _crouched
	velocity = Motion.approach_velocity(velocity, direction, running, _crouched, delta)
	if is_on_floor():
		velocity.y = Motion.HOP_SPEED if _hop_queued and not _crouched else -0.1
	else:
		velocity.y -= 9.8 * delta
	_hop_queued = false
	move_and_slide()
	_animate_proxy(direction, running, delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_look = event.pressed
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _mouse_look else Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_look:
		apply_look(event.relative)
		get_viewport().set_input_as_handled()

func set_touch_movement(value: Vector2) -> void:
	_touch_move = value.limit_length()

func set_touch_running(value: bool) -> void:
	_touch_run = value

func request_hop() -> void:
	_hop_queued = true

func set_touch_crouching(value: bool) -> void:
	_touch_crouch = value

func is_crouched() -> bool:
	return _crouched

func _set_crouched(value: bool) -> void:
	if value == _crouched or _body_collider == null:
		return
	if not value and not _can_stand():
		return
	_crouched = value
	var height_value: float = Motion.CROUCH_HEIGHT if value else HEIGHT
	var capsule := _body_collider.shape as CapsuleShape3D
	capsule.height = height_value
	_body_collider.position.y = height_value * 0.5
	if _visual != null:
		_visual.scale.y = height_value / HEIGHT
	if _camera_pivot != null:
		_camera_pivot.position.y = 0.92 if value else 1.35

func _can_stand() -> bool:
	var standing_shape := CapsuleShape3D.new()
	standing_shape.radius = RADIUS
	standing_shape.height = HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = Transform3D(global_transform.basis, global_position + Vector3.UP * HEIGHT * 0.5)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func apply_look(delta_pixels: Vector2) -> void:
	_yaw -= delta_pixels.x * LOOK_SENSITIVITY
	_pitch = clampf(_pitch - delta_pixels.y * LOOK_SENSITIVITY, -0.88, 0.25)
	if _camera_pivot != null:
		_camera_pivot.rotation = Vector3(_pitch, _yaw, 0.0)

func clear_held_input() -> void:
	_touch_move = Vector2.ZERO
	_touch_run = false
	_touch_crouch = false
	_hop_queued = false
	_mouse_look = false
	_wait_for_neutral = true
	velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func reset_camera() -> void:
	_yaw = 0.0
	_pitch = -0.23
	apply_look(Vector2.ZERO)

func place_at(position_value: Vector3) -> void:
	global_position = position_value
	velocity = Vector3.ZERO
	reset_physics_interpolation()

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "ShoulderCameraPivot"
	_camera_pivot.position.y = 1.35
	add_child(_camera_pivot)
	var arm := SpringArm3D.new()
	arm.name = "CameraCollisionArm"
	arm.spring_length = 4.5
	arm.margin = 0.16
	arm.collision_mask = 1
	var camera_shape := SphereShape3D.new()
	camera_shape.radius = 0.12
	arm.shape = camera_shape
	arm.add_excluded_object(get_rid())
	_camera_pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 62.0
	camera.near = 0.08
	camera.far = 180.0
	camera.current = true
	arm.add_child(camera)
	apply_look(Vector2.ZERO)

func _build_scale_proxy() -> void:
	_visual = Node3D.new()
	_visual.name = "ProceduralScaleProxy_NotFinalCharacter"
	add_child(_visual)
	var shirt := _material(Color("547f7c"))
	var trousers := _material(Color("34434a"))
	var skin := _material(Color("c49a79"))
	var shoes := _material(Color("282d31"))
	var hair := _material(Color("3a302b"))
	_capsule(_visual, Vector3(0.0, 1.19, 0.0), 0.22, 0.56, shirt)
	_box(_visual, Vector3(0.0, 0.88, 0.0), Vector3(0.37, 0.23, 0.26), trousers)
	_capsule(_visual, Vector3(0.0, 1.48, 0.0), 0.075, 0.14, skin)
	var head := SphereMesh.new()
	head.radius = 0.145
	head.height = 0.29
	_mesh(_visual, Vector3(0.0, 1.60, -0.015), head, skin)
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.148
	hair_mesh.height = 0.17
	_mesh(_visual, Vector3(0.0, 1.67, 0.005), hair_mesh, hair)
	_box(_visual, Vector3(0.0, 1.59, -0.145), Vector3(0.05, 0.055, 0.045), skin)
	_left_leg = _leg(-0.105, trousers, shoes)
	_right_leg = _leg(0.105, trousers, shoes)
	_left_arm = _arm(-0.285, shirt, skin)
	_right_arm = _arm(0.285, shirt, skin)
	# A small everyday shoulder bag reinforces the civilian scale reference.
	_box(_visual, Vector3(-0.25, 0.91, 0.07), Vector3(0.13, 0.28, 0.24), _material(Color("9d7c56")))

func _leg(x_value: float, cloth: StandardMaterial3D, footwear: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x_value, 0.86, 0.0)
	_visual.add_child(pivot)
	_capsule(pivot, Vector3(0.0, -0.36, 0.0), 0.095, 0.72, cloth)
	_box(pivot, Vector3(0.0, -0.79, -0.055), Vector3(0.18, 0.12, 0.29), footwear)
	return pivot

func _arm(x_value: float, sleeve: StandardMaterial3D, skin: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x_value, 1.38, 0.0)
	_visual.add_child(pivot)
	_capsule(pivot, Vector3(0.0, -0.18, 0.0), 0.075, 0.34, sleeve)
	_capsule(pivot, Vector3(0.0, -0.43, 0.0), 0.062, 0.23, skin)
	return pivot

func _animate_proxy(direction: Vector3, running: bool, delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var weight := clampf(speed / WALK_SPEED, 0.0, 1.0)
	_walk_phase += delta * (11.0 if running else (4.0 if _crouched else 7.0)) * weight
	if direction.length_squared() > 0.01:
		var facing := atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, facing, minf(12.0 * delta, 1.0))
	var step := sin(_walk_phase) * 0.38 * weight
	_left_leg.rotation.x = step
	_right_leg.rotation.x = -step
	_left_arm.rotation.x = -step * 0.65
	_right_arm.rotation.x = step * 0.65

func _capsule(parent: Node3D, at: Vector3, radius_value: float, height_value: float, material: StandardMaterial3D) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius_value
	mesh.height = height_value
	_mesh(parent, at, mesh, material)

func _box(parent: Node3D, at: Vector3, dimensions: Vector3, material: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	_mesh(parent, at, mesh, material)

func _mesh(parent: Node3D, at: Vector3, mesh: Mesh, material: StandardMaterial3D) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)

static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	return material
