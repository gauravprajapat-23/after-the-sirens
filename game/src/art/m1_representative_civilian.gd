extends Node3D
## ATS-M1-07: original low-poly representative civilian assembled from primitives.
## Does not replace approved Blender source or production animations.
const FABRIC := Color(0.31, 0.39, 0.41)
const ACCENT := Color(0.64, 0.40, 0.29)
const SKIN := Color(0.66, 0.49, 0.36)
const DARK := Color(0.11, 0.14, 0.17)

var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _gait: float = 0.0
var _walking: bool = false
var _swing: float = 0.0

func _ready() -> void:
	name = "M1_RepresentativeCivilian_NotFinalArt"
	_make_box("Torso", Vector3(0.0, 1.16, 0.0), Vector3(0.51, 0.72, 0.26), FABRIC)
	_make_box("ShoulderSeam", Vector3(0.0, 1.50, 0.01), Vector3(0.55, 0.09, 0.29), ACCENT)
	_make_box("Waist", Vector3(0.0, 0.77, 0.0), Vector3(0.43, 0.18, 0.25), DARK)
	_make_sphere("Head", Vector3(0.0, 1.69, 0.0), Vector3(0.175, 0.215, 0.18), SKIN)
	_make_box("Hair", Vector3(0.0, 1.87, -0.015), Vector3(0.34, 0.085, 0.29), DARK)
	_make_box("Backpack", Vector3(0.0, 1.13, 0.19), Vector3(0.38, 0.46, 0.18), ACCENT)
	_make_box("LeftStrap", Vector3(-0.18, 1.26, -0.14), Vector3(0.06, 0.47, 0.035), ACCENT)
	_make_box("RightStrap", Vector3(0.18, 1.26, -0.14), Vector3(0.06, 0.47, 0.035), ACCENT)
	_make_box("LeftEye", Vector3(-0.075, 1.69, -0.174), Vector3(0.035, 0.024, 0.018), DARK)
	_make_box("RightEye", Vector3(0.075, 1.69, -0.174), Vector3(0.035, 0.024, 0.018), DARK)
	_make_box("JacketPatch", Vector3(-0.15, 1.25, -0.15), Vector3(0.14, 0.14, 0.035), ACCENT)
	_left_arm = _limb("LeftArm", Vector3(-0.36, 1.44, 0.0), Vector3(0.17, 0.58, 0.18), FABRIC)
	_right_arm = _limb("RightArm", Vector3(0.36, 1.44, 0.0), Vector3(0.17, 0.58, 0.18), FABRIC)
	_left_leg = _limb("LeftLeg", Vector3(-0.14, 0.72, 0.0), Vector3(0.2, 0.65, 0.22), DARK)
	_right_leg = _limb("RightLeg", Vector3(0.14, 0.72, 0.0), Vector3(0.2, 0.65, 0.22), DARK)
	_make_box("LeftShoe", Vector3(-0.14, 0.09, -0.07), Vector3(0.23, 0.18, 0.35), DARK)
	_make_box("RightShoe", Vector3(0.14, 0.09, -0.07), Vector3(0.23, 0.18, 0.35), DARK)

func set_walking(moving: bool, delta: float) -> void:
	_walking = moving
	if moving:
		_gait = fmod(_gait + maxf(delta, 0.0) * 7.0, TAU)
	var target_swing: float = sin(_gait) * 0.26 if moving else 0.0
	_swing = move_toward(_swing, target_swing, maxf(delta, 0.0) * 2.2)
	if _left_arm != null:
		_left_arm.rotation.x = -_swing
		_right_arm.rotation.x = _swing
		_left_leg.rotation.x = _swing
		_right_leg.rotation.x = -_swing

func mesh_count() -> int:
	var count: int = 0
	for child: Node in find_children("*", "MeshInstance3D", true, false):
		count += 1
	return count

func _limb(label: String, at: Vector3, size: Vector3, tint: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	add_child(pivot)
	var piece := _mesh_box(size, tint)
	piece.position.y = -size.y * 0.5
	pivot.add_child(piece)
	return pivot

func _make_box(label: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var piece := _mesh_box(size, tint)
	piece.name = label
	piece.position = at
	add_child(piece)

func _mesh_box(size: Vector3, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.93
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _make_sphere(label: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.position = at
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 8
	shape.rings = 4
	node.mesh = shape
	node.scale = size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.95
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
