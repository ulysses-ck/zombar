extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const ZombieScene := preload("res://game/zombies/zombie.tscn")
const PlayerScene := preload("res://game/player/player.tscn")

var _root: Node3D
var _house: House
var _service: NavigationService


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func _spawn_house_world() -> void:
	_house = HouseScene.instantiate()
	_root.add_child(_house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)


func _spawn_target(position: Vector3) -> Node3D:
	var target := Node3D.new()
	target.position = position
	target.add_to_group("player")
	_root.add_child(target)
	return target


func _spawn_zombie(position: Vector3, perception_enabled := false) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	if not perception_enabled:
		(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false
	_root.add_child(zombie)
	return zombie


func _spawn_player(position: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = position
	_root.add_child(player)
	return player


func _wait_for_state(zombie: Zombie, state: Zombie.State, max_frames := 240) -> bool:
	for _frame in max_frames:
		await wait_physics_frames(1)
		if zombie.state == state:
			return true
	return false


func test_closed_door_blocks_and_opening_allows_traverse() -> void:
	await _spawn_house_world()
	var from := Vector3(-7.0, 0.1, 3.6)
	var to := Vector3(-7.0, 0.1, -2.0)
	assert_false(_service.is_reachable(from, to))
	var door := _house.get_node("Thresholds/DoorSouth") as Door
	door.interact(null)
	await wait_physics_frames(3)
	assert_true((_house.get_node("Links/DoorSouthLink") as NavigationLink3D).enabled)
	assert_true(_service.is_reachable(from, to))
	_spawn_target(Vector3(-7.0, 0.1, -3.5))
	var zombie := _spawn_zombie(Vector3(-7.0, 0.05, 4.5))
	var saw_traverse := false
	for _frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
		if saw_traverse and zombie.state == Zombie.State.CHASE and zombie.global_position.z < 1.0:
			break
	assert_true(saw_traverse)
	assert_lt(zombie.global_position.z, 1.0)


func test_closed_window_blocks_and_opening_allows_traverse() -> void:
	await _spawn_house_world()
	var from := Vector3(3.0, 0.1, -1.4)
	var to := Vector3(-2.0, 0.1, -1.4)
	assert_false(_service.is_reachable(from, to))
	var window := _house.get_node("Thresholds/WindowLower") as HouseWindow
	window.interact(null)
	await wait_physics_frames(3)
	assert_true((_house.get_node("Links/WindowPatioLink") as NavigationLink3D).enabled)
	assert_true(_service.is_reachable(from, to))
	_spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw_traverse := false
	for _frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
		if saw_traverse and zombie.state == Zombie.State.CHASE and zombie.global_position.x < -0.5:
			break
	assert_true(saw_traverse)
	assert_lt(zombie.global_position.x, -0.5)


func test_search_zombie_crosses_enabled_link_and_resumes_search() -> void:
	await _spawn_house_world()
	var door := _house.get_node("Thresholds/DoorSouth") as Door
	door.swing_duration = 0.0
	door.interact(null)
	await wait_physics_frames(3)
	var player := _spawn_player(Vector3(-7.0, 0.1, -1.0))
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = Vector3(-7.0, 0.05, 4.6)
	zombie.speed = 2.0
	var perception := zombie.get_node("ZombiePerception") as ZombiePerception
	perception.memory_duration = 0.2
	perception.search_duration = 5.0
	perception.check_interval = 0.05
	_root.add_child(zombie)
	var saw_player := false
	for _frame in 60:
		await wait_physics_frames(1)
		if perception.has_seen and zombie.state == Zombie.State.CHASE:
			saw_player = true
			break
	assert_true(saw_player)
	player.global_position = Vector3(-7.0, 0.1, -25.0)
	var entered_search := await _wait_for_state(zombie, Zombie.State.SEARCH, 180)
	assert_true(entered_search)
	var saw_traverse := false
	var resumed := false
	for _frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
		if saw_traverse and zombie.state == Zombie.State.SEARCH:
			resumed = true
			break
	assert_true(saw_traverse)
	assert_true(resumed)
	assert_lt(zombie.global_position.z, 1.0)


func test_siege_zombie_crosses_enabled_link_and_resumes_siege() -> void:
	await _spawn_house_world()
	var door := _house.get_node("Thresholds/DoorSouth") as Door
	door.interact(null)
	await wait_physics_frames(3)
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = Vector3(-7.0, 0.05, 4.2)
	zombie.siege_radius = 0.6
	zombie.set_siege_anchor(Vector3(-7.0, 0.0, -1.0))
	_root.add_child(zombie)
	assert_eq(zombie.state, Zombie.State.SIEGE)
	assert_lt(zombie.get_siege_anchor().distance_to(Vector3(-7.0, 0.0, -1.0)), 0.01)
	var saw_traverse := false
	var saw_search := false
	var resumed_siege := false
	for _frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
		if zombie.state == Zombie.State.SEARCH:
			saw_search = true
		if saw_traverse and zombie.state == Zombie.State.SIEGE:
			resumed_siege = true
			break
	assert_true(saw_traverse)
	assert_true(resumed_siege)
	assert_false(saw_search)
	assert_false((zombie.get_node("ZombiePerception") as ZombiePerception).has_seen)
	assert_lt(zombie.global_position.z, 1.0)


func test_stale_link_reached_is_rejected_and_repaths() -> void:
	await _spawn_house_world()
	var door := _house.get_node("Thresholds/DoorSouth") as Door
	door.interact(null)
	await wait_physics_frames(3)
	_spawn_target(Vector3(-7.0, 0.1, -3.5))
	var zombie := _spawn_zombie(Vector3(-7.0, 0.05, 4.5))
	await wait_physics_frames(2)
	assert_eq(zombie.state, Zombie.State.CHASE)
	door.interact(null)
	await wait_physics_frames(3)
	var link := _house.get_node("Links/DoorSouthLink") as NavigationLink3D
	assert_false(link.enabled)
	var entry := link.to_global(link.start_position)
	var exit := link.to_global(link.end_position)
	zombie._on_link_reached({"link_entry_position": entry, "link_exit_position": exit})
	assert_eq(zombie.state, Zombie.State.CHASE)
	assert_null(zombie._traverse_tween)
	assert_false(zombie._has_path)
	assert_almost_eq(zombie._path_update_timer, 0.0, 0.001)
	assert_false((zombie.get_node("CollisionShape3D") as CollisionShape3D).disabled)
	await wait_physics_frames(2)
	assert_lt(zombie._agent.target_position.distance_to(Vector3(-7.0, 0.1, -3.5)), 0.6)
	var saw_traverse := false
	for _frame in 180:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
	assert_false(saw_traverse)
	assert_gt(zombie.global_position.z, 1.5)


func test_closing_window_while_zombie_approaches_does_not_cross() -> void:
	await _spawn_house_world()
	var window := _house.get_node("Thresholds/WindowLower") as HouseWindow
	window.interact(null)
	await wait_physics_frames(3)
	_spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	for _frame in 240:
		await wait_physics_frames(1)
		if zombie.global_position.x < 2.4:
			break
	assert_eq(zombie.state, Zombie.State.CHASE)
	window.interact(null)
	assert_false((_house.get_node("Links/WindowPatioLink") as NavigationLink3D).enabled)
	var saw_traverse := false
	for _frame in 240:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
	assert_false(saw_traverse)
	assert_gt(zombie.global_position.x, 0.3)
