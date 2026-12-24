extends GutTest

const WindowScene := preload("res://game/interaction/window.tscn")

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


func _spawn_window(starts_open := false) -> HouseWindow:
	var link := NavigationLink3D.new()
	link.name = "WindowPatioLink"
	_links.add_child(link)
	var window: HouseWindow = WindowScene.instantiate()
	window.link_path = ^"../../Links/WindowPatioLink"
	window.starts_open = starts_open
	_thresholds.add_child(window)
	return window


func _first_collision_shape(node: Node) -> CollisionShape3D:
	for child in node.get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	return null


func test_initial_state_prompt_link_and_pivot() -> void:
	var window := _spawn_window()
	var link := _links.get_node("WindowPatioLink") as NavigationLink3D
	var pivot := window.get_node("Pivot") as Node3D
	var sash := window.get_node("Pivot/Sash") as AnimatableBody3D
	assert_false(window.is_open)
	assert_eq(window.get_prompt(), "Open window")
	assert_false(link.enabled)
	assert_almost_eq(pivot.rotation.y, 0.0, 0.001)
	assert_not_null(sash)
	assert_eq(sash.collision_layer, 2)
	assert_eq(sash.collision_mask, 0)
	assert_false(sash.sync_to_physics)
	assert_almost_eq(pivot.position.x, -0.6, 0.001)
	assert_almost_eq(pivot.position.y, 0.9, 0.001)
	assert_almost_eq(pivot.position.z, 0.0, 0.001)


func test_starts_open_enables_link_and_rotates_pivot() -> void:
	var window := _spawn_window(true)
	var link := _links.get_node("WindowPatioLink") as NavigationLink3D
	var pivot := window.get_node("Pivot") as Node3D
	assert_true(window.is_open)
	assert_eq(window.get_prompt(), "Close window")
	assert_true(link.enabled)
	assert_almost_eq(pivot.rotation.y, -deg_to_rad(60.0), 0.001)


func test_toggle_animates_link_prompt_signal_and_shapes() -> void:
	var window := _spawn_window()
	var link := _links.get_node("WindowPatioLink") as NavigationLink3D
	var pivot := window.get_node("Pivot") as Node3D
	var front := window.get_node("InteractionFront") as CollisionShape3D
	window.swing_duration = 0.05
	watch_signals(window)
	window.interact(null)
	assert_true(window.is_open)
	assert_true(link.enabled)
	assert_eq(window.get_prompt(), "Close window")
	assert_signal_emit_count(window, "state_changed", 1)
	await wait_seconds(0.12)
	await wait_physics_frames(1)
	assert_almost_eq(pivot.rotation.y, -deg_to_rad(60.0), 0.02)
	assert_gt(front.position.z, 0.8)
	window.interact(null)
	assert_false(window.is_open)
	assert_false(link.enabled)
	assert_eq(window.get_prompt(), "Open window")
	assert_signal_emit_count(window, "state_changed", 2)
	await wait_seconds(0.12)
	await wait_physics_frames(1)
	assert_almost_eq(pivot.rotation.y, 0.0, 0.02)
	assert_almost_eq(front.position.z, 0.15, 0.02)


func test_handles_and_shapes_protrude_from_both_faces() -> void:
	var window := _spawn_window()
	var pivot := window.get_node("Pivot") as Node3D
	var handle_front := pivot.get_node("HandleFront") as MeshInstance3D
	var handle_back := pivot.get_node("HandleBack") as MeshInstance3D
	assert_not_null(handle_front)
	assert_not_null(handle_back)
	assert_almost_eq(handle_front.position.z, 0.08, 0.001)
	assert_almost_eq(handle_back.position.z, -0.08, 0.001)
	for shape_name in ["InteractionFront", "InteractionBack"]:
		var shape := window.get_node(shape_name) as CollisionShape3D
		assert_not_null(shape)
		assert_eq(shape.get_parent(), window)
		var box := shape.shape as BoxShape3D
		assert_not_null(box)
		assert_eq(box.size, Vector3(0.32, 0.32, 0.24))
	var front := window.get_node("InteractionFront") as CollisionShape3D
	var back := window.get_node("InteractionBack") as CollisionShape3D
	assert_almost_eq(front.position.z, 0.15, 0.001)
	assert_almost_eq(back.position.z, -0.15, 0.001)
	var sash := window.get_node("Pivot/Sash") as AnimatableBody3D
	var sash_shape := _first_collision_shape(sash)
	assert_not_null(sash_shape)
	assert_eq((sash_shape.shape as BoxShape3D).size, Vector3(1.2, 1.2, 0.06))
	assert_almost_eq(sash.position.x, 0.6, 0.001)
	assert_almost_eq(sash.position.y, 0.6, 0.001)
	assert_almost_eq(sash.position.z, 0.0, 0.001)
