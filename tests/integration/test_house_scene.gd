extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")

var _root: Node3D
var _house: House
var _service: NavigationService


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func after_each() -> void:
	Engine.time_scale = 1.0


func _spawn_world(with_service := true) -> void:
	_house = HouseScene.instantiate()
	_root.add_child(_house)
	if with_service:
		_service = ServiceScript.new()
		_root.add_child(_service)
		await wait_for_signal(_service.navigation_ready, 20.0)


func _path_length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_house_builds_graybox_geometry_regions_and_marks() -> void:
	await _spawn_world(false)
	assert_not_null(_house.get_node_or_null("GroundRegion"))
	assert_not_null(_house.get_node_or_null("UpperRegion"))
	assert_not_null(_house.get_node_or_null("PatioRegion"))
	assert_not_null(_house.get_node_or_null("Links/WindowPatioLink"))
	var well := _house.get_node_or_null("WellVolume") as Area3D
	assert_not_null(well)
	if well == null:
		return
	assert_true(well.is_in_group(&"well_volume"))
	assert_eq(well.collision_mask, 4)
	assert_not_null(well.get_node_or_null("ExitPoint"))
	var geometry := _house.get_node("Geometry")
	var statics := 0
	var meshes := 0
	for child in geometry.get_children():
		if child is StaticBody3D:
			statics += 1
			assert_eq((child as StaticBody3D).collision_layer, 2)
		elif child is MeshInstance3D:
			meshes += 1
	assert_eq(statics, 39)
	assert_eq(meshes, 10)
	var piece := geometry.get_node_or_null("RebakePiece") as StaticBody3D
	assert_not_null(piece)
	if piece == null:
		return
	assert_eq(piece.collision_layer, 2)


func test_house_has_interior_lights_on_both_floors() -> void:
	await _spawn_world(false)
	var lights := _house.get_node_or_null("Lights")
	assert_not_null(lights)
	if lights == null:
		return
	var ground_lit := false
	var upper_lit := false
	for child in lights.get_children():
		if not (child is OmniLight3D):
			continue
		var light := child as OmniLight3D
		assert_true(light.visible)
		assert_gt(light.light_color.r, light.light_color.b)
		assert_gte(light.light_energy, 1.0)
		assert_gte(light.omni_range, 8.0)
		var position := light.position
		assert_gt(position.x, -14.0)
		assert_lt(position.x, 0.0)
		assert_gt(position.z, -8.0)
		assert_lt(position.z, 2.0)
		if position.y > 0.2 and position.y < 3.0:
			ground_lit = true
		elif position.y > 3.0 and position.y < 5.9:
			upper_lit = true
	assert_true(ground_lit, "ground floor needs an interior light")
	assert_true(upper_lit, "upper floor needs an interior light")


func test_house_routes_reach_the_upper_floor_and_the_well_exit() -> void:
	await _spawn_world()
	var ground := Vector3(-7.0, 0.1, 0.0)
	var upper := Vector3(-3.0, 3.1, 0.0)
	var up_path := _service.find_path(ground, upper)
	assert_gt(up_path.size(), 10)
	assert_almost_eq(_path_length(up_path), 21.6, 1.5)
	assert_almost_eq(up_path[up_path.size() - 1].y, 3.5, 0.2)
	assert_true(_service.is_reachable(ground, upper))
	var well_bottom := Vector3(7.0, -1.4, -2.5)
	var exit := Vector3(6.1, 0.1, -5.0)
	var exit_path := _service.find_path(well_bottom, exit)
	assert_gt(exit_path.size(), 4)
	assert_almost_eq(_path_length(exit_path), 4.3, 1.0)
	assert_true(_service.is_reachable(well_bottom, exit))


func test_window_link_shortens_the_route_from_the_patio() -> void:
	await _spawn_world()
	var from := Vector3(3.0, 0.1, -1.4)
	var to := Vector3(-2.0, 0.1, -1.4)
	var blocked := _service.find_path(from, to)
	assert_gt(blocked.size(), 1)
	assert_almost_eq(_path_length(blocked), 4.05, 0.5)
	assert_false(_service.is_reachable(from, to))
	assert_gt(_flat_distance(blocked[blocked.size() - 1], to), 1.5)
	var window := _house.get_node("Thresholds/WindowLower") as HouseWindow
	window.interact(null)
	await wait_physics_frames(3)
	assert_true((_house.get_node("Links/WindowPatioLink") as NavigationLink3D).enabled)
	var opened := _service.find_path(from, to)
	assert_gt(opened.size(), 3)
	assert_almost_eq(_path_length(opened), 6.35, 0.6)
	assert_true(_service.is_reachable(from, to))
	window.interact(null)
	await wait_physics_frames(3)
	assert_false(_service.is_reachable(from, to))
	assert_almost_eq(_path_length(_service.find_path(from, to)), 4.05, 0.5)


func test_toggle_rebake_piece_reroutes_the_patio() -> void:
	await _spawn_world()
	var from := Vector3(0.0, 0.1, -3.0)
	var to := Vector3(5.0, 0.1, -3.0)
	var blocked := _path_length(_service.find_path(from, to))
	assert_almost_eq(blocked, 6.9, 0.8)
	_house.toggle_rebake_piece()
	await wait_for_signal(_service.region_rebaked, 10.0)
	await wait_physics_frames(4)
	var clear := _path_length(_service.find_path(from, to))
	assert_almost_eq(clear, 4.6, 0.8)
	assert_gt(blocked - clear, 1.5)
	_house.toggle_rebake_piece()
	await wait_for_signal(_service.region_rebaked, 10.0)
	await wait_physics_frames(4)
	assert_almost_eq(_path_length(_service.find_path(from, to)), 6.9, 0.8)


func test_f3_echo_and_repeat_do_not_flip_the_piece_twice() -> void:
	await _spawn_world(false)
	var piece := _house.get_node("Geometry/RebakePiece") as StaticBody3D
	var before := piece.collision_layer
	var echo := InputEventKey.new()
	echo.physical_keycode = KEY_F3
	echo.pressed = true
	echo.echo = true
	_house._unhandled_input(echo)
	assert_eq(piece.collision_layer, before)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F3
	press.pressed = true
	_house._unhandled_input(press)
	assert_ne(piece.collision_layer, before)
