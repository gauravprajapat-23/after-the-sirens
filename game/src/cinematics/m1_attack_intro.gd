extends CanvasLayer
## ATS-M1-05 authored camera / safe overlay. All irreversible state belongs to M0State.
## No timers use device wall-clock; pause, skip, and platform interruption are explicit.
signal completed
signal skip_requested
signal pause_requested
const DURATION: float = 9.0
const SHOTS := [
	{"at": 0.0, "from": Vector3(-3.8, 2.0, 2.6), "to": Vector3(0.0, 1.8, -3.8), "title": "NERAL - ORDINARY MORNING", "subtitle": "Ayan: The radio finally works."},
	{"at": 2.5, "from": Vector3(3.8, 4.1, 3.4), "to": Vector3(0.0, 5.5, -5.0), "title": "THE SKY CHANGES", "subtitle": "[Distant sirens] Something is coming."},
	{"at": 5.5, "from": Vector3(-4.4, 2.6, 0.8), "to": Vector3(5.0, 1.3, -3.2), "title": "AFTER THE SIRENS", "subtitle": "Find shelter. Keep moving."},
]
var _elapsed: float = 0.0
var _running: bool = false
var _completion_emitted: bool = false
var _reduced_effects: bool = true
var _large_subtitles: bool = true
var _backdrop: Control
var _toolbar: HFlowContainer
var _impact_band: ColorRect
var _dust_band: ColorRect
var _panel: ColorRect
var _subtitle: Label
var _skip: Button
var _stage: Label
var _pause_button: Button
var _resume_button: Button
var _settings_button: Button
var _size_button: Button
var _save_notice: Label
var _retry_button: Button
var _camera: Camera3D
var _player_camera: Camera3D
var _world_root: Node3D

func configure(world_root: Node3D, player_camera: Camera3D) -> void:
	_world_root = world_root
	_player_camera = player_camera
	if _camera != null:
		return
	if _world_root == null:
		return
	_camera = Camera3D.new()
	_camera.name = "M1_AuthoringCinematicCamera"
	_camera.fov = 60.0
	_camera.near = 0.12
	_world_root.add_child(_camera)
	_camera.current = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	_backdrop = Control.new()
	_backdrop.name = "CinematicOverlay"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)
	_panel = ColorRect.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.color = Color(0.04, 0.06, 0.10, 0.92)
	_backdrop.add_child(_panel)
	# Original non-strobing impact: two bounded bands rather than particles.
	_impact_band = ColorRect.new()
	_impact_band.name = "RestrainedImpactGlow"
	_impact_band.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(_impact_band)
	_dust_band = ColorRect.new()
	_dust_band.name = "DustHorizon"
	_dust_band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dust_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(_dust_band)
	_stage = Label.new()
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -340
	_stage.offset_right = 340
	_stage.offset_top = -100
	_stage.offset_bottom = -20
	_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stage.add_theme_font_size_override("font_size", 32)
	_backdrop.add_child(_stage)
	_subtitle = Label.new()
	_subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_left = 40
	_subtitle.offset_right = -40
	_subtitle.offset_top = -140
	_subtitle.offset_bottom = -64
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_color_override("font_color", Color(1.0, 0.98, 0.88))
	_subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	_backdrop.add_child(_subtitle)
	_save_notice = Label.new()
	_save_notice.name = "CheckpointFailureNotice"
	_save_notice.set_anchors_preset(Control.PRESET_CENTER)
	_save_notice.offset_left = -340
	_save_notice.offset_right = 340
	_save_notice.offset_top = 20
	_save_notice.offset_bottom = 120
	_save_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_notice.add_theme_color_override("font_color", Color(1.0, 0.8, 0.68))
	_save_notice.visible = false
	_backdrop.add_child(_save_notice)
	_toolbar = HFlowContainer.new()
	_toolbar.name = "CinematicResponsiveToolbar"
	_toolbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toolbar.offset_left = 16.0
	_toolbar.offset_right = -16.0
	_toolbar.offset_top = 14.0
	_toolbar.offset_bottom = 156.0
	_toolbar.add_theme_constant_override("h_separation", 8)
	_toolbar.add_theme_constant_override("v_separation", 8)
	_backdrop.add_child(_toolbar)
	_retry_button = _button("RETRY CHECKPOINT", Vector2.ZERO, Vector2.ZERO)
	_retry_button.name = "RetryCheckpointButton"
	_retry_button.pressed.connect(func() -> void:
		if _running and not get_tree().paused:
			skip_requested.emit()
	)
	_retry_button.visible = false
	_skip = _button("SKIP  /  SPACE", Vector2.ZERO, Vector2.ZERO)
	_skip.name = "CinematicSkipButton"
	_skip.pressed.connect(func() -> void:
		if _running and not get_tree().paused and not has_save_failure():
			skip_requested.emit()
	)
	_pause_button = _button("PAUSE", Vector2.ZERO, Vector2.ZERO)
	_pause_button.pressed.connect(func() -> void:
		if _running and not get_tree().paused:
			pause_requested.emit()
	)
	_resume_button = _button("RESUME", Vector2.ZERO, Vector2.ZERO)
	_resume_button.pressed.connect(func() -> void:
		if _running and get_tree().paused:
			pause_requested.emit()
	)
	_settings_button = _button("REDUCED FX: ON", Vector2.ZERO, Vector2.ZERO)
	_settings_button.pressed.connect(func() -> void: set_reduced_effects(not _reduced_effects))
	_size_button = _button("LARGE SUBTITLES: ON", Vector2.ZERO, Vector2.ZERO)
	_size_button.pressed.connect(func() -> void: set_large_subtitles(not _large_subtitles))
	set_reduced_effects(true)
	set_large_subtitles(true)
	visible = false

