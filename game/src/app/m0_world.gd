extends Node3D
## Imported Blender fixture plus explicit, deterministic validation colliders.

const MODEL_PATH := "res://assets/models/m0_scale_courtyard.glb"
const MANIFEST_PATH := "res://assets/models/m0_scale_courtyard.metadata.json"
const PhaseRules := preload("res://src/world/m1_phase_manifest.gd")
const RouteRules := preload("res://src/world/m1_route_graph.gd")
const NavigationBuilder := preload("res://src/world/m1_navigation_surface.gd")
const RepresentativeStore := preload("res://src/art/m1_representative_storefront.gd")
const AmbientImpact := preload("res://src/art/m1_ambient_impact.gd")
const STREET_COMMON := "res://assets/models/m1_neral_street_shared.glb"
const STREET_INTACT := "res://assets/models/m1_neral_street_intact.glb"
const STREET_DAMAGED := "res://assets/models/m1_neral_street_damaged.glb"

var imported_art: bool = false
var collision_manifest_loaded: bool = false
var radio_position := Vector3(0.0, 1.12, -3.0)
var walkable_bounds := Rect2(-6.7, -6.7, 13.4, 13.4)
var _radio_label: Label3D
var _radio_light: OmniLight3D
var _phase_preview: Node3D
var _current_phase: String = "ordinary"
var _street_intact: Node3D
var _street_damaged: Node3D
var street_asset_loaded: bool = false
var _active_routes: Dictionary = {}
var _navigation_region: NavigationRegion3D
var _representative_store: RepresentativeStore
var _ambient_impact: AmbientImpact

func _ready() -> void:
	_build_lighting()
	if ResourceLoader.exists(MODEL_PATH):
		var asset: Resource = load(MODEL_PATH)
		if asset is PackedScene:
			var imported := (asset as PackedScene).instantiate()
			add_child(imported)
			imported_art = true
			var anchor := imported.find_child("radio_anchor", true, false) as Node3D
			if anchor != null:
				radio_position = anchor.global_position
	_load_colliders()
	if not collision_manifest_loaded:
		_box_collider("TemporaryFloor", Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0))
	if not imported_art:
		_build_pending_art_floor()
	# These out-of-bounds guards do not obstruct the camera or pretend to be scenery.
	_box_collider("ValidationLimitEast", Vector3(7.15, 1.5, 0.0), Vector3(0.2, 3.0, 14.5), 4)
	_box_collider("ValidationLimitWest", Vector3(-7.15, 1.5, 0.0), Vector3(0.2, 3.0, 14.5), 4)
	_box_collider("ValidationLimitNorth", Vector3(0.0, 1.5, -7.15), Vector3(14.5, 3.0, 0.2), 4)
	_box_collider("ValidationLimitSouth", Vector3(0.0, 1.5, 7.15), Vector3(14.5, 3.0, 0.2), 4)
	_build_radio_marker()
	_build_phase_preview()
	_build_navigation_region()
	_load_street_package()
	_build_representative_module()
	_build_ambient_impact()
	set_preview_phase("ordinary")

func set_preview_phase(phase: String) -> bool:
	if not PhaseRules.valid(phase) or _phase_preview == null:
		return false
	_current_phase = phase
	if _representative_store != null:
		_representative_store.set_phase(phase)
	_active_routes = RouteRules.routes_for_phase(phase)
	if _navigation_region != null:
		_navigation_region.navigation_mesh = NavigationBuilder.create_mesh(phase)
	if _street_intact != null:
		_street_intact.visible = phase == "ordinary"
	if _street_damaged != null:
		_street_damaged.visible = phase != "ordinary"
	var blocked: bool = not PhaseRules.transit_allowed(phase, "courtyard_east_passage")
	for item: Node in _phase_preview.get_children():
		if item.name == "DamagedDebris":
			item.visible = blocked
			var collider: CollisionShape3D = item.get_node_or_null("CollisionShape3D") as CollisionShape3D
			if collider != null:
				collider.set_deferred("disabled", not blocked)
		elif item.name == "IntactSign":
			item.visible = not blocked and not street_asset_loaded
		elif item.name == "DamagedSign":
			item.visible = blocked and not street_asset_loaded
	return true

