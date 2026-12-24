extends GutTest

const DoorScene := preload("res://game/interaction/door.tscn")

var _root: Node3D
var _thresholds: Node3D
var _links: Node3D


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_thresholds = Node3D.new()
	_thresholds.name = "Thresholds"
	_root.add_child(_thresholds)
	_links = Node3D.new()
	_links.name = "Links"
	_root.add_child(_links)


func _spawn_door(starts_open := false) -> Door:
	var link := NavigationLink3D.new()
	link.name = "DoorSouthLink"
	_links.add_child(link)
	var door: Door = DoorScene.instantiate()
	door.link_path = ^"../../Links/DoorSouthLink"
	door.starts_open = starts_open
	_thresholds.add_child(door)
	return door


func _first_collision_shape(node: Node) -> CollisionShape3D:
	for child in node.get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	return null


func test_initial_state_prompt_link_and_pivot() -> void:
	var door := _spawn_door()
	var link := _links.get_node("DoorSouthLink") as NavigationLink3D
	var pivot := door.get_node("Pivot") as Node3D
	var leaf := door.get_node("Pivot/Leaf") as AnimatableBody3D
	assert_false(door.is_open)
	assert_eq(door.get_prompt(), "Open door")
	assert_false(link.enabled)
	assert_almost_eq(pivot.rotation.y, 0.0, 0.001)
	assert_not_null(leaf)
	assert_eq(leaf.collision_layer, 2)
	assert_eq(leaf.collision_mask, 0)
	assert_false(leaf.sync_to_physics)


func test_starts_open_enables_link_and_rotates_pivot() -> void:
	var door := _spawn_door(true)
	var link := _links.get_node("DoorSouthLink") as NavigationLink3D
	var pivot := door.get_node("Pivot") as Node3D
	assert_true(door.is_open)
	assert_eq(door.get_prompt(), "Close door")
	assert_true(link.enabled)
	assert_almost_eq(pivot.rotation.y, -deg_to_rad(90.0), 0.001)


func test_toggle_animates_link_prompt_signal_and_shapes() -> void:
	var door := _spawn_door()
	var link := _links.get_node("DoorSouthLink") as NavigationLink3D
	var pivot := door.get_node("Pivot") as Node3D
	var front := door.get_node("InteractionFront") as CollisionShape3D
	door.swing_duration = 0.05
	watch_signals(door)
	door.interact(null)
	assert_true(door.is_open)
	assert_true(link.enabled)
	assert_eq(door.get_prompt(), "Close door")
	assert_signal_emit_count(door, "state_changed", 1)
	await wait_seconds(0.12)
	await wait_physics_frames(1)
	assert_almost_eq(pivot.rotation.y, -deg_to_rad(90.0), 0.02)
	assert_gt(front.position.z, 0.9)
	door.interact(null)
	assert_false(door.is_open)
	assert_false(link.enabled)
	assert_eq(door.get_prompt(), "Open door")
	assert_signal_emit_count(door, "state_changed", 2)
	await wait_seconds(0.12)
	await wait_physics_frames(1)
	assert_almost_eq(pivot.rotation.y, 0.0, 0.02)
	assert_almost_eq(front.position.z, 0.19, 0.02)


func test_handles_and_shapes_protrude_from_both_faces() -> void:
	var door := _spawn_door()
	var pivot := door.get_node("Pivot") as Node3D
	var handle_front := pivot.get_node("HandleFront") as MeshInstance3D
	var handle_back := pivot.get_node("HandleBack") as MeshInstance3D
	assert_not_null(handle_front)
	assert_not_null(handle_back)
	assert_gt(handle_front.position.z, 0.05)
	assert_lt(handle_back.position.z, -0.05)
	for shape_name in ["InteractionFront", "InteractionBack"]:
		var shape := door.get_node(shape_name) as CollisionShape3D
		assert_not_null(shape)
		assert_eq(shape.get_parent(), door)
		var box := shape.shape as BoxShape3D
		assert_not_null(box)
		assert_eq(box.size, Vector3(0.32, 0.32, 0.28))
	var front := door.get_node("InteractionFront") as CollisionShape3D
	var back := door.get_node("InteractionBack") as CollisionShape3D
	assert_almost_eq(front.position.z, 0.19, 0.001)
	assert_almost_eq(back.position.z, -0.19, 0.001)
	var leaf := door.get_node("Pivot/Leaf") as AnimatableBody3D
	var leaf_shape := _first_collision_shape(leaf)
	assert_not_null(leaf_shape)
	assert_eq((leaf_shape.shape as BoxShape3D).size, Vector3(1.2, 2.2, 0.1))
