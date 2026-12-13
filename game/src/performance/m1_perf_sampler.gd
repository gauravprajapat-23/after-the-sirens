extends Node
## Opt-in, local-only ATS-M1-07 sampling. No network, telemetry or save slot edits.
signal finished(report: Dictionary)
const INTERVAL: float = 0.5
const MAX_SAMPLES: int = 120
const EXTENDED_SAMPLES: int = 1800  # 15 minutes, 0.5 second buckets
var _elapsed: float = 0.0
var _samples: Array[float] = []
var _frame_intervals: Array[float] = []
var _worst_interval_ms: float = 0.0
var _memory_max: float = 0.0
var _active: bool = false
var _label: String = "unset"
var _limit: int = MAX_SAMPLES
var _samples_above_33ms: int = 0

func begin(label: String = "m1_representative", extended: bool = false) -> void:
	_label = label.substr(0, 64)
	_limit = EXTENDED_SAMPLES if extended else MAX_SAMPLES
	_samples_above_33ms = 0
	_elapsed = 0.0
	_samples.clear()
	_frame_intervals.clear()
	_worst_interval_ms = 0.0
	_memory_max = 0.0
	_active = true

func running() -> bool:
	return _active

func _process(delta: float) -> void:
	if not _active or get_tree().paused:
		return
	# Delta is the observed wall-clock frame interval while the scene is
	# running, distinct from the CPU processing cost reported by Godot.
	var frame_ms: float = maxf(delta, 0.0) * 1000.0
	if not is_finite(frame_ms):
		return
	_worst_interval_ms = maxf(_worst_interval_ms, frame_ms)
	_elapsed += maxf(delta, 0.0)
	if _elapsed < INTERVAL:
		return
	_elapsed -= INTERVAL
	var process_ms: float = float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
	var physics_ms: float = float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_samples.append(maxf(process_ms, physics_ms))
	_frame_intervals.append(_worst_interval_ms)
	if _worst_interval_ms > 33.3:
		_samples_above_33ms += 1
	_worst_interval_ms = 0.0
	_memory_max = maxf(_memory_max, float(Performance.get_monitor(Performance.MEMORY_STATIC)))
	if _samples.size() >= _limit:
		_active = false
		finished.emit(report())

func report() -> Dictionary:
	var values: Array[float] = _samples.duplicate()
	values.sort()
	var intervals: Array[float] = _frame_intervals.duplicate()
	intervals.sort()
	return {
		"label": _label,
		"sample_count": values.size(),
		"target_sample_count": _limit,
		"duration_unpaused_seconds": float(values.size()) * INTERVAL,
		"buckets_with_frame_over_33ms": _samples_above_33ms,
		"process_physics_max_ms": values[-1] if not values.is_empty() else 0.0,
		"process_physics_p95_ms": percentile(values, 0.95),
		"worst_frame_interval_max_ms": intervals[-1] if not intervals.is_empty() else 0.0,
		"worst_frame_interval_p95_ms": percentile(intervals, 0.95),
		"max_static_memory_mib": _memory_max / 1048576.0,
		"platform": OS.get_name(),
		"engine": Engine.get_version_info().get("string", "unknown"),
		"device_gpu": RenderingServer.get_video_adapter_name(),
		"scope": "0.5s interval peaks of observed frame deltas and CPU process/physics monitor; not GPU render time or thermal sensor",
	}

static func percentile(sorted_values: Array[float], fraction: float) -> float:
	if sorted_values.is_empty():
		return 0.0
	var index: int = clampi(ceili(fraction * sorted_values.size()) - 1, 0, sorted_values.size() - 1)
	return sorted_values[index]

func write_report(destination: String = "user://m1_performance_report.json") -> bool:
	if _active or _samples.size() != _limit:
		return false
	# Keep output fixed under writable user://; never use checkpoint directories.
	if destination != "user://m1_performance_report.json" and destination != "user://m1_performance_extended.json":
		return false
	var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(report(), "  "))
	file.flush()
	file.close()
	return true
