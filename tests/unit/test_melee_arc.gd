extends GutTest


func _target(position: Vector3) -> Node3D:
	var node: Node3D = add_child_autofree(Node3D.new())
	node.position = position
	return node


func _select(candidates: Array, max_targets: int = 3) -> Array[Node3D]:
	return MeleeArc.select_targets(
		Vector3.ZERO, Vector3.FORWARD, 2.4, 65.0, max_targets, candidates
	)


func _assert_selected(selected: Array, expected: Array) -> void:
	assert_eq(selected.size(), expected.size())
	for index in expected.size():
		assert_eq(selected[index], expected[index])


func test_target_in_front_is_selected() -> void:
	var front := _target(Vector3(0.0, 0.0, -2.0))
	_assert_selected(_select([front]), [front])


func test_target_behind_is_excluded() -> void:
	var back := _target(Vector3(0.0, 0.0, 2.0))
	_assert_selected(_select([back]), [])


func test_target_outside_radius_is_excluded() -> void:
	var far := _target(Vector3(0.0, 0.0, -2.5))
	_assert_selected(_select([far]), [])


func test_targets_are_limited_and_sorted_by_distance() -> void:
	var nearest := _target(Vector3(0.0, 0.0, -0.5))
	var middle := _target(Vector3(0.0, 0.0, -1.0))
	var far := _target(Vector3(0.0, 0.0, -2.0))
	var farthest := _target(Vector3(0.0, 0.0, -2.3))
	_assert_selected(_select([farthest, far, middle, nearest]), [nearest, middle, far])


func test_angle_boundary_includes_inside_and_excludes_outside() -> void:
	var inside := _target(Vector3(sin(deg_to_rad(64.0)) * 2.0, 0.0, -cos(deg_to_rad(64.0)) * 2.0))
	var outside := _target(Vector3(sin(deg_to_rad(66.0)) * 2.0, 0.0, -cos(deg_to_rad(66.0)) * 2.0))
	_assert_selected(_select([inside]), [inside])
	_assert_selected(_select([outside]), [])


func test_vertical_tolerance_includes_low_platform_and_excludes_tower() -> void:
	var platform := _target(Vector3(0.0, 0.8, -1.5))
	var tower := _target(Vector3(0.0, 2.0, -1.5))
	_assert_selected(_select([platform]), [platform])
	_assert_selected(_select([tower]), [])
