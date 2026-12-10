extends RefCounted
## Stable, deterministic prototype waypoint graph. Not a baked navmesh.
## Route endpoints are authored in the M1 courtyard coordinate system.
const SAFE_ROUTE: String = "courtyard_west_shelter"
const EAST_ROUTE: String = "courtyard_east_passage"
const ROUTES := {
	"courtyard_west_shelter": [
		Vector3(0.0, 0.05, 4.0),
		Vector3(-3.25, 0.05, 2.5),
		Vector3(-4.7, 0.05, 0.0),
	],
	"courtyard_east_passage": [
		Vector3(0.0, 0.05, 4.0),
		Vector3(3.5, 0.05, 1.5),
		Vector3(5.3, 0.05, -2.0),
		Vector3(5.3, 0.05, -4.6),
	],
}

static func routes_for_phase(phase: String) -> Dictionary:
	match phase:
		"ordinary":
			return {SAFE_ROUTE: ROUTES[SAFE_ROUTE].duplicate(), EAST_ROUTE: ROUTES[EAST_ROUTE].duplicate()}
		"disrupted", "aftermath":
			return {SAFE_ROUTE: ROUTES[SAFE_ROUTE].duplicate()}
		_:
			return {}

static func path_points(points: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for item: Variant in points:
		if not item is Vector3 or not (item as Vector3).is_finite():
			return PackedVector3Array()
		result.append(item)
	return result

static func can_use(phase: String, route_id: String) -> bool:
	return routes_for_phase(phase).has(route_id)

static func closest_safe_anchor(location: Vector3, phase: String) -> Vector3:
	# A conservative fallback for phase changes. Scene physics still checks support.
	var route: Dictionary = routes_for_phase(phase)
	if not location.is_finite() or not route.has(SAFE_ROUTE):
		return Vector3(0.0, 0.05, 4.0)
	var candidates: PackedVector3Array = path_points(route[SAFE_ROUTE])
	var best := candidates[0]
	var best_distance := INF
	for at: Vector3 in candidates:
		var distance: float = location.distance_squared_to(at)
		if distance < best_distance:
			best = at
			best_distance = distance
	return best

## Footprint for primary damaged obstruction (shared by GLB and collider).
const RUBBLE_CENTER := Vector3(5.25, 0.325, -3.12)
const RUBBLE_SIZE := Vector3(1.55, 0.65, 0.75)

static func position_blocked(location: Vector3, phase: String, body_radius: float = 0.28) -> bool:
	if not location.is_finite() or not is_finite(body_radius) or body_radius < 0.0:
		return true
	if phase == "ordinary":
		return false
	if phase != "disrupted" and phase != "aftermath":
		return true
	# Conservative horizontal footprint: protects checkpoint recovery while
	# CollisionShape3D enable/disable is queued for the next physics flush.
	return absf(location.x - RUBBLE_CENTER.x) <= RUBBLE_SIZE.x * 0.5 + body_radius and absf(location.z - RUBBLE_CENTER.z) <= RUBBLE_SIZE.z * 0.5 + body_radius