func _build_representative_module() -> void:
	# Only shown when the existing Blender street package is unavailable.
	if street_asset_loaded:
		return
	_representative_store = RepresentativeStore.new()
	_representative_store.position = Vector3(-4.5, 0.0, -4.0)
	add_child(_representative_store)

func _build_ambient_impact() -> void:
	_ambient_impact = AmbientImpact.new()
	_ambient_impact.position = Vector3(0.0, 0.0, -4.1)
	add_child(_ambient_impact)

func set_cinematic_effect_intensity(value: float, reduced: bool = true) -> void:
	# Independent of full/partial/missing Blender street imports.
	if _ambient_impact != null:
		_ambient_impact.set_intensity(value, reduced)
	# The shared effect supersedes the fallback's original planes.
	if _representative_store != null:
		_representative_store.set_effect_intensity(0.0)

func ambient_effect_available() -> bool:
	return _ambient_impact != null

func representative_module_active() -> bool:
	return _representative_store != null

func _build_navigation_region() -> void:
	_navigation_region = NavigationRegion3D.new()
	_navigation_region.name = "M1_AuthoredNavigationSurface"
	_navigation_region.navigation_layers = 1
	add_child(_navigation_region)

func navigation_ready() -> bool:
	return _navigation_region != null and _navigation_region.navigation_mesh != null

func preview_phase() -> String:
	return _current_phase

func position_overlaps_phase_obstacle(at: Vector3, radius: float) -> bool:
	return RouteRules.position_blocked(at, _current_phase, radius)

func phase_safe_anchor(at: Vector3) -> Vector3:
	return RouteRules.closest_safe_anchor(at, _current_phase)

func active_route_ids() -> Array[String]:
	var result: Array[String] = []
	for key: String in _active_routes.keys():
		result.append(key)
	result.sort()
	return result

func route_points(route_id: String) -> PackedVector3Array:
	if not _active_routes.has(route_id):
		return PackedVector3Array()
	return RouteRules.path_points(_active_routes[route_id])

func route_is_open(route_id: String) -> bool:
	return _active_routes.has(route_id)

func _load_street_package() -> void:
	# The imported meshes own visuals; physics remains explicitly authored below.
	var shared: Node3D = _load_street_scene(STREET_COMMON)
	_street_intact = _load_street_scene(STREET_INTACT)
	_street_damaged = _load_street_scene(STREET_DAMAGED)
	street_asset_loaded = shared != null and _street_intact != null and _street_damaged != null
	# A partially imported three-piece street is not a valid renderable
	# package. Hide every fragment before showing the visual-only fallback.
	if not street_asset_loaded:
		for fragment: Node3D in [shared, _street_intact, _street_damaged]:
			if fragment != null:
				fragment.visible = false
	if street_asset_loaded:
		# Hide only obsolete procedural signage and placeholder debris visual.
		for item: Node in _phase_preview.get_children():
			if item.name == "IntactSign" or item.name == "DamagedSign":
				item.visible = false
			elif item.name == "DamagedDebris":
				var mesh: MeshInstance3D = item.get_node_or_null("MeshInstance3D") as MeshInstance3D
				if mesh != null:
					mesh.visible = false

func _load_street_scene(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var resource: Resource = load(path)
	if not resource is PackedScene:
		return null
	var root: Node3D = (resource as PackedScene).instantiate() as Node3D
	if root == null:
		return null
	root.name = path.get_file().get_basename()
	add_child(root)
	return root

func _build_phase_preview() -> void:
	# Procedural validation fixtures only. Blender production geometry is not yet authored.
	_phase_preview = Node3D.new()
	_phase_preview.name = "M1_PhasePreview_NotProductionArt"
	add_child(_phase_preview)
	for variant: String in ["IntactSign", "DamagedSign"]:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = variant
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.4, 0.25, 0.12)
		mesh_instance.mesh = mesh
		mesh_instance.position = Vector3(3.0, 2.3, -4.2)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("498e7e") if variant == "IntactSign" else Color("76514a")
		mesh_instance.material_override = material
		_phase_preview.add_child(mesh_instance)
	var debris := StaticBody3D.new()
	debris.name = "DamagedDebris"
	debris.collision_layer = 1
	debris.position = Vector3(5.25, 0.325, -3.12)
	var box := BoxShape3D.new()
	box.size = Vector3(1.55, 0.65, 0.75)
	var shape := CollisionShape3D.new()
	shape.shape = box
	debris.add_child(shape)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	visual.mesh = mesh
	var rubble := StandardMaterial3D.new()
	rubble.albedo_color = Color("85776b")
	visual.material_override = rubble
	debris.add_child(visual)
	_phase_preview.add_child(debris)

