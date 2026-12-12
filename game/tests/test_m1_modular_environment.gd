extends SceneTree
## Visual-state checks only. No substitute for in-engine device review.
const Storefront := preload("res://src/art/m1_representative_storefront.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	var shop = Storefront.new()
	parent.add_child(shop)
	await process_frame
	_check(shop.mesh_count() >= 13, "representative facade includes modular details")
	_check(shop.phase() == "ordinary", "safe initial phase")
	_check(not shop.get_node("DamagedOverlay").visible, "damage hidden in ordinary phase")
	_check(shop.set_phase("disrupted"), "disruption phase supported")
	_check(shop.get_node("DamagedOverlay").visible, "damage visuals become visible")
	_check(shop.set_phase("aftermath") and shop.get_node("DamagedOverlay").visible, "damage survives aftermath")
	_check(not shop.set_phase("unknown"), "unknown phase rejected")
	_check(shop.phase() == "aftermath", "rejected phase cannot mutate state")
	shop.set_effect_intensity(2.0)
	_check(shop.effect_intensity() == 1.0, "effect intensity bounded")
	shop.set_effect_intensity(-1.0)
	_check(shop.effect_intensity() == 0.0, "effect resets completely")
	shop.set_effect_intensity(INF)
	_check(shop.effect_intensity() == 0.0, "invalid effect values rejected")
	print("M1_MODULAR_ENVIRONMENT: %d passed %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		push_error("M1_MODULAR_ENVIRONMENT_FAIL: " + label)
