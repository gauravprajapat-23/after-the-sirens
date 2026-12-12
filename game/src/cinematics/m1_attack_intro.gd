extends CanvasLayer
## ATS-M1-05: deterministic short authored visual sequence, no story authority.
## Completion and skip emit the same signal. Main controller commits state.
signal completed
signal skip_requested
const DURATION := 9.0
var _elapsed: float = 0.0
var _running: bool = false
var _completion_emitted: bool = false
var _panel: ColorRect
var _subtitle: Label
var _skip: Button
var _stage: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	var backdrop := Control.new()
	backdrop.name = "CinematicOverlay"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	_panel = ColorRect.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.color = Color(0.04, 0.06, 0.10, 0.88)
	backdrop.add_child(_panel)
	_stage = Label.new()
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -330
	_stage.offset_right = 330
	_stage.offset_top = -85
	_stage.offset_bottom = -12
	_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_theme_font_size_override("font_size", 33)
	backdrop.add_child(_stage)
	_subtitle = Label.new()
	_subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_left = 32
	_subtitle.offset_right = -32
	_subtitle.offset_top = -126
	_subtitle.offset_bottom = -62
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_font_size_override("font_size", 23)
	backdrop.add_child(_subtitle)
	_skip = Button.new()
	_skip.text = "SKIP  /  SPACE"
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -210
	_skip.offset_right = -24
	_skip.offset_top = 28
	_skip.offset_bottom = 82
	_skip.pressed.connect(func() -> void: skip_requested.emit())
	backdrop.add_child(_skip)
	visible = false

func start() -> void:
	_elapsed = 0.0
	_completion_emitted = false
	_running = true
	visible = true
	_update_frames()

func stop() -> void:
	_running = false
	_completion_emitted = false
	visible = false

func is_running() -> bool:
	return _running

func _process(delta: float) -> void:
	if not _running or get_tree().paused:
		return
	_elapsed += delta
	_update_frames()
	if _elapsed >= DURATION and not _completion_emitted:
		_completion_emitted = true
		completed.emit()

func _update_frames() -> void:
	# Original visual treatment: camera-free, low-cost fade and title cards.
	if _elapsed < 2.5:
		_stage.text = "NERAL  -  ORDINARY MORNING"
		_subtitle.text = "Ayan: The radio finally works."
	elif _elapsed < 5.5:
		_stage.text = "THE SKY CHANGES"
		_subtitle.text = "[Distant sirens] Something is coming."
	else:
		_stage.text = "AFTER THE SIRENS"
		_subtitle.text = "Find shelter. Keep moving."
	var pulse: float = clampf((_elapsed - 2.5) / 3.0, 0.0, 1.0)
	_panel.color = Color(0.05 + 0.25 * pulse, 0.05, 0.08, 0.91)
