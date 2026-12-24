extends GutTest


func _add_spawn_point(parent: Node3D, position: Vector3) -> void:
	var marker := Marker3D.new()
	marker.position = position
	parent.add_child(marker)


func _spawn_anchors() -> Array[Vector3]:
	var anchors: Array[Vector3] = []
	for node in get_tree().get_nodes_in_group("zombies"):
		var zombie := node as Zombie
		if zombie != null:
			anchors.append(zombie.get_siege_anchor())
	return anchors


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
	var anchors := _spawn_anchors()
	assert_eq(anchors.size(), 3)
	var xs: Array[float] = []
	for anchor in anchors:
		xs.append(anchor.x)
		assert_almost_eq(anchor.y, 0.0, 0.001)
		assert_almost_eq(anchor.z, 0.0, 0.001)
	xs.sort()
	assert_almost_eq(xs[0], 0.0, 0.001)
	assert_almost_eq(xs[1], 2.0, 0.001)
	assert_almost_eq(xs[2], 4.0, 0.001)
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


func test_nearest_siege_point_is_assigned_as_anchor() -> void:
	var root := Node3D.new()
	add_child_autofree(root)
	var director: HordeDirector = HordeDirector.new()
	for index in 6:
		_add_spawn_point(director, Vector3(index * 10.0, 0.0, 0.0))
	for x in [2.0, 8.0, 18.0, 33.0, 37.0, 52.0]:
		var marker := Marker3D.new()
		marker.position = Vector3(x, 0.0, 0.0)
		marker.add_to_group("siege_point")
		root.add_child(marker)
	root.add_child(director)
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 18.0
	clock.reset()
	director.setup(clock)
	var zombies := get_tree().get_nodes_in_group("zombies")
	assert_eq(zombies.size(), 3)
	var expected: Array[Vector3] = [
		Vector3(2.0, 0.0, 0.0), Vector3(8.0, 0.0, 0.0), Vector3(18.0, 0.0, 0.0)
	]
	for index in 3:
		var zombie := zombies[index] as Zombie
		assert_lt(zombie.get_siege_anchor().distance_to(expected[index]), 0.01)
