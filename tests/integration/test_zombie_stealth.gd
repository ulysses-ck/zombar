extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const ZombieScene := preload("res://game/zombies/zombie.tscn")
const CurtainScene := preload("res://game/interaction/curtain.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const NAV_GROUP := &"nav_test"

var _root: Node3D


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func _add_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = Vector3(0.0, -0.5, 0.0)
	body.add_to_group(NAV_GROUP)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30.0, 1.0, 30.0)
	shape.shape = box
	body.add_child(shape)
	_root.add_child(body)


func _spawn_player(at: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = at
	add_child_autofree(player)
	return player


func _spawn_zombie(at: Vector3, yaw := 0.0, speed := 4.2) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = at
	zombie.rotation.y = yaw
	zombie.speed = speed
	add_child_autofree(zombie)
	return zombie


func _spawn_tuned_zombie(
	at: Vector3,
	yaw: float,
	speed: float,
	memory_duration: float,
	search_duration: float,
	check_interval: float
) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = at
	zombie.rotation.y = yaw
	zombie.speed = speed
	var perception := zombie.get_node("ZombiePerception") as ZombiePerception
	perception.memory_duration = memory_duration
	perception.search_duration = search_duration
	perception.check_interval = check_interval
	add_child_autofree(zombie)
	return zombie


func _add_curtain(at: Vector3) -> Curtain:
	var curtain: Curtain = CurtainScene.instantiate()
	curtain.position = at
	_root.add_child(curtain)
	return curtain


func _wait_for_state(zombie: Zombie, state: Zombie.State, max_frames := 240) -> bool:
	for frame in max_frames:
		await wait_physics_frames(1)
		if zombie.state == state:
			return true
	return false


func _nav_mesh(aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = NAV_GROUP
	mesh.geometry_collision_mask = 2
	mesh.cell_size = 0.2
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.4
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 45.0
	mesh.filter_baking_aabb = aabb
	return mesh


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_zombie_born_in_siege_enters_chase_on_first_tick() -> void:
	_add_floor()
	_spawn_player(Vector3(0, 0.05, -4))
	var zombie := _spawn_zombie(Vector3(0, 0.05, 0))
	assert_eq(zombie.state, Zombie.State.SIEGE)
	await wait_physics_frames(1)
	assert_eq(zombie.state, Zombie.State.CHASE)


func test_blind_zombie_sieges_around_anchor_without_search() -> void:
	_add_floor()
	var region := NavigationRegion3D.new()
	region.name = "GroundRegion"
	region.navigation_mesh = _nav_mesh(AABB(Vector3(-15.5, -1.0, -15.5), Vector3(31.0, 4.0, 31.0)))
	_root.add_child(region)
	var service: NavigationService = ServiceScript.new()
	_root.add_child(service)
	await wait_for_signal(service.navigation_ready, 20.0)
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = Vector3(-5, 0.05, 0)
	zombie.set_siege_anchor(Vector3(5, 0, 0))
	add_child_autofree(zombie)
	assert_eq(zombie.state, Zombie.State.SIEGE)
	assert_lt(zombie.get_siege_anchor().distance_to(Vector3(5, 0, 0)), 0.001)
	var saw_search_or_chase := false
	for frame in 300:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.SEARCH or zombie.state == Zombie.State.CHASE:
			saw_search_or_chase = true
	assert_false(saw_search_or_chase)
	assert_eq(zombie.state, Zombie.State.SIEGE)
	assert_gt(zombie.global_position.distance_to(Vector3(-5, 0, 0)), 1.5)
	assert_lte(_flat_distance(zombie.global_position, Vector3(5, 0, 0)), 7.0)
	var perception := zombie.get_node("ZombiePerception") as ZombiePerception
	assert_false(perception.has_seen)


func test_closing_curtain_loses_player_enters_search_and_reopen_reacquires() -> void:
	_add_floor()
	_spawn_player(Vector3(0, 0.05, -4))
	var curtain := _add_curtain(Vector3(0, 1.5, -2))
	var zombie := _spawn_tuned_zombie(Vector3(0, 0.05, 0), 0.0, 0.0, 0.3, 1.0, 0.05)
	var perception := zombie.get_node("ZombiePerception") as ZombiePerception
	var saw_chase := false
	for frame in 120:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.CHASE and perception.has_seen:
			saw_chase = true
			break
	assert_true(saw_chase)
	curtain.interact(null)
	var entered_search := await _wait_for_state(zombie, Zombie.State.SEARCH, 180)
	assert_true(entered_search)
	assert_false(perception.can_see)
	curtain.interact(null)
	var reacquired := await _wait_for_state(zombie, Zombie.State.CHASE, 120)
	assert_true(reacquired)


func test_windup_fails_if_curtain_closes_line_of_sight() -> void:
	_add_floor()
	var player := _spawn_player(Vector3(0, 0.05, 0))
	var stats := player.get_node("SurvivalStats") as SurvivalStats
	var curtain := _add_curtain(Vector3(0, 1.5, -0.6))
	var zombie := _spawn_zombie(Vector3(0, 0.05, -1.2), PI, 0.0)
	zombie.windup_duration = 0.3
	zombie.attack_cooldown = 1.0
	var perception := zombie.get_node("ZombiePerception") as ZombiePerception
	var entered_windup := await _wait_for_state(zombie, Zombie.State.WINDUP, 60)
	assert_true(entered_windup)
	curtain.interact(null)
	var entered_recover := await _wait_for_state(zombie, Zombie.State.RECOVER, 120)
	assert_true(entered_recover)
	assert_eq(stats.health, stats.max_health)
	assert_false(perception.check_now())


func test_player_rope_descent_is_visible_and_vulnerable() -> void:
	_add_floor()
	var player := _spawn_player(Vector3(2, 1.0, 0))
	var stats := player.get_node("SurvivalStats") as SurvivalStats
	var zombie := _spawn_zombie(Vector3(2, 0.05, 1.2), 0.0, 0.0)
	zombie.windup_duration = 0.05
	zombie.attack_cooldown = 0.05
	var perception := zombie.get_node("ZombiePerception") as ZombiePerception
	player.start_rope_descent(Vector3(2, 1.0, 0), Vector3(2, 0.1, 0), 0.7)
	var saw_visible := false
	var saw_damage := false
	for frame in 180:
		if not player.is_traversing():
			break
		assert_eq(player.collision_layer, 1)
		assert_eq(player.collision_mask, 0)
		if perception.can_see:
			saw_visible = true
		if stats.health < stats.max_health:
			saw_damage = true
		await wait_physics_frames(1)
	assert_false(player.is_traversing())
	assert_true(saw_visible)
	assert_true(saw_damage)
	assert_lt(stats.health, stats.max_health)
