extends Node3D
## M1-07 visual-only distant impact glow and dust for either street import path.
## No audio, collision, NavigationServer writes, story changes or strobing.
const MAX_GLOW_ALPHA: float = 0.18
const MAX_DUST_ALPHA: float = 0.13
var _strength: float = 0.0
var _reduced: bool = true
var _glow: MeshInstance3D
var _dust: MeshInstance3D

func _ready() -> void:
	name = "M1_StageImpact_VisualOnly"
	_glow = _make_plane("LowImpactGlow", Vector3(0.0, 2.6, -0.25), Vector2(5.2, 1.25), Color(0.94, 0.48, 0.17), 0.0)
	_dust = _make_plane("DistantDust", Vector3(0.0, 0.92, -0.40), Vector2(5.6, 1.65), Color(0.40, 0.34, 0.30), 0.0)
	set_intensity(0.0, true)

func _make_plane(label: String, at: Vector3, dims: Vector2, tint: Color, opacity: float) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.position = at
	var quad := QuadMesh.new()
	quad.size = dims
	visual.mesh = quad
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(tint.r, tint.g, tint.b, opacity)
	visual.material_override = material
	add_child(visual)
	return visual

func set_intensity(value: float, reduced: bool = true) -> void:
	_reduced = reduced
	_strength = clampf(value, 0.0, 1.0) if is_finite(value) else 0.0
	_update_layer(_glow, MAX_GLOW_ALPHA * _strength * (0.45 if reduced else 1.0))
	_update_layer(_dust, MAX_DUST_ALPHA * _strength * (0.65 if reduced else 1.0))

func intensity() -> float:
	return _strength

func reduced_effects() -> bool:
	return _reduced

func visual_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()

func _update_layer(visual: MeshInstance3D, opacity: float) -> void:
	if visual == null:
		return
	visual.visible = opacity > 0.001
	var material := visual.material_override as StandardMaterial3D
	if material != null:
		var base: Color = material.albedo_color
		base.a = clampf(opacity, 0.0, 1.0)
		material.albedo_color = base
