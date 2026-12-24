extends GutTest

var _root: Node3D
var _owner: Node3D
var _perception: ZombiePerception


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_owner = Node3D.new()
	_owner.position = Vector3.ZERO
	_root.add_child(_owner)
	_perception = ZombiePerception.new()
	_owner.add_child(_perception)


func _make_target(at: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	body.add_to_group("player")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.8, 0.6)
	shape.shape = box
	shape.position = Vector3(0, 0.9, 0)
	body.add_child(shape)
	_root.add_child(body)
	return body


func _make_wall(at: Vector3, size: Vector3, layer := 2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_root.add_child(body)
	return body


func _direction_at_degrees(angle_deg: float, distance: float) -> Vector3:
	var radians := deg_to_rad(angle_deg)
	return Vector3(-sin(radians), 0.0, -cos(radians)) * distance


func test_default_exports_match_contract() -> void:
	assert_true(_perception.enabled)
	assert_eq(_perception.sight_range, 14.0)
	assert_eq(_perception.fov_degrees, 110.0)
	assert_eq(_perception.vertical_tolerance, 3.5)
	assert_eq(_perception.eye_height, 1.6)
	assert_eq(_perception.target_height, 1.6)
	assert_eq(_perception.memory_duration, 4.0)
	assert_eq(_perception.search_duration, 3.0)
	assert_eq(_perception.check_interval, 0.2)
	assert_eq(_perception.vision_mask, 1 | 2 | 32)


func test_sees_target_in_front_with_clear_line() -> void:
	_make_target(Vector3(0, 0, -5))
	await wait_physics_frames(2)
	assert_true(_perception.check_now())
	assert_true(_perception.can_see)
	assert_true(_perception.has_seen)
	assert_lt(_perception.last_seen_position.distance_to(Vector3(0, 0, -5)), 0.001)
	assert_almost_eq(_perception.memory_left, 4.0, 0.001)


func test_target_beyond_range_is_not_seen() -> void:
	_make_target(Vector3(0, 0, -15))
	await wait_physics_frames(2)
	assert_false(_perception.check_now())
	assert_false(_perception.can_see)
	assert_false(_perception.has_seen)


func test_target_outside_cone_is_not_seen() -> void:
	var target := _make_target(_direction_at_degrees(60.0, 6.0))
	await wait_physics_frames(2)
	assert_false(_perception.check_now())
	target.position = _direction_at_degrees(50.0, 6.0)
	await wait_physics_frames(2)
	assert_true(_perception.check_now())


func test_vertical_tolerance_rejects_far_height() -> void:
	var target := _make_target(Vector3(0, 4.0, -5))
	await wait_physics_frames(2)
	assert_false(_perception.check_now())
	target.position = Vector3(0, 1.5, -5)
	await wait_physics_frames(2)
	assert_true(_perception.check_now())


func test_wall_blocks_line_of_sight() -> void:
	_make_target(Vector3(0, 0, -5))
	var wall := _make_wall(Vector3(0, 1.5, -2.5), Vector3(2, 3, 0.2))
	await wait_physics_frames(2)
	assert_false(_perception.check_now())
	wall.collision_layer = 0
	await wait_physics_frames(2)
	assert_true(_perception.check_now())


func test_curtain_layer_blocks_vision() -> void:
	_make_target(Vector3(0, 0, -5))
	var wall := _make_wall(Vector3(0, 1.5, -2.5), Vector3(2, 3, 0.2), 32)
	await wait_physics_frames(2)
	assert_false(_perception.check_now())
	wall.collision_layer = 0
	await wait_physics_frames(2)
	assert_true(_perception.check_now())


func test_memory_decays_and_expires_without_sight() -> void:
	_perception.check_interval = 0.05
	_perception.memory_duration = 0.3
	var target := _make_target(Vector3(0, 0, -5))
	await wait_physics_frames(2)
	assert_true(_perception.check_now())
	target.position = Vector3(0, 0, -20)
	await wait_seconds(0.1)
	assert_false(_perception.can_see)
	assert_true(_perception.has_seen)
	assert_lt(_perception.memory_left, 0.3)
	assert_gt(_perception.memory_left, 0.0)
	assert_lt(_perception.last_seen_position.distance_to(Vector3(0, 0, -5)), 0.001)
	await wait_seconds(0.4)
	assert_eq(_perception.memory_left, 0.0)
	assert_true(_perception.has_seen)


func test_disabled_reports_can_see_true_without_touching_memory() -> void:
	var target := _make_target(Vector3(0, 0, -20))
	await wait_physics_frames(2)
	assert_false(_perception.check_now())
	_perception.enabled = false
	assert_true(_perception.can_see)
	assert_true(_perception.check_now())
	await wait_physics_frames(10)
	assert_true(_perception.can_see)
	assert_false(_perception.has_seen)
	assert_eq(_perception.memory_left, 0.0)
	assert_eq(_perception.last_seen_position, Vector3.ZERO)
	target.position = Vector3(0, 0, -5)
	_perception.enabled = true
	await wait_physics_frames(2)
	assert_true(_perception.check_now())
	target.position = Vector3(0, 0, -20)
	_perception.enabled = false
	await wait_seconds(0.2)
	assert_eq(_perception.memory_left, 4.0)
	assert_true(_perception.can_see)
	assert_lt(_perception.last_seen_position.distance_to(Vector3(0, 0, -5)), 0.001)


func test_periodic_check_sees_without_manual_call() -> void:
	_make_target(Vector3(0, 0, -5))
	await wait_seconds(0.3)
	assert_true(_perception.can_see)
	assert_true(_perception.has_seen)
