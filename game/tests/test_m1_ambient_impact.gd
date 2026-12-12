extends SceneTree
## ATS-M1-07 effects work with and without imported street geometry.
const Impact := preload("res://src/art/m1_ambient_impact.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var effect = Impact.new()
	world.add_child(effect)
	await process_frame
	_check(effect.visual_count() == 2, "effect uses exactly two lightweight meshes")
	_check(effect.intensity() == 0.0 and effect.reduced_effects(), "default effect is off and reduced")
	_check(not effect.get_node("LowImpactGlow").visible, "idle impact glow invisible")
	effect.set_intensity(1.0, true)
	_check(effect.get_node("LowImpactGlow").visible, "visual activates without a storefront")
	var glow := effect.get_node("LowImpactGlow") as MeshInstance3D
	var alpha_reduced: float = (glow.material_override as StandardMaterial3D).albedo_color.a
	effect.set_intensity(1.0, false)
	var alpha_normal: float = (glow.material_override as StandardMaterial3D).albedo_color.a
	_check(alpha_reduced < alpha_normal and alpha_normal <= Impact.MAX_GLOW_ALPHA, "reduced-effects limits actual material opacity")
	effect.set_intensity(3.0, false)
	_check(effect.intensity() == 1.0, "intensity bounded")
	effect.set_intensity(NAN, false)
	_check(effect.intensity() == 0.0, "invalid input cannot make an unbounded flash")
	_check(not glow.visible and not effect.get_node("DistantDust").visible, "reset hides both visual meshes")
	print("M1_AMBIENT_IMPACT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error("M1_AMBIENT_IMPACT_FAIL: " + label)
