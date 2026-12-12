extends GutTest


func test_forward_at_zero_yaw() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(0.0, -1.0), 0.0)
	assert_almost_eq(direction.x, 0.0, 0.001)
	assert_almost_eq(direction.y, 0.0, 0.001)
	assert_almost_eq(direction.z, -1.0, 0.001)


func test_right_at_zero_yaw() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(1.0, 0.0), 0.0)
	assert_almost_eq(direction.x, 1.0, 0.001)
	assert_almost_eq(direction.z, 0.0, 0.001)


func test_forward_at_quarter_turn() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(0.0, -1.0), PI / 2.0)
	assert_almost_eq(direction.x, -1.0, 0.001)
	assert_almost_eq(direction.z, 0.0, 0.001)


func test_diagonal_is_normalized() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(1.0, -1.0), 0.0)
	assert_almost_eq(direction.length(), 1.0, 0.001)
	assert_almost_eq(direction.x, 0.7071, 0.001)
	assert_almost_eq(direction.z, -0.7071, 0.001)


func test_zero_input_returns_zero() -> void:
	assert_eq(PlayerMotion.direction_from_input(Vector2.ZERO, 0.0), Vector3.ZERO)


func test_horizontal_velocity_scales_by_speed() -> void:
	var velocity := PlayerMotion.horizontal_velocity(Vector3(0.0, 0.0, -1.0), 4.0)
	assert_eq(velocity, Vector3(0.0, 0.0, -4.0))


func test_gravity_accumulates() -> void:
	assert_almost_eq(PlayerMotion.apply_gravity(0.0, 9.8, 0.5), -4.9, 0.001)


func test_jump_allowed_only_on_floor_and_just_pressed() -> void:
	assert_true(PlayerMotion.is_jump_allowed(true, true))
	assert_false(PlayerMotion.is_jump_allowed(true, false))
	assert_false(PlayerMotion.is_jump_allowed(false, true))
	assert_false(PlayerMotion.is_jump_allowed(false, false))
