extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")


func before_each() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")
	Input.action_release("run")


func after_each() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")
	Input.action_release("run")


func _add_box(size: Vector3, position: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = position
	add_child_autofree(body)


func _spawn_player(position: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = position
	add_child_autofree(player)
	return player


func test_player_lands_on_floor() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	var player := _spawn_player(Vector3(0.0, 1.5, 0.0))
	await wait_physics_frames(60)
	assert_true(player.is_on_floor())
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


func test_player_climbs_low_step() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	_add_box(Vector3(20.0, 0.2, 10.0), Vector3(0.0, 0.1, -4.0))
	var player := _spawn_player(Vector3(0.0, 0.05, 2.0))
	Input.action_press("move_forward")
	await wait_physics_frames(60)
	Input.action_release("move_forward")
	assert_almost_eq(player.global_position.y, 0.2, 0.05)
	assert_lt(player.global_position.z, 1.0)


func test_player_does_not_climb_tall_step() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	_add_box(Vector3(20.0, 0.5, 10.0), Vector3(0.0, 0.25, -4.0))
	var player := _spawn_player(Vector3(0.0, 0.05, 2.0))
	Input.action_press("move_forward")
	await wait_physics_frames(60)
	Input.action_release("move_forward")
	assert_lt(player.global_position.y, 0.1)
	assert_gt(player.global_position.z, 0.9)


func test_sprint_drains_stamina() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	var player := _spawn_player(Vector3(0.0, 0.05, 0.0))
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	assert_eq(stats.stamina, stats.max_stamina)
	Input.action_press("move_forward")
	Input.action_press("run")
	await wait_physics_frames(30)
	Input.action_release("run")
	Input.action_release("move_forward")
	assert_lt(stats.stamina, stats.max_stamina)
