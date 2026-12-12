extends GutTest

const CameraRigScene := preload("res://game/player/player_camera_rig.tscn")


func _spawn_rig() -> PlayerCameraRig:
	var rig: PlayerCameraRig = CameraRigScene.instantiate()
	add_child_autofree(rig)
	return rig


func _add_wall(position: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 4.0, 0.2)
	shape.shape = box
	body.add_child(shape)
	body.position = position
	add_child_autofree(body)


func test_starts_in_first_person() -> void:
	var rig := _spawn_rig()
	assert_eq(rig.mode, PlayerCameraRig.Mode.FIRST_PERSON)
	assert_almost_eq(rig.spring_arm.spring_length, 0.0, 0.001)


func test_toggle_switches_to_third_person() -> void:
	var rig := _spawn_rig()
	watch_signals(rig)
	rig.toggle_mode()
	assert_eq(rig.mode, PlayerCameraRig.Mode.THIRD_PERSON)
	assert_almost_eq(rig.spring_arm.spring_length, 3.0, 0.001)
	assert_signal_emitted_with_parameters(rig, "mode_changed", [PlayerCameraRig.Mode.THIRD_PERSON])


func test_toggle_returns_to_first_person() -> void:
	var rig := _spawn_rig()
	rig.toggle_mode()
	rig.toggle_mode()
	assert_eq(rig.mode, PlayerCameraRig.Mode.FIRST_PERSON)
	assert_almost_eq(rig.spring_arm.spring_length, 0.0, 0.001)


func test_add_look_rotates_yaw() -> void:
	var rig := _spawn_rig()
	rig.add_look(Vector2(100.0, 0.0))
	assert_almost_eq(rig.get_yaw(), -100.0 * rig.mouse_sensitivity, 0.001)


func test_add_look_clamps_pitch() -> void:
	var rig := _spawn_rig()
	var limit := deg_to_rad(rig.pitch_limit_deg)
	rig.add_look(Vector2(0.0, -100000.0))
	assert_almost_eq(rig.pitch_pivot.rotation.x, limit, 0.001)
	rig.add_look(Vector2(0.0, 100000.0))
	assert_almost_eq(rig.pitch_pivot.rotation.x, -limit, 0.001)


func test_toggle_preserves_yaw_and_pitch() -> void:
	var rig := _spawn_rig()
	rig.add_look(Vector2(40.0, -30.0))
	var yaw := rig.get_yaw()
	var pitch := rig.pitch_pivot.rotation.x
	rig.toggle_mode()
	assert_almost_eq(rig.get_yaw(), yaw, 0.001)
	assert_almost_eq(rig.pitch_pivot.rotation.x, pitch, 0.001)


func test_spring_arm_shortens_against_wall() -> void:
	var rig := _spawn_rig()
	_add_wall(Vector3(0.0, 0.0, 2.0))
	rig.set_mode(PlayerCameraRig.Mode.THIRD_PERSON)
	await wait_physics_frames(2)
	assert_lt(rig.spring_arm.get_hit_length(), 2.5)
