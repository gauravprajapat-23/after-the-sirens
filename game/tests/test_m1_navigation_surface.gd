extends SceneTree
const Nav := preload("res://src/world/m1_navigation_surface.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var intact: NavigationMesh = Nav.create_mesh("ordinary")
	var damaged: NavigationMesh = Nav.create_mesh("disrupted")
	var aftermath: NavigationMesh = Nav.create_mesh("aftermath")
	_check(intact != null and damaged != null and aftermath != null, "three phase navigation meshes generated")
	_check(intact.get_polygon_count() > 0, "ordinary has navigable polygons")
	_check(damaged.get_polygon_count() < intact.get_polygon_count(), "damaged path loses blocked polygons")
	_check(damaged.get_polygon_count() == aftermath.get_polygon_count(), "aftermath retains damage")
	_check(Nav.cell_allowed(-3.0, 2.5, "disrupted"), "west route remains navigable")
	_check(Nav.cell_allowed(5.25, -3.12, "ordinary"), "east route open before rubble")
	_check(not Nav.cell_allowed(5.25, -3.12, "disrupted"), "rubble excludes east nav polygon")
	_check(not Nav.cell_allowed(0.0, -3.0, "ordinary"), "workbench collision avoided")
	_check(Nav.create_mesh("unknown") == null, "unknown phase has no navmesh")
	print("M1_NAVIGATION_SURFACE: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(result: bool, label: String) -> void:
	if result:
		passed += 1
	else:
		failed += 1
		push_error("M1_NAVIGATION_FAIL: " + label)
