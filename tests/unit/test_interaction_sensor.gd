extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const DoorScene := preload("res://game/interaction/door.tscn")
const WindowScene := preload("res://game/interaction/window.tscn")


class TestInteractable:
	extends Interactable
	var prompt := "Use"
	var usable := true
	var interact_count := 0
	var last_player: Node3D

	func get_prompt() -> String:
		return tr(prompt)

	func can_interact(_player: Node3D) -> bool:
		return usable

	func interact(player: Node3D) -> void:
		interact_count += 1
		last_player = player


var _root: Node3D
var _player: CharacterBody3D
var _camera: Camera3D
var _sensor: InteractionSensor


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.collision_layer = 1
	_player.collision_mask = 0
	_root.add_child(_player)
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.position = Vector3(0, 1.2, 0)
	_player.add_child(_camera)
	_sensor = InteractionSensor.new()
	_sensor.camera_path = ^"../Camera"
	_player.add_child(_sensor)


func _make_target(at: Vector3, prompt := "Use") -> TestInteractable:
	var area := TestInteractable.new()
	area.prompt = prompt
	area.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	shape.shape = box
	area.add_child(shape)
	_root.add_child(area)
	return area


func _make_wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3.ZERO
	body.add_child(shape)
	_root.add_child(body)


func _interact_key() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	return event


func _aim_at(face_position: Vector3, outward: Vector3) -> void:
	var out := outward.normalized()
	_player.global_position = face_position + out - Vector3(0, InteractionSensor.CHEST_HEIGHT, 0)
	_camera.global_position = face_position + out * 0.8
	_camera.look_at(face_position, Vector3.UP)


func test_acquires_target_in_range_and_emits_signals() -> void:
	watch_signals(_sensor)
	var target := _make_target(Vector3(0, 1.2, -2.0))
	await wait_physics_frames(2)
	assert_eq(_sensor.target, target)
	assert_eq(_sensor.prompt, "Use")
	assert_signal_emitted_with_parameters(_sensor, "target_changed", [target])
	assert_signal_emitted_with_parameters(_sensor, "prompt_changed", ["Use"])


func test_wall_blocks_target() -> void:
	_make_wall(Vector3(0, 1.2, -1.0), Vector3(1.0, 1.0, 0.2))
	_make_target(Vector3(0, 1.2, -2.0))
	await wait_physics_frames(2)
	assert_null(_sensor.target)
	assert_eq(_sensor.prompt, "")


func test_out_of_range_target_is_ignored() -> void:
	_make_target(Vector3(0, 1.2, -4.0))
	await wait_physics_frames(2)
	assert_null(_sensor.target)
	assert_eq(_sensor.prompt, "")


func test_target_requires_can_interact_true() -> void:
	var target := _make_target(Vector3(0, 1.2, -2.0))
	target.usable = false
	await wait_physics_frames(2)
	assert_null(_sensor.target)
	target.usable = true
	await wait_physics_frames(2)
	assert_eq(_sensor.target, target)


func test_prompt_changes_only_when_text_differs() -> void:
	var target := _make_target(Vector3(0, 1.2, -2.0))
	await wait_physics_frames(2)
	watch_signals(_sensor)
	target.prompt = "Close"
	await wait_physics_frames(2)
	assert_eq(_sensor.prompt, "Close")
	assert_signal_emit_count(_sensor, "prompt_changed", 1)
	assert_signal_emit_count(_sensor, "target_changed", 0)


func test_disabled_sensor_clears_target_and_prompt() -> void:
	var target := _make_target(Vector3(0, 1.2, -2.0))
	await wait_physics_frames(2)
	assert_eq(_sensor.target, target)
	watch_signals(_sensor)
	_sensor.enabled = false
	assert_null(_sensor.target)
	assert_eq(_sensor.prompt, "")
	assert_signal_emitted_with_parameters(_sensor, "target_changed", [null])
	await wait_physics_frames(2)
	assert_signal_emit_count(_sensor, "prompt_changed", 1)
	_sensor.enabled = true
	await wait_physics_frames(2)
	assert_eq(_sensor.target, target)


func test_interact_action_calls_target_interact() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 2
	floor_body.collision_mask = 0
	floor_body.position = Vector3(0, -0.5, 0)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(20, 1, 20)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	_root.add_child(floor_body)
	var player: PlayerController = PlayerScene.instantiate()
	player.position = Vector3(0, 0, 0)
	_root.add_child(player)
	var target := _make_target(Vector3(0, 1.6, -2.0))
	await wait_physics_frames(3)
	var sensor := player.get_node("InteractionSensor") as InteractionSensor
	assert_eq(sensor.target, target)
	player._unhandled_input(_interact_key())
	assert_eq(target.interact_count, 1)
	assert_eq(target.last_player, player)


func test_door_is_interactable_from_both_faces() -> void:
	var door: Door = DoorScene.instantiate()
	door.swing_duration = 0.01
	_root.add_child(door)
	var pivot := door.get_node("Pivot") as Node3D
	var front := door.get_node("InteractionFront") as CollisionShape3D
	var back := door.get_node("InteractionBack") as CollisionShape3D
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, door)
	_aim_at(back.global_position, -pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, door)


func test_window_is_interactable_from_both_faces() -> void:
	var window: HouseWindow = WindowScene.instantiate()
	_root.add_child(window)
	var pivot := window.get_node("Pivot") as Node3D
	var front := window.get_node("InteractionFront") as CollisionShape3D
	var back := window.get_node("InteractionBack") as CollisionShape3D
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, window)
	_aim_at(back.global_position, -pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, window)


func test_door_prompt_changes_after_toggling() -> void:
	var door: Door = DoorScene.instantiate()
	door.swing_duration = 0.05
	_root.add_child(door)
	var pivot := door.get_node("Pivot") as Node3D
	var front := door.get_node("InteractionFront") as CollisionShape3D
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.prompt, "Open door")
	door.interact(null)
	await wait_seconds(0.05)
	await wait_physics_frames(2)
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, door)
	assert_eq(_sensor.prompt, "Close door")
	door.interact(null)
	await wait_seconds(0.12)
	await wait_physics_frames(2)
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, door)
	assert_eq(_sensor.prompt, "Open door")


func test_window_prompt_changes_after_toggling() -> void:
	var window: HouseWindow = WindowScene.instantiate()
	window.swing_duration = 0.05
	_root.add_child(window)
	var pivot := window.get_node("Pivot") as Node3D
	var front := window.get_node("InteractionFront") as CollisionShape3D
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.prompt, "Open window")
	window.interact(null)
	await wait_seconds(0.05)
	await wait_physics_frames(2)
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, window)
	assert_eq(_sensor.prompt, "Close window")
	window.interact(null)
	await wait_seconds(0.12)
	await wait_physics_frames(2)
	_aim_at(front.global_position, pivot.global_transform.basis.z)
	await wait_physics_frames(2)
	assert_eq(_sensor.target, window)
	assert_eq(_sensor.prompt, "Open window")