func _button(text_value: String, _top_left: Vector2, _bottom_right: Vector2, _right_anchor: bool = true) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(150.0, 52.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.focus_mode = Control.FOCUS_ALL
	_toolbar.add_child(button)
	return button

func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	if _settings_button != null:
		_settings_button.text = "REDUCED FX: ON" if enabled else "REDUCED FX: OFF"
	_update_frames()

func reduced_effects() -> bool:
	return _reduced_effects

func set_large_subtitles(enabled: bool) -> void:
	_large_subtitles = enabled
	if _subtitle != null:
		_subtitle.add_theme_font_size_override("font_size", 29 if enabled else 22)
	if _size_button != null:
		_size_button.text = "LARGE SUBTITLES: ON" if enabled else "LARGE SUBTITLES: OFF"

func large_subtitles() -> bool:
	return _large_subtitles

func start() -> void:
	_elapsed = 0.0
	_completion_emitted = false
	_running = true
	visible = true
	clear_save_failure()
	if _camera != null:
		_camera.make_current()
	set_paused(false)
	_update_frames()

func stop() -> void:
	_running = false
	_completion_emitted = false
	visible = false
	clear_save_failure()
	if _player_camera != null and is_instance_valid(_player_camera):
		_player_camera.make_current()

func set_paused(value: bool) -> void:
	if _pause_button != null:
		_pause_button.visible = not value
	if _resume_button != null:
		_resume_button.visible = value
	if _skip != null:
		_skip.disabled = value or has_save_failure()
	if _retry_button != null:
		_retry_button.disabled = value

func show_save_failure(message: String) -> void:
	# A failed final checkpoint must never release player control.
	_completion_emitted = true
	if _save_notice != null:
		_save_notice.text = message
		_save_notice.visible = true
	if _retry_button != null:
		_retry_button.visible = true
		_retry_button.disabled = get_tree().paused
	if _skip != null:
		_skip.visible = false
		_skip.disabled = true

func clear_save_failure() -> void:
	if _save_notice != null:
		_save_notice.visible = false
	if _retry_button != null:
		_retry_button.visible = false
	if _skip != null:
		_skip.visible = true
		_skip.disabled = get_tree().paused

func has_save_failure() -> bool:
	return _save_notice != null and _save_notice.visible

func is_running() -> bool:
	return _running

func elapsed() -> float:
	return _elapsed

func _input(event: InputEvent) -> void:
	if not _running or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("m0_pause"):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("m1_cinematic_skip"):
		if not get_tree().paused and not has_save_failure():
			skip_requested.emit()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _running or get_tree().paused or _completion_emitted:
		return
	_elapsed = minf(DURATION, _elapsed + delta)
	_update_frames()
	if _elapsed >= DURATION:
		_completion_emitted = true
		completed.emit()

## Deterministic values shared by visual updates and headless assertions.
static func shot_index(seconds: float) -> int:
	if not is_finite(seconds):
		return 0
	if seconds >= 5.5:
		return 2
	if seconds >= 2.5:
		return 1
	return 0

static func impact_strength(seconds: float, reduced: bool) -> float:
	if not is_finite(seconds) or seconds < 3.0 or seconds > 7.5:
		return 0.0
	var rise: float = clampf((seconds - 3.0) / 1.7, 0.0, 1.0)
	var fall: float = clampf((7.5 - seconds) / 2.8, 0.0, 1.0)
	return minf(rise, fall) * (0.11 if reduced else 0.23)

func _update_frames() -> void:
	if _stage == null:
		return
	var index: int = shot_index(_elapsed)
	var shot: Dictionary = SHOTS[index]
	_stage.text = str(shot["title"])
	_subtitle.text = str(shot["subtitle"])
	# Restricted intensity: no rapid white/red flashes, no full-screen strobe.
	var fade: float = clampf((_elapsed - float(shot["at"])) / 2.0, 0.0, 1.0)
	_panel.color = Color(0.045 + (0.07 if _reduced_effects else 0.15) * fade, 0.05, 0.075, 0.86 if _reduced_effects else 0.73)
	var impact: float = impact_strength(_elapsed, _reduced_effects)
	if _impact_band != null:
		_impact_band.color = Color(0.86, 0.51, 0.22, impact)
	if _dust_band != null:
		var lift: float = clampf((_elapsed - 4.0) / 3.0, 0.0, 1.0)
		_dust_band.offset_top = -210.0 * lift
		_dust_band.offset_bottom = 0.0
		_dust_band.color = Color(0.34, 0.28, 0.23, lift * (0.12 if _reduced_effects else 0.24))
	if _camera != null:
		var next_index: int = mini(index + 1, SHOTS.size() - 1)
		var next_shot: Dictionary = SHOTS[next_index]
		var span: float = maxf(float(next_shot["at"]) - float(shot["at"]), 0.1)
		var blend: float = clampf((_elapsed - float(shot["at"])) / span, 0.0, 1.0)
		if _reduced_effects:
			blend = 0.0
		_camera.position = (shot["from"] as Vector3).lerp(next_shot["from"], blend)
		_camera.look_at((shot["to"] as Vector3).lerp(next_shot["to"], blend), Vector3.UP)
