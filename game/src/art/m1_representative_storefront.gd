extends Node3D
## ATS-M1-07 representative modular storefront and debris atmosphere.
## Visual-only: imported collision manifest and navigation remain authoritative.
const WALL := Color(0.53, 0.50, 0.44)
const TRIM := Color(0.22, 0.30, 0.32)
const GLASS := Color(0.20, 0.32, 0.37)
const RUBBLE := Color(0.37, 0.35, 0.32)
var _damage: Node3D
var _glow: MeshInstance3D
var _dust: MeshInstance3D
var _phase: String = "ordinary"
var _intensity: float = 0.0

func _ready() -> void:
	name = "M1_RepresentativeStorefront_NotFinalArt"
	# 3.6 m x 2.9 m illustrative section, within existing validation courtyard.
	_box("FrontWall", Vector3(0, 1.50, 0), Vector3(3.6, 3.0, 0.18), WALL)
	_box("SideWall", Vector3(-1.75, 1.5, 0.85), Vector3(0.12, 3.0, 1.9), WALL)
	_box("RoofLine", Vector3(0, 3.04, 0.3), Vector3(3.85, 0.18, 2.35), TRIM)
	_box("ShopSign", Vector3(-0.20, 2.61, -0.13), Vector3(2.70, 0.35, 0.07), TRIM)
	_box("Window", Vector3(-0.81, 1.47, -0.14), Vector3(0.96, 1.30, 0.045), GLASS)
	_box("Door", Vector3(0.98, 1.01, -0.15), Vector3(0.76, 2.0, 0.045), TRIM)
	_box("Awning", Vector3(0.0, 2.35, -0.40), Vector3(3.48, 0.09, 0.84), Color(0.44, 0.24, 0.20))
	_damage = Node3D.new()
	_damage.name = "DamagedOverlay"
	add_child(_damage)
	_box("BrokenAwning", Vector3(-0.50, 2.20, -0.68), Vector3(2.4, 0.12, 0.55), RUBBLE, _damage)
	for i: int in 4:
		_box("Rubble%02d" % i, Vector3(-1.1 + i * 0.64, 0.11, -0.73), Vector3(0.4, 0.18, 0.3), RUBBLE, _damage)
	_glow = _box("ImpactAmbient", Vector3(0.0, 2.70, -0.40), Vector3(2.8, 0.12, 0.10), Color(0.93, 0.41, 0.13))
	_dust = _box("DustLayer", Vector3(0.0, 0.80, -0.50), Vector3(3.55, 1.6, 0.045), Color(0.37, 0.34, 0.30))
	set_phase("ordinary")
	set_effect_intensity(0.0)

func set_phase(phase: String) -> bool:
	if not phase in ["ordinary", "disrupted", "aftermath"]:
		return false
	_phase = phase
	if _damage != null:
		_damage.visible = phase != "ordinary"
	return true

func phase() -> String:
	return _phase

func set_effect_intensity(value: float) -> void:
	_intensity = clampf(value, 0.0, 1.0) if is_finite(value) else 0.0
	if _glow != null:
		_glow.visible = _intensity > 0.001
		_glow.transparency = 1.0 - _intensity * 0.48
	if _dust != null:
		_dust.visible = _intensity > 0.001
		_dust.transparency = 1.0 - _intensity * 0.22

func effect_intensity() -> float:
	return _intensity

func mesh_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()

func _box(label: String, at: Vector3, size: Vector3, tint: Color, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.position = at
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.94
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(node)
	return node
