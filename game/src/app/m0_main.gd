extends Node3D
## Coordinates a playable M0 fixture. The save store is the only gameplay-state writer.

const StateModel := preload("res://src/domain/m0_state.gd")
const SaveStore := preload("res://src/persistence/m0_save_store.gd")
const InputSetup := preload("res://src/app/m0_input_map.gd")
const Sessions := preload("res://src/app/m0_session.gd")
const WorldScript := preload("res://src/app/m0_world.gd")
const PlayerScript := preload("res://src/player/m0_player.gd")
const CompanionScript := preload("res://src/companions/m1_companion.gd")
const CinematicScript := preload("res://src/cinematics/m1_attack_intro.gd")
const HudScript := preload("res://src/ui/m0_hud.gd")
const InputSmoke := preload("res://src/app/m0_input_smoke.gd")
const InteractionTargets := preload("res://src/interaction/m1_target_selector.gd")
const PerfSampler := preload("res://src/performance/m1_perf_sampler.gd")

var _state: Dictionary = {}
var _store: SaveStore
var _world: WorldScript
var _player: PlayerScript
var _companion: CompanionScript
var _cinematic: CinematicScript
var _hud: HudScript
var _session_directory: String
var _session_read_only: bool = false
var _selection_locked: bool = false
var _ready_complete: bool = false
var _backgrounded: bool = false
var _smoke_mode: bool = false
var _capture_path: String = ""
var _automation_mode: bool = false
var _startup_input_guard_ok: bool = true
var _perf_sampler: PerfSampler
var _profile_requested: bool = false
var _profile_extended: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	InputSetup.install()
	_read_arguments()
	_state = StateModel.fresh()
	var selection: Dictionary = {"ok": true, "recovered": false, "message": ""} if _automation_mode else Sessions.current_selection()
	_session_directory = Sessions.new_directory("automation") if _automation_mode else str(selection["directory"])
	_store = SaveStore.new(_session_directory)
	_world = WorldScript.new()
	_world.name = "BlenderValidationFixture"
	add_child(_world)
	_player = PlayerScript.new()
	add_child(_player)
	_player.place_at(_position_from_state(_state))
	_companion = CompanionScript.new()
	_companion.position = Vector3(-1.1, 0.05, 3.7)
	_companion.configure(_player, _world)
	add_child(_companion)
	_hud = HudScript.new()
	add_child(_hud)
	_cinematic = CinematicScript.new()
	add_child(_cinematic)
	_cinematic.configure(_world, _player.find_child("PlayerCamera", true, false) as Camera3D)
	_cinematic.completed.connect(_finish_attack_intro)
	_cinematic.skip_requested.connect(_finish_attack_intro)
	_cinematic.pause_requested.connect(func() -> void: _set_paused(not get_tree().paused))
	if _profile_requested:
		_perf_sampler = PerfSampler.new()
		_perf_sampler.name = "M1_PerformanceSampler"
		add_child(_perf_sampler)
		_perf_sampler.finished.connect(func(_report: Dictionary) -> void:
			var destination: String = "user://m1_performance_extended.json" if _profile_extended else "user://m1_performance_report.json"
			var ok: bool = _perf_sampler.write_report(destination)
			_hud.set_status("M1 performance report: " + destination if ok else "M1 performance report failed to write.", not ok)
		)
	Input.joy_connection_changed.connect(_on_controller_connection)
	if _smoke_mode:
		# A compatible checkpoint must survive UI input while bootstrap is still loading.
		var seeded: Dictionary = _store.save_state(StateModel.repair_radio(StateModel.fresh()))
		var initial_directory := _session_directory
		_hud.save_requested.emit()
		_hud.load_requested.emit()
		_hud.new_session_requested.emit()
		var after_early_input: Dictionary = _store.load_state()
		_startup_input_guard_ok = seeded.get("ok", false) and after_early_input.get("ok", false) and after_early_input["state"]["radio_repaired"] and after_early_input["generation"] == seeded["generation"] and _session_directory == initial_directory and not _state["radio_repaired"]
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not _automation_mode:
		if not selection["ok"]:
			_selection_locked = true
			_session_read_only = true
			_hud.set_status(selection["message"], true)
		else:
			var initial: Dictionary = _load_game()
			if not initial.get("ok", false) and initial.get("code", "") == "not_found":
				var chapter: Dictionary = _store.save_chapter_start(StateModel.fresh())
				if chapter.get("ok", false) or chapter.get("code", "") == "already_exists":
					_hud.set_status("Fresh session. Chapter-start recovery is protected.")
				else:
					_hud.set_status("Fresh session, but chapter-start recovery is unavailable: " + str(chapter.get("message", "")), true)
			elif initial.get("ok", false) and selection["recovered"]:
				_hud.set_status(selection["message"], true)
	else:
		_hud.set_status("Isolated validation session. Existing saves are untouched.")
	if not _world.imported_art or not _world.collision_manifest_loaded:
		_hud.set_status("Fixture import incomplete. This temporary floor is not the finished courtyard.", true)
	_update_presentation()
	_connect_interface()
	_clear_input()
	_ready_complete = true
	if _perf_sampler != null:
		_perf_sampler.begin("M1 art + cinematic + companion", _profile_extended)
	if _smoke_mode:
		_run_smoke.call_deferred()
	elif not _capture_path.is_empty():
		_capture_and_quit.call_deferred()