func set_radio_repaired(repaired: bool) -> void:
	if _radio_label == null:
		return
	_radio_label.text = "SIGNAL RESTORED" if repaired else "REPAIR BENCH"
	_radio_label.modulate = Color("91d8bd") if repaired else Color("f5deb3")
	_radio_light.light_color = Color("7bddba") if repaired else Color("f5c982")
	_radio_light.light_energy = 0.45 if repaired else 0.15

func _load_colliders() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not decoded is Dictionary or not decoded.get("colliders", null) is Array:
		return
	var floor_bounds: Dictionary = decoded.get("walkable_floor_xz", {})
	if floor_bounds.get("min", []) is Array and floor_bounds.get("max", []) is Array:
		var minimum: Array = floor_bounds.get("min", [])
		var maximum: Array = floor_bounds.get("max", [])
		if minimum.size() == 2 and maximum.size() == 2:
			walkable_bounds = Rect2(Vector2(float(minimum[0]), float(minimum[1])), Vector2(float(maximum[0]) - float(minimum[0]), float(maximum[1]) - float(minimum[1])))
	var count := 0
	for item: Variant in decoded["colliders"]:
		if not item is Dictionary:
			continue
		var position_data: Variant = item.get("position", [])
		if not position_data is Array or position_data.size() != 3:
			continue
		var position_value := _vector(position_data)
		var shape_type := str(item.get("shape", ""))
		if shape_type == "box":
			var size_data: Variant = item.get("size", [])
			if size_data is Array and size_data.size() == 3:
				_box_collider(str(item.get("name", "Fixture")), position_value, _vector(size_data))
				count += 1
		elif shape_type == "convex":
			var points := PackedVector3Array()
			for vertex: Variant in item.get("vertices", []):
				if vertex is Array and vertex.size() == 3:
					points.append(_vector(vertex))
			if points.size() >= 4:
				var body := StaticBody3D.new()
				body.name = str(item.get("name", "ConvexFixture"))
				body.position = position_value
				body.set_meta("m0_walkable_support", body.name == "stoop_walk_ramp_collision")
				var shape := ConvexPolygonShape3D.new()
				shape.points = points
				var collision := CollisionShape3D.new()
				collision.shape = shape
				body.add_child(collision)
				add_child(body)
				count += 1
	collision_manifest_loaded = count > 0

func _box_collider(label: String, at: Vector3, size_value: Vector3, layer: int = 1) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	body.collision_layer = layer
	body.set_meta("m0_walkable_support", label in ["courtyard_ground_collision", "stoop_platform_collision", "TemporaryFloor"])
	var shape := BoxShape3D.new()
	shape.size = size_value
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_lighting() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("7395a6")
	sky_material.sky_horizon_color = Color("e6d7bc")
	sky_material.ground_bottom_color = Color("706352")
	sky_material.ground_horizon_color = Color("e6d7bc")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c9d4dd")
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sunlight.light_color = Color("ffe5bd")
	sunlight.light_energy = 1.3
	sunlight.shadow_enabled = true
	add_child(sunlight)

func _build_radio_marker() -> void:
	_radio_label = Label3D.new()
	_radio_label.position = radio_position + Vector3(0.0, 0.48, 0.0)
	_radio_label.font_size = 32
	_radio_label.pixel_size = 0.003
	_radio_label.outline_size = 6
	_radio_label.outline_modulate = Color("253233")
	_radio_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_radio_label)
	_radio_light = OmniLight3D.new()
	_radio_light.position = radio_position + Vector3(0.0, 0.12, 0.15)
	_radio_light.omni_range = 1.0
	add_child(_radio_light)
	set_radio_repaired(false)

func _build_pending_art_floor() -> void:
	var floor_mesh := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(14.0, 0.2, 14.0)
	floor_mesh.mesh = mesh
	floor_mesh.position.y = -0.1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("918c7d")
	floor_mesh.material_override = material
	add_child(floor_mesh)

static func _vector(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))
