extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const ZombieScene := preload("res://game/zombies/zombie.tscn")


func _add_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30.0, 1.0, 30.0)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0.0, -0.5, 0.0)
	add_child_autofree(body)


func _spawn_player(position: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = position
	add_child_autofree(player)
	return player


func _spawn_zombie(position: Vector3, speed: float = 4.2) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	zombie.speed = speed
	(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false
	add_child_autofree(zombie)
	return zombie


func test_zombie_chases_the_player() -> void:
	_add_floor()
	var player := _spawn_player(Vector3.ZERO)
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 5.0))
	await wait_physics_frames(90)
	var distance := (
		Vector2(
			zombie.global_position.x - player.global_position.x,
			zombie.global_position.z - player.global_position.z
		)
		. length()
	)
	assert_lt(distance, 3.0)


func test_zombie_attack_damages_the_player() -> void:
	_add_floor()
	var player := _spawn_player(Vector3.ZERO)
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, -1.2))
	zombie.windup_duration = 0.1
	zombie.attack_cooldown = 0.1
	await wait_seconds(0.6)
	assert_lt(stats.health, stats.max_health)


func test_death_removes_from_group_and_disables_collision() -> void:
	_add_floor()
	_spawn_player(Vector3.ZERO)
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 3.0))
	assert_true(zombie.is_in_group("zombies"))
	zombie.take_damage(100.0, Vector3.ZERO, 0.0)
	assert_eq(zombie.state, Zombie.State.DEAD)
	assert_false(zombie.is_in_group("zombies"))
	await wait_physics_frames(1)
	assert_true(zombie.get_node("CollisionShape3D").disabled)
	await wait_seconds(1.0)
	assert_false(is_instance_valid(zombie))


func test_zombie_turns_toward_player_with_gaze_mesh() -> void:
	_add_floor()
	var player := _spawn_player(Vector3.ZERO)
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 5.0))
	zombie.rotation.y = PI
	await wait_seconds(0.6)
	var gaze := zombie.get_node_or_null("Gaze") as MeshInstance3D
	assert_not_null(gaze)
	if gaze != null:
		assert_lt(gaze.position.z, -0.2)
		assert_eq(gaze.get_child_count(), 0)
	var forward := -zombie.global_transform.basis.z
	assert_gt(forward.dot(Vector3(0.0, 0.0, -1.0)), 0.95)
	assert_gt(zombie.global_position.distance_to(player.global_position), 0.7)
