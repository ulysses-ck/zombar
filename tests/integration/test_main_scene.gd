extends GutTest

const MainScene := preload("res://game/main.tscn")


func _spawn_main() -> Node3D:
	var main: Node3D = MainScene.instantiate()
	add_child_autofree(main)
	return main


func test_no_zombies_spawn_before_navigation_is_ready() -> void:
	var main := _spawn_main()
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 0)
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	await wait_physics_frames(5)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)


func test_main_boots_with_house_hud_and_first_wave() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	await wait_physics_frames(5)
	assert_not_null(main.get_node_or_null("House"))
	assert_null(main.get_node_or_null("GrayboxRoom"))
	assert_not_null(main.get_node_or_null("HUD"))
	assert_not_null(main.get_node_or_null("HUD/Root/PromptLabel"))
	assert_not_null(main.get_node_or_null("Player/SurvivalStats"))
	assert_not_null(main.get_node_or_null("Player/PlayerCombat"))
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)
	Engine.time_scale = 1.0


func test_every_spawn_marker_has_a_path_to_the_player() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	var horde := main.get_node("HordeDirector") as HordeDirector
	var player := main.get_node("Player") as PlayerController
	var markers: Array[Marker3D] = []
	for child in horde.get_children():
		if child is Marker3D:
			markers.append(child as Marker3D)
	assert_eq(markers.size(), 6)
	for marker in markers:
		var path := navigation.find_path(marker.global_position, player.global_position)
		assert_gt(path.size(), 0)
		assert_true(navigation.is_reachable(marker.global_position, player.global_position))


func _nearest_point(from: Vector3, points: Array[Marker3D]) -> Vector3:
	var best := from
	var best_distance := INF
	for marker in points:
		var offset := Vector2(marker.global_position.x - from.x, marker.global_position.z - from.z)
		if offset.length() < best_distance:
			best_distance = offset.length()
			best = marker.global_position
	return best


func test_first_wave_anchors_at_nearest_siege_points() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	await wait_physics_frames(2)
	var house := main.get_node("House") as House
	var points: Array[Marker3D] = []
	for child in house.get_node("SiegePoints").get_children():
		if child is Marker3D and child.is_in_group("siege_point"):
			points.append(child as Marker3D)
	assert_eq(points.size(), 6)
	var horde := main.get_node("HordeDirector") as HordeDirector
	var spawns: Array[Marker3D] = []
	for child in horde.get_children():
		if child is Marker3D:
			spawns.append(child as Marker3D)
	assert_eq(spawns.size(), 6)
	var zombies := get_tree().get_nodes_in_group("zombies")
	assert_eq(zombies.size(), 3)
	for node in zombies:
		var zombie := node as Zombie
		var nearest_spawn := _nearest_point(zombie.global_position, spawns)
		var expected := _nearest_point(nearest_spawn, points)
		assert_lt(zombie.get_siege_anchor().distance_to(expected), 0.01)


func test_main_wires_interaction_prompt_to_hud() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	var sensor := main.get_node("Player/InteractionSensor") as InteractionSensor
	var label := main.get_node("HUD/Root/PromptLabel") as Label
	assert_false(label.visible)
	sensor.prompt_changed.emit("Open door")
	assert_true(label.visible)
	assert_eq(label.text, "[E] Open door")
	sensor.prompt_changed.emit("")
	assert_false(label.visible)