func _process(_delta: float) -> void:
	if _ready_complete:
		_hud.set_context(_radio_in_range(), bool(_state["radio_repaired"]))
		if _cinematic != null and _cinematic.is_running():
			var intensity: float = CinematicScript.impact_strength(_cinematic.elapsed(), _cinematic.reduced_effects())
			_world.set_cinematic_effect_intensity(intensity * 4.0, _cinematic.reduced_effects())
		else:
			_world.set_cinematic_effect_intensity(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if not _ready_complete or event.is_echo():
		return
	if _cinematic != null and _cinematic.is_running():
		# Cinematic receives keyboard/controller input before GUI can consume it.
		return
	if event.is_action_pressed("m0_pause"):
		_set_paused(not get_tree().paused)
	elif event.is_action_pressed("m1_cinematic_start") and not get_tree().paused:
		_start_attack_intro()
	elif event.is_action_pressed("m0_save"):
		_save_game()
	elif event.is_action_pressed("m1_advance_phase") and not get_tree().paused:
		_advance_phase()
	elif event.is_action_pressed("m1_chapter_start"):
		_load_game(true, true)
	elif event.is_action_pressed("m0_load"):
		_load_game()
	elif event.is_action_pressed("m1_companion") and not get_tree().paused:
		_toggle_companion()
	elif event.is_action_pressed("m1_companion_help") and not get_tree().paused:
		_order_companion_help()
	elif event.is_action_pressed("m1_hop") and not get_tree().paused:
		_player.request_hop()
	elif event.is_action_pressed("m0_interact") and not get_tree().paused:
		_try_repair()
	else:
		return
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if not _ready_complete or _automation_mode:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not _backgrounded:
			_backgrounded = true
			_clear_input()
			# A pending cinematic is already checkpointed; never write an
			# intermediate live actor pose over that protected story receipt.
			if _cinematic == null or not _cinematic.is_running():
				_save_game(false)
			_set_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_backgrounded = false
		_clear_input()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_set_paused(not get_tree().paused)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_and_exit()

func _connect_interface() -> void:
	_hud.interact_requested.connect(_try_repair)
	_hud.save_requested.connect(_save_game)
	_hud.load_requested.connect(_load_game)
	_hud.new_session_requested.connect(_new_session)
	_hud.pause_requested.connect(func() -> void: _set_paused(not get_tree().paused))
	_hud.quit_requested.connect(_save_and_exit)
	_hud.exit_without_saving_requested.connect(func() -> void: get_tree().quit())
	_hud.movement_changed.connect(_player.set_touch_movement)
	_hud.look_dragged.connect(_player.apply_look)
	_hud.running_changed.connect(_player.set_touch_running)
	_hud.crouching_changed.connect(_player.set_touch_crouching)
	_hud.hop_requested.connect(_player.request_hop)
	_hud.companion_requested.connect(_toggle_companion)

func _try_repair() -> bool:
	if get_tree().paused or not _radio_in_range():
		_hud.set_status("Move closer to the courtyard radio to repair it.")
		return false
	if bool(_state["radio_repaired"]):
		_hud.set_status("The radio is already repaired. The action is recorded once.")
		return false
	var next_state: Dictionary = StateModel.repair_radio(_snapshot())
	if next_state.is_empty():
		_hud.set_status("The repair could not be recorded. No resource or action was duplicated.", true)
		return false
	_state = next_state
	# The repair transaction may complete a companion help order. Project that
	# committed mode to the live proxy before _snapshot captures it again.
	if _companion != null:
		_companion.restore_checkpoint(_safe_companion_snapshot(_state["companion"]), str(_state["scene_phase"]))
	_update_presentation()
	var result: Dictionary = _save_game(false)
	_hud.set_status("Signal restored. Repair recorded once and checkpoint saved." if result.get("ok", false) else "Radio repaired in this session. " + str(result.get("message", "Saving failed.")), not result.get("ok", false))
	return true

func _save_game(show_success: bool = true) -> Dictionary:
	if _cinematic != null and _cinematic.is_running():
		# Only the cinematic transaction may publish a pending or completed
		# event. Never overwrite it with the live pre-handoff actor position.
		return {"ok": false, "code": "cinematic_in_progress", "message": "Cinematic progress is protected; complete or reload the intro before saving."}
	if _session_read_only or _selection_locked:
		var locked := {"ok": false, "code": "read_only", "message": "Existing save needs recovery or a newer build. Start a separate new session; earlier files stay preserved."}
		_hud.set_status(locked["message"], true)
		return locked
	var candidate: Dictionary = _snapshot()
	var result: Dictionary = _store.save_state(candidate)
	if result.get("ok", false):
		_state = candidate
		if show_success:
			_hud.set_status("Checkpoint saved · generation %d · radio %s" % [int(result.get("generation", 0)), "repaired" if _state["radio_repaired"] else "waiting"])
	else:
		_hud.set_status(str(result.get("message", "Could not save the checkpoint.")), true)
	return result

func _load_game(show_success: bool = true, chapter_start: bool = false) -> Dictionary:
	if _selection_locked:
		var unavailable := {"ok": false, "code": "selection_unresolved", "message": "The active session cannot be identified safely. Start a separate new session; earlier checkpoints stay preserved."}
		_hud.set_status(unavailable["message"], true)
		return unavailable
	var result: Dictionary = _store.load_chapter_start() if chapter_start else _store.load_state()
	if result.get("ok", false):
		var loaded: Dictionary = result.get("state", {})
		if not StateModel.validate(loaded):
			_session_read_only = true
			_hud.set_status("Loaded data failed validation. Existing save files were preserved.", true)
			return {"ok": false, "code": "invalid_state", "message": "Loaded state was invalid."}
		if not chapter_start:
			_session_read_only = false
		_state = StateModel.normalized(loaded)
		_resume_after_cinematic()
		# A pause menu can initiate Load. Restore the verified checkpoint,
		# then resume a pending cinematic from its safe beginning.
		if _state["progress"]["pending_event"] == "attack_intro" and get_tree().paused:
			_set_paused(false)
		_world.set_preview_phase(str(_state["scene_phase"]))
		var requested := _position_from_state(_state)
		var safe: Vector3 = _safe_restore_position(requested)
		if _world.position_overlaps_phase_obstacle(requested, PlayerScript.RADIUS):
			safe = _safe_restore_position(_world.phase_safe_anchor(requested))
		_clear_input()
		_player.place_at(safe)
		if _companion != null:
			_companion.restore_checkpoint(_safe_companion_snapshot(_state["companion"]), str(_state["scene_phase"]))
		_update_presentation()
		if _state["progress"]["pending_event"] == "attack_intro" and not _session_read_only and not _selection_locked:
			if not _start_attack_intro():
				_hud.set_status("Pending cinematic could not resume. No progress was changed.", true)
		if show_success or result.get("recovered", false):
			var message := "Chapter-start recovery loaded (not yet saved as current progress)." if chapter_start else str(result.get("message", "Checkpoint loaded."))
			if safe.distance_to(requested) > 0.1:
				message += " Position moved to the safe courtyard spawn."
			_hud.set_status(message, bool(result.get("recovered", false)))
	else:
		# A failed protected recovery cannot change current save read-only status.
		if not chapter_start:
			_session_read_only = str(result.get("code", "")) != "not_found"
		if show_success or _session_read_only:
			_hud.set_status(str(result.get("message", "Checkpoint is unavailable.")), true)
	return result

func _new_session() -> void:
	var directory := Sessions.new_directory()
	var fresh_store := SaveStore.new(directory)
	var fresh_state: Dictionary = StateModel.fresh()
	var result: Dictionary = fresh_store.save_state(fresh_state)
	if result.get("ok", false):
		var protected_result: Dictionary = fresh_store.save_chapter_start(fresh_state)
		if not protected_result.get("ok", false):
			_hud.set_status("New session not activated: chapter-start recovery could not be protected.", true)
			return
	if not result.get("ok", false):
		_hud.set_status(str(result.get("message", "Could not create a separate session.")), true)
		return
	var select_error: Error = OK if _automation_mode else Sessions.select_directory(directory)
	if select_error != OK:
		_hud.set_status("The new session could not be selected. Your current session remains active and earlier files are preserved.", true)
		return
	_store = fresh_store
	_session_directory = directory
	_state = fresh_state
	_resume_after_cinematic()
	_session_read_only = false
	_selection_locked = false
	_player.place_at(_position_from_state(_state))
	if _companion != null:
		_companion.restore_checkpoint(_safe_companion_snapshot(_state["companion"]), "ordinary")
	_player.reset_camera()
	_clear_input()
	_update_presentation()
	_hud.set_status("New session started. Earlier save files were kept.")
	_set_paused(false)

## Temporary authored-preview command; full campaign triggers arrive in M2.
func _advance_phase() -> bool:
	if get_tree().paused or _session_read_only or _selection_locked or (_cinematic != null and _cinematic.is_running()):
		return false
	var index: int = StateModel.PHASES.find(str(_state["scene_phase"]))
	if index < 0 or index >= StateModel.PHASES.size() - 1:
		return false
	var candidate: Dictionary = StateModel.advance_phase(_snapshot(), StateModel.PHASES[index + 1])
	if candidate.is_empty():
		return false
	_state = candidate
	_world.set_preview_phase(str(_state["scene_phase"]))
	if _companion != null:
		_companion.restore_checkpoint(_safe_companion_snapshot(_state["companion"]), str(_state["scene_phase"]))
	var safe: Vector3 = _safe_restore_position(_player.global_position)
	if _world.position_overlaps_phase_obstacle(_player.global_position, PlayerScript.RADIUS):
		safe = _safe_restore_position(_world.phase_safe_anchor(_player.global_position))
	if safe.distance_to(_player.global_position) > 0.1:
		_player.place_at(safe)
	var saved: Dictionary = _save_game(false)
	_update_presentation()
	_hud.set_status("Neighborhood phase: %s. Saved: %s" % [str(_state["scene_phase"]), str(saved.get("ok", false))], not saved.get("ok", false))
	return true

func _start_attack_intro() -> bool:
	if get_tree().paused or _selection_locked or _session_read_only or (_cinematic != null and _cinematic.is_running()):
		return false
	if _state["progress"]["applied_events"].has("attack_intro") or _state["scene_phase"] != "ordinary":
		_hud.set_status("Intro already completed or unavailable for this district.")
		return false
	if not bool(_state["radio_repaired"]):
		_hud.set_status("Repair the radio before starting the attack intro.")
		return false
	var existing_pending: bool = _state["progress"]["pending_event"] == "attack_intro"
	var pending: Dictionary = StateModel.normalized(_state) if existing_pending else StateModel.start_event(_snapshot(), "attack_intro")
	if pending.is_empty():
		return false
	# Replaying a verified pending checkpoint does not need a second start write.
	if not existing_pending:
		var result: Dictionary = _store.save_state(pending)
		if not result.get("ok", false):
			_hud.set_status("Cannot start intro without a safe checkpoint.", true)
			return false
	_state = pending
	_clear_input()
	_player.set_physics_process(false)
	_companion.set_physics_process(false)
	_hud.visible = false
	_cinematic.start()
	_cinematic.set_paused(get_tree().paused)
	return true

func _finish_attack_intro() -> void:
	if _cinematic == null or not _cinematic.is_running():
		return
	# Completion state is one transaction across event receipt, route and phase.
	var completed: Dictionary = StateModel.complete_attack_intro(_state)
	if completed.is_empty():
		_cinematic.show_save_failure("The handoff is invalid. Your pending checkpoint is preserved. Reload the saved session to retry.")
		return
	var result: Dictionary = _store.save_state(completed)
	if not result.get("ok", false):
		_cinematic.show_save_failure("The result could not be saved. The last verified checkpoint is intact. Retry after storage is available.")
		return
	_state = completed
	_resume_after_cinematic()
	_world.set_preview_phase(str(_state["scene_phase"]))
	_player.place_at(_safe_restore_position(_world.phase_safe_anchor(_player.global_position)))
	_companion.restore_checkpoint(_safe_companion_snapshot(_state["companion"]), str(_state["scene_phase"]))
	_update_presentation()
	_hud.set_status("After the Sirens: find the shelter. Outcome checkpoint saved.")

func _resume_after_cinematic() -> void:
	if _cinematic != null:
		_cinematic.stop()
	_player.set_physics_process(true)
	_companion.set_physics_process(true)
	_hud.visible = true
	_world.set_cinematic_effect_intensity(0.0)
	_clear_input()

func _order_companion_help() -> void:
	if _companion == null or get_tree().paused or _session_read_only or _selection_locked:
		return
	if not _companion.order_help(bool(_state["radio_repaired"])):
		_hud.set_status("Help is available only before the radio is repaired in the ordinary neighborhood.")
		return
	_record_companion_order("help")

func _record_companion_order(label: String) -> void:
	var updated: Dictionary = StateModel.set_companion(_state, _companion.checkpoint_state())
	if updated.is_empty():
		_hud.set_status("Companion order could not be recorded.", true)
		return
	_state = updated
	var saved: Dictionary = _save_game(false)
	_hud.set_status("Companion: %s; checkpoint %s." % [label, "saved" if saved.get("ok", false) else "not saved"], not saved.get("ok", false))

func _toggle_companion() -> void:
	if _companion == null or get_tree().paused:
		return
	if _session_read_only or _selection_locked:
		return
	var next_mode: String = _companion.cycle_order(bool(_state["radio_repaired"]))
	_record_companion_order(next_mode)

## Resolve a companion pose using exactly the same authored support and blocker rules
## used for the player; never mutate the validated saved snapshot during projection.
func _safe_companion_snapshot(data: Dictionary) -> Dictionary:
	var safe_data: Dictionary = data.duplicate(true)
	var at: Dictionary = safe_data["position"]
	var requested := Vector3(float(at["x"]), float(at["y"]), float(at["z"]))
	var safe: Vector3 = _safe_restore_position(requested)
	if _world.position_overlaps_phase_obstacle(requested, 0.26):
		safe = _safe_restore_position(_world.phase_safe_anchor(requested))
	safe_data["position"] = {"x": safe.x, "y": safe.y, "z": safe.z}
	return safe_data

func _snapshot() -> Dictionary:
	var snapshot := _state.duplicate(true)
	var at := _player.global_position
	snapshot["player_position"] = {"x": at.x, "y": maxf(at.y, 0.0), "z": at.z}
	if _companion != null:
		var companion_data: Dictionary = _companion.checkpoint_state()
		if StateModel.valid_companion(companion_data, str(snapshot["scene_phase"])):
			snapshot["companion"] = companion_data
	return snapshot

func _radio_in_range() -> bool:
	if _player == null or _world == null:
		return false
	var selected: Dictionary = InteractionTargets.select_nearest(_player.global_position, [{
		"id": "ch01.neral.shop.radio", "position": _world.radio_position,
		"range": 1.9, "enabled": true
	}])
	if InteractionTargets.target_id(selected) != "ch01.neral.shop.radio":
		return false
	var ray := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 1.25, _world.radio_position, 1, [_player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _safe_restore_position(requested: Vector3) -> Vector3:
	var fallback := _position_from_state(StateModel.fresh())
	var safe_bounds: Rect2 = _world.walkable_bounds.grow(-PlayerScript.RADIUS)
	if not safe_bounds.has_point(Vector2(requested.x, requested.z)):
		return fallback
	var candidate := requested
	candidate.y = maxf(candidate.y, 0.05)
	var support_query := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 0.25, candidate - Vector3.UP * 0.55, 1, [_player.get_rid()])
	var support: Dictionary = get_world_3d().direct_space_state.intersect_ray(support_query)
	if support.is_empty() or not (support["collider"] as Node).get_meta("m0_walkable_support", false):
		return fallback
	if (support["normal"] as Vector3).dot(Vector3.UP) < cos(deg_to_rad(48.0)):
		return fallback
	candidate.y = float((support["position"] as Vector3).y) + 0.05
	var capsule := CapsuleShape3D.new()
	capsule.height = PlayerScript.HEIGHT
	capsule.radius = PlayerScript.RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, candidate + Vector3.UP * PlayerScript.HEIGHT * 0.5)
	query.collision_mask = 5
	query.exclude = [_player.get_rid()]
	if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return candidate
	return fallback

