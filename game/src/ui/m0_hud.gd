extends CanvasLayer
## A small responsive validation HUD. Native touch buttons work without mouse emulation.

signal interact_requested
signal save_requested
signal load_requested
signal new_session_requested
signal pause_requested
signal quit_requested
signal exit_without_saving_requested
signal movement_changed(value: Vector2)
signal look_dragged(value: Vector2)
signal running_changed(value: bool)
signal crouching_changed(value: bool)
signal hop_requested
signal companion_requested

const TouchScript := preload("res://src/ui/m0_touch_controls.gd")

var _root: Control
var _objective: Label
var _status: Label
var _context: Label
var _context_panel: PanelContainer
var _pause_layer: Control
var _pause_box: PanelContainer
var _resume_button: Button
var _footer: Label
var _pause_status: Label
var _touch: TouchScript
var _buttons: Array[Button] = []
var _button_touches: Dictionary = {}
var _paused: bool = false
var _touch_enabled: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Interface"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.theme = _make_theme()
	_build_header()
	_build_objective()
	_build_context()
	_build_pause()
	_touch = TouchScript.new()
	_root.add_child(_touch)
	_touch.movement_changed.connect(func(value: Vector2) -> void: movement_changed.emit(value))
	_touch.look_dragged.connect(func(value: Vector2) -> void: look_dragged.emit(value))
	_touch.running_changed.connect(func(value: bool) -> void: running_changed.emit(value))
	_touch.crouching_changed.connect(func(value: bool) -> void: crouching_changed.emit(value))
	_touch.hop_requested.connect(func() -> void: hop_requested.emit())
	_touch.companion_requested.connect(func() -> void: companion_requested.emit())
	_touch.interaction_requested.connect(func() -> void: interact_requested.emit())
	_root.resized.connect(_layout)
	_layout()
	set_touch_enabled(OS.has_feature("android") or "--touch-controls" in OS.get_cmdline_user_args())

func set_objective(repaired: bool) -> void:
	_objective.text = "A SMALL REPAIR\nRestore the radio at the courtyard workbench." if not repaired else "A CLEAR SIGNAL\nRadio restored. Save, move away, then load to check your progress."

func set_status(message: String, is_error: bool = false) -> void:
	_status.text = message
	_status.add_theme_color_override("font_color", Color("ffbdab") if is_error else Color("d9e7df"))
	if _pause_status != null:
		_pause_status.text = message
		_pause_status.add_theme_color_override("font_color", Color("ffbdab") if is_error else Color("d9e7df"))

func set_context(near_radio: bool, repaired: bool) -> void:
	_context_panel.visible = near_radio
	_context.text = "Radio repaired · one completed action" if repaired else "Restore the radio\nE / controller A / Interact"
	_touch.set_interaction(near_radio and not repaired, repaired)

func set_paused(value: bool) -> void:
	_paused = value
	_pause_layer.visible = value
	_touch.set_active(not value)
	clear_held_input()
	if value:
		_resume_button.grab_focus()
	else:
		_root.get_viewport().gui_release_focus()

func set_touch_enabled(value: bool) -> void:
	_touch_enabled = value
	_touch.visible = value
	_footer.text = "Playable scale proxy · shared Windows / Android scene" if value else "WASD move  ·  Shift run  ·  C crouch  ·  Space hop  ·  G orders  ·  H help  ·  Right-drag / arrows look  ·  E repair  ·  F5 save  ·  F9 load  ·  Esc pause"
	_layout()

func clear_held_input() -> void:
	_button_touches.clear()
	if _touch != null:
		_touch.clear_held_input()

func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if not _touch_enabled:
		set_touch_enabled(true)
	if event.pressed and not event.canceled:
		for button: Button in _buttons:
			if _paused and not _pause_layer.is_ancestor_of(button):
				continue
			if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(event.position):
				_button_touches[event.index] = button
				get_viewport().set_input_as_handled()
				return
	elif _button_touches.has(event.index):
		var button: Button = _button_touches[event.index]
		_button_touches.erase(event.index)
		if not event.canceled and is_instance_valid(button) and button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
			button.pressed.emit()
		get_viewport().set_input_as_handled()
	elif _paused:
		get_viewport().set_input_as_handled()

func _build_header() -> void:
	var panel := _panel("Header", Color(0.06, 0.12, 0.14, 0.9))
	_root.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 24.0
	panel.offset_top = 20.0
	panel.offset_right = -24.0
	panel.offset_bottom = 108.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(names)
	var title := Label.new()
	title.text = "AFTER THE SIRENS"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("f3e7c8"))
	names.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "M0 validation courtyard  ·  playable scale proxy"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color("a9c1ba"))
	names.add_child(subtitle)
	row.add_child(_button("Save", func() -> void: save_requested.emit(), 78.0))
	row.add_child(_button("Load", func() -> void: load_requested.emit(), 78.0))
	row.add_child(_button("New session", func() -> void: new_session_requested.emit(), 130.0))
	row.add_child(_button("Pause", func() -> void: pause_requested.emit(), 86.0))

