extends RefCounted
## Platform-independent locomotion tuning. It owns no scene or saved campaign state.
const WALK_SPEED: float = 2.6
const RUN_SPEED: float = 4.5
const CROUCH_SPEED: float = 1.35
const HOP_SPEED: float = 3.35 # ~0.57 m maximum rise at standard 9.8 m/s² gravity
const ACCELERATION: float = 12.0
const CROUCH_HEIGHT: float = 1.15
const STANDING_HEIGHT: float = 1.75

static func speed_for(running: bool, crouched: bool) -> float:
	if crouched:
		return CROUCH_SPEED
	return RUN_SPEED if running else WALK_SPEED

static func planar_direction(raw: Vector2, camera_yaw: float) -> Vector3:
	var normalized := raw.limit_length()
	return Basis(Vector3.UP, camera_yaw) * Vector3(normalized.x, 0.0, normalized.y)

static func approach_velocity(current: Vector3, direction: Vector3, running: bool, crouched: bool, delta: float) -> Vector3:
	var target := direction * speed_for(running, crouched)
	var step := maxf(delta, 0.0) * ACCELERATION
	return Vector3(move_toward(current.x, target.x, step), current.y, move_toward(current.z, target.z, step))
