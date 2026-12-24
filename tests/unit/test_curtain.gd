extends GutTest

const CurtainScene := preload("res://game/interaction/curtain.tscn")


func _spawn_curtain(starts_closed := false) -> Curtain:
	var curtain: Curtain = CurtainScene.instantiate()
	curtain.starts_closed = starts_closed
	add_child_autofree(curtain)
	return curtain


func _first_collision_shape(node: Node) -> CollisionShape3D:
	for child in node.get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	return null


func _collect_collision_objects(node: Node, out: Array[CollisionObject3D]) -> void:
	if node is CollisionObject3D:
		out.append(node as CollisionObject3D)
	for child in node.get_children():
		_collect_collision_objects(child, out)


func test_initial_open_state_panels_prompt_and_blocker() -> void:
	var curtain := _spawn_curtain()
	var left := curtain.get_node("LeftPanel") as MeshInstance3D
	var right := curtain.get_node("RightPanel") as MeshInstance3D
	var blocker := curtain.get_node("VisionBlocker") as StaticBody3D
	assert_false(curtain.is_closed)
	assert_not_null(left)
	assert_not_null(right)
	assert_almost_eq(left.position.x, -0.8, 0.01)
	assert_almost_eq(right.position.x, 0.8, 0.01)
	assert_not_null(blocker)
	assert_eq(blocker.collision_layer, 0)
	assert_eq(blocker.collision_mask, 0)
	assert_eq(curtain.get_prompt(), "Close curtains")
	assert_not_null(curtain.get_node("Pull") as MeshInstance3D)
	var interaction := curtain.get_node("Interaction") as CollisionShape3D
	assert_not_null(interaction)
	assert_eq(interaction.get_parent(), curtain)


func test_starts_closed_blocks_vision_and_covers_gap() -> void:
	var curtain := _spawn_curtain(true)
	var blocker := curtain.get_node("VisionBlocker") as StaticBody3D
	var left := curtain.get_node("LeftPanel") as MeshInstance3D
	var right := curtain.get_node("RightPanel") as MeshInstance3D
	assert_true(curtain.is_closed)
	assert_eq(blocker.collision_layer, 32)
	var shape := _first_collision_shape(blocker)
	assert_not_null(shape)
	assert_eq((shape.shape as BoxShape3D).size, Vector3(1.2, 1.2, 0.05))
	assert_almost_eq(left.position.x, -0.3, 0.01)
	assert_almost_eq(right.position.x, 0.3, 0.01)
	assert_eq(curtain.get_prompt(), "Open curtains")


func test_interact_toggles_blocker_panels_prompt_and_signal() -> void:
	var curtain := _spawn_curtain()
	var blocker := curtain.get_node("VisionBlocker") as StaticBody3D
	var left := curtain.get_node("LeftPanel") as MeshInstance3D
	var right := curtain.get_node("RightPanel") as MeshInstance3D
	curtain.slide_duration = 0.05
	watch_signals(curtain)
	curtain.interact(null)
	assert_true(curtain.is_closed)
	assert_eq(blocker.collision_layer, 32)
	assert_eq(curtain.get_prompt(), "Open curtains")
	assert_signal_emit_count(curtain, "state_changed", 1)
	await wait_seconds(0.12)
	await wait_physics_frames(1)
	assert_almost_eq(left.position.x, -0.3, 0.02)
	assert_almost_eq(right.position.x, 0.3, 0.02)
	curtain.interact(null)
	assert_false(curtain.is_closed)
	assert_eq(blocker.collision_layer, 0)
	assert_eq(curtain.get_prompt(), "Close curtains")
	assert_signal_emit_count(curtain, "state_changed", 2)
	await wait_seconds(0.12)
	await wait_physics_frames(1)
	assert_almost_eq(left.position.x, -0.8, 0.02)
	assert_almost_eq(right.position.x, 0.8, 0.02)


func test_curtain_never_collides_with_movement() -> void:
	var curtain := _spawn_curtain(true)
	var colliders: Array[CollisionObject3D] = []
	_collect_collision_objects(curtain, colliders)
	assert_gt(colliders.size(), 0)
	for body in colliders:
		assert_ne(body.collision_layer, 1)
		assert_ne(body.collision_layer, 2)
		assert_ne(body.collision_layer, 4)
		assert_ne(body.collision_layer, 8)
		assert_eq(body.collision_mask, 0)
	var static_bodies := curtain.find_children("*", "StaticBody3D", true, false)
	assert_eq(static_bodies.size(), 1)
	assert_eq(static_bodies[0], curtain.get_node("VisionBlocker"))
	var blocker := curtain.get_node("VisionBlocker") as StaticBody3D
	assert_eq(blocker.collision_layer, 32)
	assert_eq(curtain.collision_layer, 16)