func _build_objective() -> void:
	var panel := _panel("Objective", Color(0.07, 0.14, 0.15, 0.82))
	panel.position = Vector2(24.0, 126.0)
	panel.size = Vector2(434.0, 96.0)
	_root.add_child(panel)
	_objective = Label.new()
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.custom_minimum_size = Vector2(396.0, 60.0)
	_objective.add_theme_font_size_override("font_size", 18)
	panel.add_child(_objective)
	var status_panel := _panel("Status", Color(0.07, 0.14, 0.15, 0.65))
	status_panel.position = Vector2(24.0, 236.0)
	status_panel.size = Vector2(434.0, 64.0)
	_root.add_child(status_panel)
	_status = Label.new()
	_status.custom_minimum_size = Vector2(396.0, 32.0)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 15)
	status_panel.add_child(_status)

func _build_context() -> void:
	_context_panel = _panel("Context", Color(0.08, 0.17, 0.17, 0.93))
	_root.add_child(_context_panel)
	_context_panel.visible = false
	_context = Label.new()
	_context.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_context.add_theme_font_size_override("font_size", 18)
	_context_panel.add_child(_context)
	_footer = Label.new()
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_size_override("font_size", 14)
	_footer.add_theme_color_override("font_color", Color("f0e8d6"))
	_footer.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_footer.add_theme_constant_override("shadow_offset_x", 1)
	_footer.add_theme_constant_override("shadow_offset_y", 2)
	_root.add_child(_footer)

func _build_pause() -> void:
	_pause_layer = Control.new()
	_pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.visible = false
	_root.add_child(_pause_layer)
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.025, 0.065, 0.075, 0.8)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dimmer)
	_pause_box = _panel("PauseMenu", Color("142c30"))
	_pause_layer.add_child(_pause_box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_pause_box.add_child(column)
	var title := Label.new()
	title.text = "Take a moment"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	_pause_status = Label.new()
	_pause_status.text = "The courtyard is paused."
	_pause_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_status.custom_minimum_size = Vector2(460.0, 54.0)
	_pause_status.add_theme_font_size_override("font_size", 15)
	column.add_child(_pause_status)
	_resume_button = _button("Resume", func() -> void: pause_requested.emit())
	column.add_child(_resume_button)
	var saves := HBoxContainer.new()
	saves.add_theme_constant_override("separation", 12)
	column.add_child(saves)
	for button: Button in [_button("Save", func() -> void: save_requested.emit()), _button("Load", func() -> void: load_requested.emit())]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		saves.add_child(button)
	column.add_child(_button("Start a separate new session", func() -> void: new_session_requested.emit()))
	var exits := HBoxContainer.new()
	exits.add_theme_constant_override("separation", 12)
	column.add_child(exits)
	for button: Button in [_button("Save and exit", func() -> void: quit_requested.emit()), _button("Exit without saving", func() -> void: exit_without_saving_requested.emit())]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		exits.add_child(button)
	var preserved := Label.new()
	preserved.text = "New sessions keep earlier save files.\nM0 validates a small courtyard, not the full campaign."
	preserved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preserved.add_theme_font_size_override("font_size", 14)
	preserved.add_theme_color_override("font_color", Color("acc2ba"))
	column.add_child(preserved)

func _layout() -> void:
	if _root == null or _context_panel == null or _pause_box == null:
		return
	var viewport_size := _root.get_viewport_rect().size
	_context_panel.position = Vector2(viewport_size.x * 0.5 - 210.0, viewport_size.y - (206.0 if _touch_enabled else 126.0))
	_context_panel.size = Vector2(420.0, 74.0)
	_footer.position = Vector2(16.0, viewport_size.y - 34.0)
	_footer.size = Vector2(viewport_size.x - 32.0, 24.0)
	_pause_box.position = viewport_size * 0.5 - Vector2(260.0, 236.0)
	_pause_box.size = Vector2(520.0, 472.0)

func _button(text_value: String, callback: Callable, min_width: float = 0.0) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(min_width, 46.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(callback)
	_buttons.append(button)
	return button

func _panel(label: String, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = label
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(14)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("294347")
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("3c5c5a")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("597369")
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.set_corner_radius_all(10)
	focus.set_border_width_all(2)
	focus.border_color = Color("edcf91")
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", focus)
	theme.set_color("font_color", "Button", Color("f1eddf"))
	theme.set_color("font_color", "Label", Color("f1eddf"))
	return theme
