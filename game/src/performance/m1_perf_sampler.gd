extends Node
## Opt-in, local-only ATS-M1-07 sampling. No network, telemetry or save slot edits.
signal finished(report: Dictionary)
const INTERVAL: float = 0.5
const MAX_SAMPLES: int = 120
var _elapsed: float = 0.0
var _samples: Array[float] = []
var _memory_max: float = 0.0
var _active: bool = false
var _label: String = "unset"

func begin(label: String = "m1_representative") -> void:
	_label = label.substr(0, 64)
	_elapsed = 0.0
	_samples.clear()
	_memory_max = 0.0
	_active = true

func running() -> bool:
	return _active

func _process(delta: float) -> void:
	if not _active or get_tree().paused:
		return
	_elapsed += maxf(delta, 0.0)
	if _elapsed < INTERVAL:
		return
	_elapsed -= INTERVAL
	var frame_ms: float = float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
	var physics_ms: float = float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_samples.append(maxf(frame_ms, physics_ms))
	_memory_max = maxf(_memory_max, float(Performance.get_monitor(Performance.MEMORY_STATIC)))
	if _samples.size() >= MAX_SAMPLES:
		_active = false
		finished.emit(report())

func report() -> Dictionary:
	var values: Array[float] = _samples.duplicate()
	values.sort()
	return {
		"label": _label,
		"sample_count": values.size(),
		"process_physics_max_ms": values[-1] if not values.is_empty() else 0.0,
		"process_physics_p95_ms": percentile(values, 0.95),
		"max_static_memory_mib": _memory_max / 1048576.0,
		"platform": OS.get_name(),
		"engine": Engine.get_version_info().get("string", "unknown"),
		"device_gpu": RenderingServer.get_video_adapter_name(),
		"scope": "main-thread process/physics CPU monitor, not complete GPU frame time or thermal sensor",
	}

static func percentile(sorted_values: Array[float], fraction: float) -> float:
	if sorted_values.is_empty():
		return 0.0
	var index: int = clampi(ceili(fraction * sorted_values.size()) - 1, 0, sorted_values.size() - 1)
	return sorted_values[index]

func write_report(destination: String = "user://m1_performance_report.json") -> bool:
	if _active or _samples.is_empty():
		return false
	# Keep output fixed under writable user://; never use checkpoint directories.
	if destination != "user://m1_performance_report.json":
		return false
	var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(report(), "  "))
	file.flush()
	file.close()
	return true
