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


func _spawn_player() -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(player)
	return player


func _spawn_still_zombie(position: Vector3) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	zombie.speed = 0.0
	(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false
	add_child_autofree(zombie)
	return zombie


func test_bat_hits_front_zombie_and_spends_stamina() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	combat.hitstop_enabled = false
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var front := _spawn_still_zombie(Vector3(0.0, 0.0, -2.0))
	var back := _spawn_still_zombie(Vector3(0.0, 0.0, 2.0))
	assert_true(combat.try_attack())
	await wait_seconds(0.2)
	assert_eq(front.health, 60.0)
	assert_eq(back.health, 100.0)
	assert_almost_eq(stats.stamina, 84.0, 0.01)


func test_shove_costs_more_stamina_and_staggers() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	combat.hitstop_enabled = false
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var front := _spawn_still_zombie(Vector3(0.0, 0.0, -2.0))
	assert_true(combat.try_shove())
	await wait_seconds(0.2)
	assert_eq(front.health, 95.0)
	assert_eq(front.state, Zombie.State.STAGGER)
	assert_almost_eq(stats.stamina, 76.0, 0.01)


func test_second_attack_is_blocked_by_cooldown() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	combat.hitstop_enabled = false
	assert_true(combat.try_attack())
	assert_false(combat.try_attack())


func test_attack_is_rejected_with_insufficient_stamina() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	combat.hitstop_enabled = false
	stats.spend_stamina(90.0)
	assert_false(combat.try_attack())
	assert_eq(stats.stamina, 10.0)
