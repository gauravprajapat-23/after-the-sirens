extends SceneTree
## Headless scene integration for cinematic controls and presentation cleanup.
const Cinematic := preload("res://src/cinematics/m1_attack_intro.gd")
var passed: int = 0
var failed: int = 0
var completed_count: int = 0
var skip_count: int = 0
var pause_count: int = 0

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var world := Node3D.new()
	world.name = "CinematicTestWorld"
	root.add_child(world)
	var player_camera := Camera3D.new()
	player_camera.name = "PlayerCamera"
	world.add_child(player_camera)
	player_camera.make_current()
	var cinematic = Cinematic.new()
	world.add_child(cinematic)
	cinematic.configure(world, player_camera)
	cinematic.completed.connect(func() -> void: completed_count += 1)
	cinematic.skip_requested.connect(func() -> void: skip_count += 1)
	cinematic.pause_requested.connect(func() -> void: pause_count += 1)
	await process_frame
	_check(not cinematic.is_running(), "starts stopped")
	_check(cinematic.reduced_effects() and cinematic.large_subtitles(), "accessible defaults enabled")
	var toolbar: HFlowContainer = cinematic.find_child("CinematicResponsiveToolbar", true, false) as HFlowContainer
	_check(toolbar != null and toolbar.get_child_count() >= 6, "responsive cinematic actions grouped in flow container")
	_check(cinematic.find_child("RetryCheckpointButton", true, false) != null, "retry action is part of responsive toolbar")
	cinematic.start()
	_check(cinematic.is_running() and cinematic.visible, "start reveals sequence")
	var movie_camera: Camera3D = world.get_node_or_null("M1_AuthoringCinematicCamera") as Camera3D
	_check(movie_camera != null and movie_camera.current, "cinematic selects authored camera")
	cinematic._process(1.0)
	var before_pause: float = cinematic.elapsed()
	paused = true
	cinematic.set_paused(true)
	cinematic._process(4.0)
	_check(is_equal_approx(cinematic.elapsed(), before_pause), "pause freezes elapsed cinematic time")
	_check(completed_count == 0, "paused cinematic cannot complete")
	paused = false
	cinematic.set_paused(false)
	cinematic._process(9.0)
	_check(completed_count == 1, "natural completion emitted once")
	cinematic._process(1.0)
	_check(completed_count == 1, "repeated tick cannot duplicate completion")
	cinematic.show_save_failure("Storage unavailable")
	_check(cinematic.is_running(), "failed final checkpoint keeps cinematic active")
	var saved_skip: Button = cinematic.find_child("CinematicSkipButton", true, false) as Button
	_check(saved_skip != null and saved_skip.disabled, "normal skip is disabled during failed completion")
	_check(cinematic.has_save_failure(), "save failure is visible and recoverable")
	var retry: Button = cinematic.find_child("RetryCheckpointButton", true, false) as Button
	_check(retry != null and retry.visible and not retry.disabled, "retry remains actionable")
	if retry != null:
		retry.pressed.emit()
	_check(skip_count == 1, "retry requests the same completion callback")
	cinematic.stop()
	_check(not cinematic.has_save_failure(), "handoff clears stale failure notice")
	_check(not cinematic.is_running() and not cinematic.visible, "handoff hides overlay")
	_check(player_camera.current, "handoff restores player camera")
	cinematic.start()
	_check(is_equal_approx(cinematic.elapsed(), 0.0), "new sequence restarts at safe beginning")
	cinematic.stop()
	_check(completed_count == 1, "stop does not commit story state")
	print("M1_CINEMATIC_LIFECYCLE: %d passed %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error("M1_CINEMATIC_LIFECYCLE_FAIL: " + label)