func _update_presentation() -> void:
	_world.set_preview_phase(str(_state["scene_phase"]))
	if _companion != null:
		_companion.on_world_phase(str(_state["scene_phase"]))
	_world.set_radio_repaired(bool(_state["radio_repaired"]))
	_hud.set_objective(bool(_state["radio_repaired"]))

func _set_paused(value: bool) -> void:
	_clear_input()
	get_tree().paused = value
	if _cinematic != null and _cinematic.is_running():
		# The HUD is hidden for cinematics: never focus its invisible pause menu.
		_cinematic.set_paused(value)
	else:
		_hud.set_paused(value)

func _clear_input() -> void:
	InputSetup.clear_held_actions()
	if _player != null:
		_player.clear_held_input()
	if _hud != null:
		_hud.clear_held_input()

func _save_and_exit() -> void:
	if _cinematic != null and _cinematic.is_running():
		# A pending-event checkpoint already exists. Do not synthesize an
		# ordinary-world checkpoint or silently discard the transition.
		_set_paused(true)
		_cinematic.show_save_failure("The intro is pending. Resume and complete it, or exit without saving through your system controls; the verified pending checkpoint remains available on restart.")
		return
	var result: Dictionary = _save_game()
	if result.get("ok", false):
		get_tree().quit()
	else:
		_set_paused(true)
		_hud.set_status("Exit paused because saving failed. " + str(result.get("message", "Existing files are preserved.")), true)

