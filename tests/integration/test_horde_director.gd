extends GutTest


func _add_spawn_point(parent: Node3D, position: Vector3) -> void:
	var marker := Marker3D.new()
	marker.position = position
	parent.add_child(marker)


func test_spawns_three_then_three_then_two_then_two() -> void:
	var director: HordeDirector = HordeDirector.new()
	for index in 6:
		_add_spawn_point(director, Vector3(index * 2.0, 0.0, 0.0))
	add_child_autofree(director)
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 18.0
	clock.reset()
	director.setup(clock)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)
	clock.set_time(19.99)
	clock.tick(1.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 6)
	clock.set_time(20.5)
	clock.tick(10.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 6)
	clock.set_time(21.9)
	clock.tick(5.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 8)
	clock.set_time(23.9)
	clock.tick(5.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 10)
