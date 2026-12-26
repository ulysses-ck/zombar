extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const PlayerScene := preload("res://game/player/player.tscn")

var _root: Node3D
var _house: House
var _player: PlayerController
var _rope: Rope


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_house = HouseScene.instantiate()
	_root.add_child(_house)
	_player = PlayerScene.instantiate()
	_player.position = Vector3(-0.65, 3.05, -1.4)
	_root.add_child(_player)
	_rope = _house.get_node("Thresholds/RopeUpper") as Rope


func _open_upper_window() -> void:
	var window_upper := _house.get_node("Thresholds/WindowUpper") as HouseWindow
	window_upper.swing_duration = 0.0
	window_upper.interact(null)


func _aim(target: Vector3) -> void:
	var camera := _player.get_node("CameraRig/PitchPivot/SpringArm3D/Camera3D") as Camera3D
	camera.look_at(target)


func _interact_event() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	return event


func test_player_aiming_at_rope_through_open_window_descends_with_interact() -> void:
	await wait_physics_frames(4)
	_open_upper_window()
	_aim(Vector3(1.2, 3.0, -1.4))
	await wait_physics_frames(3)
	var sensor := _player.get_node("InteractionSensor") as InteractionSensor
	assert_eq(sensor.target, _rope, "aiming at the rope through the open window must target it")
	assert_eq(sensor.prompt, "Descend rope")
	if sensor.target != _rope:
		return
	_player._unhandled_input(_interact_event())
	assert_true(_player.is_traversing())
	await wait_for_signal(_player.traversal_finished, 5.0)
	assert_lt(_player.global_position.distance_to(Vector3(1.2, 0.1, -1.4)), 0.25)


func test_rope_is_not_targetable_with_window_closed() -> void:
	await wait_physics_frames(4)
	_aim(Vector3(1.2, 3.0, -1.4))
	await wait_physics_frames(3)
	var sensor := _player.get_node("InteractionSensor") as InteractionSensor
	assert_ne(sensor.target, _rope)
	assert_eq(sensor.prompt, "")


func test_patio_player_aims_at_rope_and_climbs_with_interact() -> void:
	_player.position = Vector3(1.2, 0.05, -2.2)
	await wait_physics_frames(4)
	_open_upper_window()
	_aim(Vector3(1.2, 1.5, -1.4))
	await wait_physics_frames(3)
	var sensor := _player.get_node("InteractionSensor") as InteractionSensor
	assert_eq(sensor.target, _rope, "aiming at the rope from the patio must target it")
	assert_eq(sensor.prompt, "Climb rope")
	if sensor.target != _rope:
		return
	_player._unhandled_input(_interact_event())
	assert_true(_player.is_traversing())
	await wait_for_signal(_player.traversal_finished, 5.0)
	assert_lt(_player.global_position.distance_to(Vector3(-0.9, 3.0, -1.4)), 0.25)
