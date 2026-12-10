extends RefCounted
## ATS-M1-03: explicit, reproducible navigable floor polygons in courtyard.
## Not a baked full city mesh. M0 fixtures and safe route remain authoritative.
const RouteGraph := preload("res://src/world/m1_route_graph.gd")
const MIN_COORD := -6.0
const MAX_COORD := 6.0
const SPACING := 0.5
const COUNT := 25

static func cell_allowed(x: float, z: float, phase: String) -> bool:
	if not phase in ["ordinary", "disrupted", "aftermath"]:
		return false
	# Stay away from the north facade and known workbench.
	if z < -4.25 or (absf(x) < 1.25 and z > -3.85 and z < -2.15):
		return false
	# Exclude the occupied rubble footprint in damaged/aftermath states.
	if RouteGraph.position_blocked(Vector3(x, 0.05, z), phase, 0.4):
		return false
	return true

static func create_mesh(phase: String) -> NavigationMesh:
	if not phase in ["ordinary", "disrupted", "aftermath"]:
		return null
	var mesh := NavigationMesh.new()
	mesh.agent_radius = 0.32
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.30
	mesh.cell_size = 0.25
	mesh.cell_height = 0.10
	var vertices := PackedVector3Array()
	for z: int in COUNT:
		for x: int in COUNT:
			vertices.append(Vector3(MIN_COORD + x * SPACING, 0.05, MIN_COORD + z * SPACING))
	mesh.set_vertices(vertices)
	for z: int in COUNT - 1:
		for x: int in COUNT - 1:
			var midpoint_x: float = MIN_COORD + (x + 0.5) * SPACING
			var midpoint_z: float = MIN_COORD + (z + 0.5) * SPACING
			if not cell_allowed(midpoint_x, midpoint_z, phase):
				continue
			var a: int = z * COUNT + x
			var b: int = a + 1
			var c: int = a + COUNT
			var d: int = c + 1
			# Shared corner vertices ensure polygon adjacency for pathfinding.
			mesh.add_polygon(PackedInt32Array([a, c, d, b]))
	return mesh
