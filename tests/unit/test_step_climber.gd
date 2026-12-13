extends GutTest


func test_zero_motion_does_not_move_body() -> void:
	var body: CharacterBody3D = add_child_autofree(CharacterBody3D.new())
	var start := body.global_position
	assert_false(StepClimber.try_step_up(body, Vector3.ZERO, 0.25, 0.4))
	assert_eq(body.global_position, start)
