extends RefCounted
## Read-only, deterministic selection. Domain events remain the only state writers.

static func select_nearest(origin: Vector3, candidates: Array) -> Dictionary:
	if not origin.is_finite():
		return {}
	var selected: Dictionary = {}
	var closest: float = INF
	for item: Variant in candidates:
		if not item is Dictionary:
			continue
		var target: Dictionary = item
		var id_value: Variant = target.get("id", "")
		var position_value: Variant = target.get("position", null)
		var range_value: Variant = target.get("range", null)
		if not id_value is String or (id_value as String).is_empty() or not position_value is Vector3:
			continue
		if not bool(target.get("enabled", true)) or not (position_value as Vector3).is_finite():
			continue
		if not (range_value is float or range_value is int):
			continue
		var reach: float = float(range_value)
		if not is_finite(reach) or reach <= 0.0 or reach > 30.0:
			continue
		var p: Vector3 = position_value
		var distance: float = Vector2(origin.x, origin.z).distance_to(Vector2(p.x, p.z))
		if distance > reach:
			continue
		if distance + 0.0001 < closest or (absf(distance - closest) <= 0.0001 and (selected.is_empty() or str(id_value) < str(selected["id"]))):
			closest = distance
			selected = target
	return selected.duplicate(true)

static func target_id(selected: Dictionary) -> String:
	return str(selected.get("id", ""))
