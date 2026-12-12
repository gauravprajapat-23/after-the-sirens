extends RefCounted
## Named actions shared by keyboard, controller, and native touch adapters.

static func install() -> void:
	_key("m0_left", KEY_A)
	_key("m0_right", KEY_D)
	_key("m0_forward", KEY_W)
	_key("m0_back", KEY_S)
	_key("m0_run", KEY_SHIFT)
	_key("m0_crouch", KEY_C)
	_key("m1_hop", KEY_SPACE)
	_key("m1_companion", KEY_G)
	_key("m1_companion_help", KEY_H)
	_key("m1_cinematic_start", KEY_F7)
	_key("m1_cinematic_skip", KEY_SPACE)
	_key("m0_look_left", KEY_LEFT)
	_key("m0_look_right", KEY_RIGHT)
	_key("m0_look_up", KEY_UP)
	_key("m0_look_down", KEY_DOWN)
	_key("m0_interact", KEY_E)
	_key("m0_save", KEY_F5)
	_key("m0_load", KEY_F9)
	_key("m1_chapter_start", KEY_F8)
	_key("m1_advance_phase", KEY_F6)
	_key("m0_pause", KEY_ESCAPE)
	_axis("m0_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("m0_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("m0_forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("m0_back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("m0_look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("m0_look_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("m0_look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("m0_look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_button("m0_interact", JOY_BUTTON_A)
	_button("m0_run", JOY_BUTTON_LEFT_SHOULDER)
	_button("m0_crouch", JOY_BUTTON_B)
	_button("m1_hop", JOY_BUTTON_Y)
	_button("m1_companion", JOY_BUTTON_X)
	_button("m0_pause", JOY_BUTTON_START)
	_button("m1_cinematic_skip", JOY_BUTTON_A)

static func clear_held_actions() -> void:
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("m0_") or String(action).begins_with("m1_"):
			Input.action_release(action)

static func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)

static func _key(action: String, key: Key) -> void:
	_ensure(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)

static func _axis(action: String, axis: JoyAxis, value: float) -> void:
	_ensure(action)
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)

static func _button(action: String, button: JoyButton) -> void:
	_ensure(action)
	var event := InputEventJoypadButton.new()
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)