func _on_controller_connection(_device: int, connected: bool) -> void:
	if not connected and _ready_complete:
		_set_paused(true)
		_hud.set_status("Controller disconnected. Reconnect or resume with another supported input.")

func _read_arguments() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--smoke-test":
			_smoke_mode = true
		elif argument == "--profile-m1":
			_profile_requested = true
		elif argument == "--profile-m1-extended":
			_profile_requested = true
			_profile_extended = true
		elif argument.begins_with("--capture-path="):
			_capture_path = argument.trim_prefix("--capture-path=")
	_automation_mode = _smoke_mode or not _capture_path.is_empty()

func _run_smoke() -> void:
	var failures: Array[String] = []
	_check(_startup_input_guard_ok, "Early HUD input cannot overwrite or replace a checkpoint during startup", failures)
	_check(_world.imported_art, "Imported Blender courtyard exists", failures)
	_check(_world.collision_manifest_loaded, "Runtime collision manifest loaded", failures)
	_check(StateModel.validate(_snapshot()), "Initial actor state validates", failures)
	var spawn := _position_from_state(StateModel.fresh())
	_check(_safe_restore_position(Vector3(7.4, 4.0, 0.0)) == spawn, "Outside-floor elevated restore returns to safe spawn", failures)
	_check(_safe_restore_position(Vector3(0.0, 4.0, 0.0)) == spawn, "Unsupported elevated restore returns to safe spawn", failures)
	_check(_safe_restore_position(Vector3(4.7, 0.5, -0.55)).distance_to(Vector3(4.7, 0.5, -0.55)) < 0.03, "Supported platform restore preserves placement", failures)
	_check(not _try_repair() and not _state["radio_repaired"], "Repair unavailable outside radio range", failures)
	_player.place_at(Vector3(0.0, 0.05, -1.55))
	await get_tree().physics_frame
	_check(_try_repair(), "Nearby contextual repair succeeds", failures)
	_check(not _try_repair() and _state["interaction_count"] == 1, "Repeated repair is idempotent", failures)
	var save_result: Dictionary = _save_game(false)
	_check(save_result.get("ok", false), "Checkpoint saves through M0SaveStore", failures)
	_player.place_at(Vector3(3.0, 0.05, 3.0))
	var load_result: Dictionary = _load_game(false)
	_check(load_result.get("ok", false) and bool(_state["radio_repaired"]) and _player.position.z < -1.0, "Checkpoint restores position and repaired state", failures)
	_set_paused(true)
	_check(get_tree().paused and _player.velocity == Vector3.ZERO, "Pause clears movement", failures)
	_set_paused(false)
	_check(StateModel.validate(_snapshot()), "Post-resume checkpoint remains valid", failures)
	_selection_locked = true
	var blocked_load: Dictionary = _load_game(false)
	var blocked_save: Dictionary = _save_game(false)
	_check(not blocked_load.get("ok", false) and blocked_load.get("code", "") == "selection_unresolved" and not blocked_save.get("ok", false), "Unresolved session selection blocks load and save until a new selection is committed", failures)
	_selection_locked = false
	await InputSmoke.run(self, failures)
	_check(_world.street_asset_loaded, "M1 street shared, intact and damaged GLB scenes imported", failures)
	_check(_world.navigation_ready(), "M1 phase-specific navigation region is initialized", failures)
	_check(_companion != null and _companion.mode() == "follow", "M1 companion starts following with navigation agent", failures)
	var rubble: StaticBody3D = _world.get_node_or_null("M1_PhasePreview_NotProductionArt/DamagedDebris") as StaticBody3D
	_check(rubble != null and rubble.position.distance_to(Vector3(5.25, 0.325, -3.12)) < 0.01, "M1 damaged blocker center matches authored rubble", failures)
	if rubble != null:
		var shape: CollisionShape3D = rubble.get_node_or_null("CollisionShape3D") as CollisionShape3D
		_check(shape != null and shape.shape is BoxShape3D and (shape.shape as BoxShape3D).size.distance_to(Vector3(1.55, 0.65, 0.75)) < 0.01, "M1 damaged blocker dimensions match rubble asset", failures)

	_check(_world.preview_phase() == "ordinary", "M1 fresh checkpoint begins ordinary", failures)
	_check(_world.route_is_open("courtyard_east_passage"), "M1 ordinary east route available", failures)
	_check(_companion.set_route_choice("courtyard_east_passage"), "M1 companion can select ordinary east route", failures)
	_check(_advance_phase(), "M1 ordinary to disrupted transition commits", failures)
	_check(_state["scene_phase"] == "disrupted" and _world.preview_phase() == "disrupted", "M1 disrupted visual package projected", failures)
	_check(not _world.route_is_open("courtyard_east_passage") and _world.route_is_open("courtyard_west_shelter"), "M1 damaged route graph closes east but preserves west", failures)
	_check(_companion.route_id() == "courtyard_west_shelter" and _companion.mode() == "regroup", "M1 companion reroutes rather than crosses debris", failures)
	_check(_advance_phase(), "M1 disrupted to aftermath transition commits", failures)
	_check(_state["scene_phase"] == "aftermath" and _world.preview_phase() == "aftermath", "M1 aftermath world projection", failures)
	_check(_load_game(false).get("ok", false) and _state["scene_phase"] == "aftermath", "M1 aftermath checkpoint survives reload", failures)
	_check(not _world.route_is_open("courtyard_east_passage") and _world.route_points("courtyard_east_passage").is_empty(), "M1 restored aftermath has no blocked route points", failures)
	_companion.set_waiting(true)
	_check(_companion.mode() == "wait", "M1 companion wait order stops following", failures)
	_companion.set_waiting(false)
	_check(_companion.mode() == "follow", "M1 companion follow order restores movement intent", failures)
	if not _capture_path.is_empty():
		_check(await _capture_viewport(_capture_path), "Rendered viewport capture written", failures)
	if failures.is_empty():
		print("M0_SCENE_SMOKE_OK: imported fixture, interaction, save/load, and pause checks passed. This is not device/GPU certification.")
	else:
		for failure: String in failures:
			push_error("M0_SCENE_SMOKE_FAIL: " + failure)
	get_tree().quit(0 if failures.is_empty() else 1)

func _capture_and_quit() -> void:
	await get_tree().create_timer(0.8, true).timeout
	var captured: bool = await _capture_viewport(_capture_path)
	get_tree().quit(0 if captured else 1)

func _capture_viewport(path: String) -> bool:
	if DisplayServer.get_name() == "headless" or not _world.imported_art or not _world.collision_manifest_loaded:
		push_error("Viewport capture requires a display and the imported Blender fixture with its collider manifest.")
		return false
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return false
	var result: Error = image.save_png(path)
	if result == OK:
		print("M0_CAPTURE_SAVED: " + path)
	return result == OK

static func _position_from_state(payload: Dictionary) -> Vector3:
	var at: Dictionary = payload["player_position"]
	return Vector3(float(at["x"]), float(at["y"]), float(at["z"]))

static func _check(condition: bool, label: String, failures: Array[String]) -> void:
	if condition:
		print("M0_CHECK_OK: " + label)
	else:
		failures.append(label)
