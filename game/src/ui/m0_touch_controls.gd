extends Control
## Multi-touch input is handled directly; no mouse-hover emulation is required.

signal movement_changed(value: Vector2)
signal look_dragged(value: Vector2)
signal running_changed(value: bool)
signal crouching_changed(value: bool)
signal hop_requested
signal companion_requested
signal interaction_requested

var active: bool = true
var interaction_available: bool = false
var interaction_finished: bool = false
var _move_pointer: int = -1
var _look_pointer: int = -1
var _run_pointer: int = -1
var _interact_pointer: int = -1
var _origin := Vector2.ZERO
var _movement := Vector2.ZERO
var _running: bool = false
var _crouching: bool = false
var _crouch_pointer: int = -1
var _hop_pointer: int = -1
var _companion_pointer: int = -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func set_active(value: bool) -> void:
	active = value
	if not active:
		clear_held_input()
	queue_redraw()

func set_interaction(available: bool, finished: bool) -> void:
	interaction_available = available
	interaction_finished = finished
	queue_redraw()

func clear_held_input() -> void:
	_move_pointer = -1
	_look_pointer = -1
	_run_pointer = -1
	_crouch_pointer = -1
	_hop_pointer = -1
	_companion_pointer = -1
	_interact_pointer = -1
	_movement = Vector2.ZERO
	_running = false
	_crouching = false
	crouching_changed.emit(false)
	movement_changed.emit(Vector2.ZERO)
	running_changed.emit(false)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not active:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		if event.index == _move_pointer:
			_movement = ((event.position - _origin) / 62.0).limit_length()
			movement_changed.emit(_movement)
		elif event.index == _look_pointer:
			look_dragged.emit(event.relative)
		elif event.index == _run_pointer:
			_running = _run_rect().has_point(event.position)
			running_changed.emit(_running)
		else:
			return
		get_viewport().set_input_as_handled()
		queue_redraw()

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed and not event.canceled:
		if _companion_rect().has_point(event.position) and _companion_pointer < 0:
			_companion_pointer = event.index
		elif _hop_rect().has_point(event.position) and _hop_pointer < 0:
			_hop_pointer = event.index
		elif _crouch_rect().has_point(event.position) and _crouch_pointer < 0:
			_crouch_pointer = event.index
			_crouching = true
			crouching_changed.emit(true)
		elif _interact_rect().has_point(event.position) and _interact_pointer < 0:
			_interact_pointer = event.index
		elif _run_rect().has_point(event.position) and _run_pointer < 0:
			_run_pointer = event.index
			_running = true
			running_changed.emit(true)
		elif event.position.x < size.x * 0.42 and event.position.y > size.y * 0.5 and _move_pointer < 0:
			_move_pointer = event.index
			_origin = event.position.clamp(Vector2(70.0, size.y * 0.5 + 30.0), Vector2(size.x * 0.42 - 70.0, size.y - 70.0))
			_movement = Vector2.ZERO
			movement_changed.emit(_movement)
		elif event.position.x > size.x * 0.43 and event.position.y > 120.0 and _look_pointer < 0:
			_look_pointer = event.index
		else:
			return
	else:
		if event.index == _move_pointer:
			_move_pointer = -1
			_movement = Vector2.ZERO
			movement_changed.emit(_movement)
		elif event.index == _look_pointer:
			_look_pointer = -1
		elif event.index == _run_pointer:
			_run_pointer = -1
			_running = false
			running_changed.emit(false)
		elif event.index == _companion_pointer:
			_companion_pointer = -1
			if not event.canceled and _companion_rect().has_point(event.position):
				companion_requested.emit()
		elif event.index == _hop_pointer:
			_hop_pointer = -1
			if not event.canceled and _hop_rect().has_point(event.position):
				hop_requested.emit()
		elif event.index == _crouch_pointer:
			_crouch_pointer = -1
			_crouching = false
			crouching_changed.emit(false)
		elif event.index == _interact_pointer:
			_interact_pointer = -1
			if not event.canceled and interaction_available and _interact_rect().has_point(event.position):
				interaction_requested.emit()
		else:
			return
	get_viewport().set_input_as_handled()
	queue_redraw()

func _draw() -> void:
	if not active:
		return
	var base := _origin if _move_pointer >= 0 else Vector2(118.0, size.y - 116.0)
	draw_circle(base, 65.0, Color(0.06, 0.12, 0.14, 0.46))
	draw_arc(base, 65.0, 0.0, TAU, 64, Color(0.9, 0.94, 0.9, 0.45), 2.0, true)
	draw_circle(base + _movement * 44.0, 25.0, Color(0.94, 0.92, 0.84, 0.75))
	_text("MOVE", base + Vector2(-22.0, 91.0), 14, Color("213b3a"))
	_button(_run_rect(), "RUN", _running, true)
	_button(_crouch_rect(), "CROUCH", _crouching, true)
	_button(_hop_rect(), "HOP", _hop_pointer >= 0, true)
	_button(_companion_rect(), "WAIT/FOLLOW", _companion_pointer >= 0, true)
	var interaction_text := "REPAIRED" if interaction_finished else "INTERACT"
	_button(_interact_rect(), interaction_text, _interact_pointer >= 0, interaction_available)
	_text("DRAG TO LOOK", Vector2(size.x - 244.0, size.y - 144.0), 14, Color("213b3a"))

func _button(rect: Rect2, text_value: String, pressed: bool, available: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("d5e2cc") if pressed and available else Color(0.06, 0.13, 0.15, 0.76)
	box.border_color = Color("e0d6ad") if available else Color(0.8, 0.85, 0.8, 0.3)
	box.set_border_width_all(2)
	box.set_corner_radius_all(16)
	draw_style_box(box, rect)
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18)
	var color := Color("213b3a") if pressed and available else Color("f0ebdd")
	if not available:
		color.a = 0.55
	_text(text_value, rect.get_center() + Vector2(-text_size.x * 0.5, 6.0), 18, color)

func _text(value: String, at: Vector2, size_value: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_value, color)

func _run_rect() -> Rect2:
	return Rect2(size.x - 328.0, size.y - 100.0, 120.0, 56.0)

func _companion_rect() -> Rect2:
	return Rect2(size.x - 468.0, size.y - 165.0, 120.0, 56.0)

func _hop_rect() -> Rect2:
	return Rect2(size.x - 468.0, size.y - 100.0, 120.0, 56.0)

func _crouch_rect() -> Rect2:
	return Rect2(size.x - 328.0, size.y - 165.0, 120.0, 56.0)

func _interact_rect() -> Rect2:
	return Rect2(size.x - 188.0, size.y - 116.0, 164.0, 72.0)

