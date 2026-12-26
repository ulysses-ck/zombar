extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")


class CountingInteractable:
	extends Interactable
	var count := 0

	func interact(_player: Node3D) -> void:
		count += 1


var _root: Node3D


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 2
	floor_body.collision_mask = 0
	floor_body.position = Vector3(0, -0.5, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 1, 30)
	shape.shape = box
	floor_body.add_child(shape)
	_root.add_child(floor_body)


func _spawn_player() -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = Vector3(0, 0.05, 0)
	_root.add_child(player)
	return player


func _interact_event() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	return event


func test_descent_moves_player_restores_mask_and_emits_signal() -> void:
	var player := _spawn_player()
	var sensor := player.get_node("InteractionSensor") as InteractionSensor
	player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(2.0, 0.05, 0), 0.5)
	assert_true(player.is_traversing())
	assert_eq(player.collision_layer, 1)
	assert_eq(player.collision_mask, 0)
	assert_false(sensor.enabled)
	watch_signals(player)
	await wait_for_signal(player.traversal_finished, 5.0)
	assert_false(player.is_traversing())
	assert_eq(player.collision_mask, 6)
	assert_eq(player.collision_layer, 1)
	assert_true(sensor.enabled)
	assert_lt(player.global_position.distance_to(Vector3(2.0, 0.05, 0)), 0.2)
	assert_signal_emit_count(player, "traversal_finished", 1)


func test_ascent_moves_player_to_landing_restores_mask_and_emits_signal() -> void:
	var player := _spawn_player()
	var sensor := player.get_node("InteractionSensor") as InteractionSensor
	var combat := player.get_node("PlayerCombat") as PlayerCombat
	player.start_rope_ascent(Vector3(0, 0.5, 0), Vector3(0, 3.0, 0), Vector3(-1.0, 3.0, 0), 0.4)
	assert_true(player.is_traversing())
	assert_eq(player.collision_layer, 1)
	assert_eq(player.collision_mask, 0)
	assert_false(sensor.enabled)
	assert_false(combat.try_attack())
	assert_false(combat.try_shove())
	watch_signals(player)
	await wait_for_signal(player.traversal_finished, 5.0)
	assert_false(player.is_traversing())
	assert_lt(player.global_position.distance_to(Vector3(-1.0, 3.0, 0)), 0.2)
	assert_eq(player.collision_mask, 6)
	assert_eq(player.collision_layer, 1)
	assert_true(sensor.enabled)
	assert_signal_emit_count(player, "traversal_finished", 1)


func test_input_is_blocked_during_descent_and_restored_after() -> void:
	var player := _spawn_player()
	player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(0, 0.05, 0), 0.5)
	Input.action_press("move_forward")
	await wait_physics_frames(6)
	assert_lt(absf(player.global_position.x), 0.05)
	assert_lt(absf(player.global_position.z), 0.05)
	Input.action_release("move_forward")
	await wait_for_signal(player.traversal_finished, 5.0)
	Input.action_press("move_forward")
	await wait_physics_frames(6)
	Input.action_release("move_forward")
	assert_lt(player.global_position.z, -0.2)


func test_combat_rejected_during_traversal_but_cooldown_ticks() -> void:
	var player := _spawn_player()
	var combat := player.get_node("PlayerCombat") as PlayerCombat
	var stats := player.get_node("SurvivalStats") as SurvivalStats
	combat.hitstop_enabled = false
	assert_true(combat.try_attack())
	var stamina_after_attack := stats.stamina
	player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(1.0, 0.05, 0), 1.0)
	assert_false(combat.try_attack())
	assert_false(combat.try_shove())
	assert_almost_eq(stats.stamina, stamina_after_attack, 0.001)
	await wait_seconds(0.55)
	assert_true(player.is_traversing())
	assert_almost_eq(combat._cooldown_left, 0.0, 0.01)
	assert_false(combat.try_shove())
	assert_almost_eq(stats.stamina, stamina_after_attack, 0.001)
	await wait_for_signal(player.traversal_finished, 5.0)


func test_interact_action_ignored_during_traversal() -> void:
	var player := _spawn_player()
	var sensor := player.get_node("InteractionSensor") as InteractionSensor
	var target := CountingInteractable.new()
	_root.add_child(target)
	player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(0, 0.05, 0), 0.5)
	sensor.target = target
	player._unhandled_input(_interact_event())
	assert_eq(target.count, 0)
	await wait_for_signal(player.traversal_finished, 5.0)


func test_second_start_while_traversing_is_ignored() -> void:
	var player := _spawn_player()
	watch_signals(player)
	player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(1.0, 0.05, 0), 0.5)
	player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(-2.0, 0.05, 0), 0.3)
	await wait_for_signal(player.traversal_finished, 5.0)
	assert_lt(player.global_position.distance_to(Vector3(1.0, 0.05, 0)), 0.2)
	assert_signal_emit_count(player, "traversal_finished", 1)
