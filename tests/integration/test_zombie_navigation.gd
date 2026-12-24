extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const ZombieScene := preload("res://game/zombies/zombie.tscn")
const NAV_GROUP := &"nav_test"

var _root: Node3D
var _service: NavigationService


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func _box(position: Vector3, size: Vector3, group := &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = position
	if group != &"":
		body.add_to_group(group)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_root.add_child(body)
	return body


func _nav_mesh(group: StringName, aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = group
	mesh.geometry_collision_mask = 2
	mesh.cell_size = 0.2
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.4
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 45.0
	mesh.filter_baking_aabb = aabb
	return mesh


func _add_service(group: StringName, aabb: AABB) -> void:
	var region := NavigationRegion3D.new()
	region.name = "GroundRegion"
	region.navigation_mesh = _nav_mesh(group, aabb)
	_root.add_child(region)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 20.0)


func _spawn_target(position: Vector3) -> Node3D:
	var target := Node3D.new()
	target.position = position
	target.add_to_group("player")
	_root.add_child(target)
	return target


func _spawn_zombie(position: Vector3) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false
	_root.add_child(zombie)
	return zombie


func _flat_distance(a: Node3D, b: Node3D) -> float:
	return (
		Vector2(
			a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z
		)
		. length()
	)


func test_chase_without_navmesh_uses_direct_steering() -> void:
	_box(Vector3(0.0, -0.5, 0.0), Vector3(30.0, 1.0, 30.0))
	var target := _spawn_target(Vector3(0.0, 0.1, 5.0))
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 0.0))
	await wait_physics_frames(90)
	assert_lt(_flat_distance(zombie, target), 3.0)


func test_zombie_goes_around_an_l_wall() -> void:
	_box(Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0), NAV_GROUP)
	_box(Vector3(0.0, 1.5, 2.0), Vector3(0.3, 3.0, 6.0), NAV_GROUP)
	_box(Vector3(2.0, 1.5, -1.0), Vector3(4.0, 3.0, 0.3), NAV_GROUP)
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	await _add_service(NAV_GROUP, aabb)
	var target := _spawn_target(Vector3(4.0, 0.1, 2.0))
	var zombie := _spawn_zombie(Vector3(-4.0, 0.05, 2.0))
	var arrived := false
	for frame in 360:
		await wait_physics_frames(1)
		if _flat_distance(zombie, target) < 2.0:
			arrived = true
			break
	assert_true(arrived)


func test_unreachable_target_stops_at_the_last_path_point() -> void:
	_box(Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0), NAV_GROUP)
	_box(Vector3(0.0, 1.5, 0.0), Vector3(0.3, 3.0, 10.0), NAV_GROUP)
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	await _add_service(NAV_GROUP, aabb)
	var target := _spawn_target(Vector3(4.0, 0.1, 0.0))
	var zombie := _spawn_zombie(Vector3(-4.0, 0.05, 0.0))
	await wait_physics_frames(10)
	var agent := zombie.get_node("NavigationAgent3D") as NavigationAgent3D
	assert_false(agent.is_target_reachable())
	var max_x := -999.0
	for frame in 240:
		await wait_physics_frames(1)
		max_x = maxf(max_x, zombie.global_position.x)
	assert_lt(max_x, -0.6)
	assert_lt(zombie.global_position.x, -1.0)
	assert_gt(zombie.global_position.x, -2.2)
	assert_lt(absf(zombie.velocity.x), 0.6)


func test_zombie_climbs_the_house_stairs() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var target := _spawn_target(Vector3(-3.0, 3.05, 0.0))
	var zombie := _spawn_zombie(Vector3(-7.0, 0.05, 0.0))
	var max_y := -999.0
	for frame in 900:
		await wait_physics_frames(1)
		max_y = maxf(max_y, zombie.global_position.y)
		if max_y > 2.5:
			break
	assert_gt(max_y, 2.5)


func test_zombie_falls_into_the_well_and_climbs_out_by_the_ramp() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var zombie := _spawn_zombie(Vector3(7.0, 0.5, -2.5))
	var saw_fall := false
	var saw_trapped := false
	var exited := false
	var final_position := Vector3.ZERO
	for frame in 900:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.FALL:
			saw_fall = true
		if zombie.state == Zombie.State.TRAPPED:
			saw_trapped = true
		if saw_trapped and zombie.state == Zombie.State.CHASE:
			exited = true
			final_position = zombie.global_position
			break
	assert_true(saw_fall)
	assert_true(saw_trapped)
	assert_true(exited)
	var exit_offset := Vector2(final_position.x - 6.1, final_position.z + 5.0)
	assert_lt(exit_offset.length(), 2.0)


func test_fall_outside_the_well_returns_to_chase() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var zombie := _spawn_zombie(Vector3(0.0, 2.5, 5.0))
	var saw_fall := false
	var trapped := false
	var landed := false
	for frame in 300:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.FALL:
			saw_fall = true
		if zombie.state == Zombie.State.TRAPPED:
			trapped = true
		if saw_fall and zombie.state == Zombie.State.CHASE:
			landed = true
			break
	assert_true(saw_fall)
	assert_false(trapped)
	assert_true(landed)


func _spawn_house_world() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var window := house.get_node("Thresholds/WindowLower") as HouseWindow
	window.interact(null)
	await wait_physics_frames(3)


func test_zombie_crosses_the_window_link_into_the_house() -> void:
	await _spawn_house_world()
	var target := _spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw_traverse := false
	for frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
		if saw_traverse and zombie.state == Zombie.State.CHASE and zombie.global_position.x < -0.5:
			break
	assert_true(saw_traverse)
	assert_lt(zombie.global_position.x, -0.5)
	await wait_physics_frames(5)
	var shape := zombie.get_node("CollisionShape3D") as CollisionShape3D
	assert_false(shape.disabled)
	assert_true(zombie.is_on_floor())


func test_damage_mid_traverse_restores_collision_at_the_exit() -> void:
	await _spawn_house_world()
	var target := _spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw := false
	for frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw = true
			break
	assert_true(saw)
	zombie.take_damage(10.0, Vector3.ZERO, 0.5)
	assert_eq(zombie.state, Zombie.State.STAGGER)
	assert_null(zombie._traverse_tween)
	var shape := zombie.get_node("CollisionShape3D") as CollisionShape3D
	await wait_physics_frames(2)
	assert_false(shape.disabled)
	var offset := Vector2(zombie.global_position.x + 1.0, zombie.global_position.z + 1.4)
	assert_lt(offset.length(), 0.6)


func test_death_mid_traverse_does_not_leave_a_ghost() -> void:
	await _spawn_house_world()
	var target := _spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw := false
	for frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw = true
			break
	assert_true(saw)
	zombie.take_damage(100.0, Vector3.ZERO, 0.0)
	assert_eq(zombie.state, Zombie.State.DEAD)
	assert_false(zombie.is_in_group("zombies"))
	var shape := zombie.get_node("CollisionShape3D") as CollisionShape3D
	await wait_physics_frames(2)
	assert_true(shape.disabled)
	var offset := Vector2(zombie.global_position.x + 1.0, zombie.global_position.z + 1.4)
	assert_lt(offset.length(), 0.6)
