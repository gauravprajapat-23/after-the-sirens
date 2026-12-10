extends RefCounted
## Injected input exercises routing only; it is not a physical touch/device test.

static func run(app: Node, failures: Array[String]) -> void:
	var player: CharacterBody3D = app.get("_player")
	var hud: CanvasLayer = app.get("_hud")
	var touch: Control = hud.get("_touch")
	hud.call("set_touch_enabled", true)
	player.call("place_at", Vector3(0.0, 0.05, 4.0))
	await app.get_tree().physics_frame
	await app.get_tree().physics_frame
	var start := player.global_position
	var size_value: Vector2 = touch.size
	var move_at := Vector2(118.0, size_value.y - 116.0)
	_touch(0, move_at, true)
	_drag(0, move_at + Vector2(0.0, -62.0), Vector2(0.0, -62.0))
	var yaw_before: float = player.get("_yaw")
	_touch(1, Vector2(size_value.x - 380.0, 360.0), true)
	_drag(1, Vector2(size_value.x - 335.0, 360.0), Vector2(45.0, 0.0))
	_touch(2, Vector2(size_value.x - 268.0, size_value.y - 72.0), true)
	for _frame: int in 12:
		await app.get_tree().physics_frame
	app.call("_check", player.global_position.distance_to(start) > 0.12, "Native multi-touch movement reaches the player controller", failures)
	app.call("_check", absf(float(player.get("_yaw")) - yaw_before) > 0.05 and bool(player.get("_touch_run")), "Simultaneous native look and run controls route independently", failures)
	app.call("_load_game", false)
	app.call("_check", int(touch.get("_move_pointer")) == -1 and int(touch.get("_run_pointer")) == -1 and player.velocity == Vector3.ZERO, "Load clears held touch pointers and movement", failures)
	_touch(0, move_at, false)
	_touch(1, Vector2(size_value.x - 335.0, 360.0), false)
	_touch(2, Vector2(size_value.x - 268.0, size_value.y - 72.0), false)
	# M1: verify native crouch is independent and clears on release.
	var crouch_at := Vector2(size_value.x - 268.0, size_value.y - 137.0)
	_touch(5, crouch_at, true)
	app.call("_check", bool(player.get("_touch_crouch")), "Native touch crouch reaches the player controller", failures)
	_touch(5, crouch_at, false)
	app.call("_check", not bool(player.get("_touch_crouch")), "Native touch crouch releases independently", failures)
	var store: RefCounted = app.get("_store")
	var before: Dictionary = store.call("load_state")
	var buttons: Array = hud.get("_buttons")
	var save_button: Button = buttons[0]
	var save_at := save_button.get_global_rect().get_center()
	_touch(3, save_at, true)
	_touch(3, save_at, false)
	var after: Dictionary = store.call("load_state")
	app.call("_check", int(after.get("generation", 0)) > int(before.get("generation", 0)), "Native touch activates the Save control without mouse emulation", failures)
	var old_directory: String = app.get("_session_directory")
	app.call("_new_session")
	var previous: Dictionary = store.call("load_state")
	app.call("_check", app.get("_session_directory") != old_directory and previous.get("ok", false) and previous["state"]["radio_repaired"], "New session preserves the previous session checkpoint", failures)
	player.call("place_at", Vector3(0.0, 0.05, -1.55))
	await app.get_tree().physics_frame
	await app.get_tree().process_frame
	var interact_at := Vector2(size_value.x - 106.0, size_value.y - 80.0)
	_touch(4, interact_at, true)
	_touch(4, interact_at, false)
	var state: Dictionary = app.get("_state")
	app.call("_check", state["radio_repaired"] and state["interaction_count"] == 1, "Native touch Interact performs the nearby repair", failures)
	hud.call("set_touch_enabled", OS.has_feature("android") or "--touch-controls" in OS.get_cmdline_user_args())

static func _touch(index: int, position_value: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position_value
	event.pressed = pressed
	(Engine.get_main_loop() as SceneTree).root.push_input(event, true)

static func _drag(index: int, position_value: Vector2, relative_value: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position_value
	event.relative = relative_value
	(Engine.get_main_loop() as SceneTree).root.push_input(event, true)
