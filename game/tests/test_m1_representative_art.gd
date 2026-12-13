extends SceneTree
const Character := preload("res://src/art/m1_representative_civilian.gd")
const Sampler := preload("res://src/performance/m1_perf_sampler.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var root_node := Node3D.new()
	root.add_child(root_node)
	var visual = Character.new()
	root_node.add_child(visual)
	await process_frame
	_check(visual.mesh_count() >= 9, "representative civilian contains articulated mesh parts")
	_check(visual.get_node_or_null("Head") != null and visual.get_node_or_null("LeftLeg") != null, "readable body silhouette exists")
	_check(visual.get_node_or_null("Backpack") != null and visual.get_node_or_null("LeftStrap") != null, "pack and harness visually readable")
	_check(visual.get_node_or_null("RightShoe") != null and visual.get_node_or_null("LeftEye") != null, "shoes and face detail present")
	visual.set_walking(true, 0.2)
	var arm: Node3D = visual.get_node("LeftArm")
	_check(absf(arm.rotation.x) > 0.01, "walking moves authored arm pivot")
	visual.set_walking(false, 0.2)
	_check(is_equal_approx(arm.rotation.x, 0.0), "idle pose rests")
	var empty: Array[float] = []
	var numbers: Array[float] = [5.0, 10.0, 15.0, 20.0]
	_check(Sampler.percentile(empty, 0.95) == 0.0, "empty metrics are valid")
	_check(Sampler.percentile(numbers, 0.95) == 20.0, "p95 nearest rank uses supplied sorted samples")
	var sampler = Sampler.new()
	root_node.add_child(sampler)
	sampler.begin("smoke")
	_check(sampler.running(), "opt-in sample begins")
	_check(not sampler.write_report(), "active sample cannot publish incomplete results")
	_check(sampler.report()["target_sample_count"] == Sampler.MAX_SAMPLES, "default profiling uses 60-second limit")
	_check(sampler.report()["duration_unpaused_seconds"] == 0.0, "report starts with zero observed duration")
	sampler.begin("extended", true)
	_check(sampler.report()["target_sample_count"] == Sampler.EXTENDED_SAMPLES, "extended profile uses 15-minute capture")
	_check(not sampler.write_report("user://m1_performance_extended.json"), "incomplete extended profile cannot be published")
	_check(sampler.report()["sample_count"] == 0, "no fabricated measurements")
	_check(sampler.report()["worst_frame_interval_p95_ms"] == 0.0, "empty intervals are not fabricated")
	sampler.set_process(false)
	print("M1_REPRESENTATIVE_ART: %d passed %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("M1_REP_ART_FAIL: " + label)
