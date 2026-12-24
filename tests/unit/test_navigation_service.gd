extends GutTest

const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const GROUP := &"nav_test"


func _make_root() -> Node3D:
	var root := Node3D.new()
	add_child_autofree(root)
	return root


func _nav_mesh(source_group: StringName, aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = source_group
	mesh.geometry_collision_mask = 2
	mesh.cell_size = 0.2
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.4
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 45.0
	mesh.filter_baking_aabb = aabb
	return mesh


func _box(parent: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = position
	body.add_to_group(GROUP)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


func _add_region(root: Node3D, region_name: String, aabb: AABB) -> NavigationRegion3D:
	var region := NavigationRegion3D.new()
	region.name = region_name
	region.navigation_mesh = _nav_mesh(GROUP, aabb)
	root.add_child(region)
	return region


func _add_flat(root: Node3D) -> NavigationRegion3D:
	_box(root, Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0))
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	return _add_region(root, "GroundRegion", aabb)


func _add_wall_and_link(root: Node3D) -> void:
	_box(root, Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0))
	_box(root, Vector3(0.0, 1.5, 0.0), Vector3(0.3, 3.0, 10.0))
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	_add_region(root, "GroundRegion", aabb)
	var link := NavigationLink3D.new()
	link.name = "WindowPatioLink"
	link.start_position = Vector3(-1.2, 0.1, 0.0)
	link.end_position = Vector3(1.2, 0.1, 0.0)
	link.bidirectional = true
	link.enabled = false
	root.add_child(link)


func _path_length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func test_default_navigation_cell_size_is_twenty_centimeters() -> void:
	var value := float(ProjectSettings.get_setting("navigation/3d/default_cell_size", 0.25))
	assert_almost_eq(value, 0.2, 0.001)


func test_navigation_ready_emits_once_and_bakes_a_flat_region() -> void:
	var root := _make_root()
	_add_flat(root)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	watch_signals(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	await wait_physics_frames(10)
	assert_signal_emit_count(service, "navigation_ready", 1)
	var from := Vector3(-2.0, 0.1, 0.0)
	var to := Vector3(2.0, 0.1, 0.0)
	assert_gt(service.find_path(from, to).size(), 0)
	assert_true(service.is_reachable(from, to))
	await service.wait_until_ready()
	assert_true(service.is_reachable(from, to))


func test_wall_blocks_the_path_until_the_link_is_enabled() -> void:
	var root := _make_root()
	_add_wall_and_link(root)
	var service: NavigationService = ServiceScript.new()
	service.register_region(root.get_node("GroundRegion") as NavigationRegion3D, &"ground")
	service.register_link(root.get_node("WindowPatioLink") as NavigationLink3D, &"window_patio")
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var from := Vector3(-3.0, 0.1, 0.0)
	var to := Vector3(3.0, 0.1, 0.0)
	assert_false(service.is_reachable(from, to))
	service.set_link_enabled(&"window_patio", true)
	await wait_physics_frames(3)
	assert_true(service.is_reachable(from, to))
	assert_gt(service.find_path(from, to).size(), 2)


func test_set_link_cost_keeps_the_link_route() -> void:
	var root := _make_root()
	_add_wall_and_link(root)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var from := Vector3(-3.0, 0.1, 0.0)
	var to := Vector3(3.0, 0.1, 0.0)
	service.set_link_enabled(&"window_patio", true)
	await wait_physics_frames(3)
	var before := service.find_path(from, to)
	service.set_link_cost(&"window_patio", 3.0)
	await wait_physics_frames(3)
	var after := service.find_path(from, to)
	assert_almost_eq(_path_length(after), _path_length(before), 0.01)
	assert_true(service.is_reachable(from, to))


func test_is_link_enabled_at_requires_enabled_link_and_matching_endpoints() -> void:
	var root := _make_root()
	_add_wall_and_link(root)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var start := Vector3(-1.2, 0.1, 0.0)
	var end := Vector3(1.2, 0.1, 0.0)
	assert_false(service.is_link_enabled_at(start, end))
	service.set_link_enabled(&"window_patio", true)
	assert_true(service.is_link_enabled_at(start, end))
	assert_true(service.is_link_enabled_at(end, start))
	assert_true(
		service.is_link_enabled_at(start + Vector3(0.2, 0.1, -0.2), end + Vector3(-0.2, 0.0, 0.2))
	)
	assert_false(service.is_link_enabled_at(start + Vector3(1.0, 0.0, 0.0), end))
	assert_false(service.is_link_enabled_at(Vector3.ZERO, Vector3(5.0, 0.0, 5.0)))
	service.set_link_enabled(&"window_patio", false)
	assert_false(service.is_link_enabled_at(start, end))


func test_is_link_enabled_at_uses_link_global_transform() -> void:
	var root := _make_root()
	var parent := Node3D.new()
	parent.position = Vector3(5.0, 0.0, -3.0)
	root.add_child(parent)
	var link := NavigationLink3D.new()
	link.name = "RopeLink"
	link.start_position = Vector3(-1.0, 0.1, 0.0)
	link.end_position = Vector3(1.0, 0.1, 0.0)
	link.enabled = true
	parent.add_child(link)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	assert_true(service.is_link_enabled_at(Vector3(4.0, 0.1, -3.0), Vector3(6.0, 0.1, -3.0)))
	assert_true(service.is_link_enabled_at(Vector3(6.0, 0.1, -3.0), Vector3(4.0, 0.1, -3.0)))
	assert_false(service.is_link_enabled_at(Vector3(-1.0, 0.1, 0.0), Vector3(1.0, 0.1, 0.0)))


func test_mark_region_dirty_rebakes_and_changes_the_route() -> void:
	var root := _make_root()
	_box(root, Vector3(0.0, -0.15, 0.0), Vector3(12.0, 0.3, 10.0))
	var blocker := _box(root, Vector3(0.0, 0.6, -1.5), Vector3(0.3, 1.2, 4.0))
	var aabb := AABB(Vector3(-6.5, -1.0, -5.5), Vector3(13.0, 4.0, 11.0))
	_add_region(root, "GroundRegion", aabb)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var from := Vector3(-2.0, 0.1, -3.0)
	var to := Vector3(2.0, 0.1, -3.0)
	var blocked := _path_length(service.find_path(from, to))
	assert_almost_eq(blocked, 4.41, 0.3)
	blocker.collision_layer = 0
	watch_signals(service)
	service.mark_region_dirty(&"ground")
	await wait_for_signal(service.region_rebaked, 10.0)
	assert_signal_emit_count(service, "region_rebaked", 1)
	await wait_physics_frames(4)
	var clear := _path_length(service.find_path(from, to))
	assert_almost_eq(clear, 4.0, 0.5)
	assert_gt(blocked - clear, 0.3)
