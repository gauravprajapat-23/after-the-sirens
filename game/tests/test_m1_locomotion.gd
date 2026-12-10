extends SceneTree
## ATS-M1-01/02: deterministic movement tests without a rendering device.
const Motion := preload("res://src/player/m1_locomotion.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	_check(is_equal_approx(Motion.speed_for(false, false), 2.6), "civilian walk")
	_check(Motion.HOP_SPEED > 0.0 and Motion.HOP_SPEED < 4.5, "small civilian obstacle hop only")
	_check(is_equal_approx(Motion.speed_for(true, false), 4.5), "limited sprint")
	_check(is_equal_approx(Motion.speed_for(true, true), 1.35), "crouch always overrides sprint")
	_check(Motion.planar_direction(Vector2(0, -1), 0).is_equal_approx(Vector3(0, 0, -1)), "camera-relative forward")
	_check(Motion.planar_direction(Vector2(2, 0), 0).length() <= 1.001, "analog input is clamped")
	var accelerated: Vector3 = Motion.approach_velocity(Vector3.ZERO, Vector3(0, 0, -1), false, false, 0.05)
	_check(is_equal_approx(accelerated.z, -0.6), "horizontal acceleration bounded")
	_check(Motion.approach_velocity(Vector3(1, 2, 3), Vector3.ZERO, false, false, 1.0).is_equal_approx(Vector3(0, 2, 0)), "release decelerates without altering gravity")
	print("M1_LOCOMOTION_RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("M1 FAIL: " + label)
