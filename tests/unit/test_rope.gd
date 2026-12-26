extends GutTest

const WindowScene := preload("res://game/interaction/window.tscn")
const RopeScene := preload("res://game/interaction/rope.tscn")


class StubPlayer:
	extends Node3D
	var traversing := false
	var calls: Array = []
	var ascents: Array = []

	func is_traversing() -> bool:
		return traversing

	func start_rope_descent(top: Vector3, bottom: Vector3, duration: float) -> void:
		calls.append([top, bottom, duration])
		traversing = true

	func start_rope_ascent(
		bottom: Vector3, top: Vector3, landing: Vector3, duration: float
	) -> void:
		ascents.append([bottom, top, landing, duration])
		traversing = true


var _root: Node3D
var _window: HouseWindow
var _rope: Rope
var _player: StubPlayer


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_window = WindowScene.instantiate()
	_window.name = "Window"
	_root.add_child(_window)
	_rope = RopeScene.instantiate()
	_rope.name = "Rope"
	_rope.position = Vector3(1.2, 3.0, -1.4)
	_rope.window_path = ^"../Window"
	_root.add_child(_rope)
	_player = StubPlayer.new()
	_player.position = Vector3(1.2, 3.0, -1.4)
	add_child_autofree(_player)


func test_closed_window_disables_area_and_prompt() -> void:
	assert_eq(_rope.collision_layer, 0)
	assert_eq(_rope.get_prompt(), "")
	assert_false(_rope.can_interact(_player))
	_rope.interact(_player)
	assert_eq(_player.calls.size(), 0)


func test_open_window_enables_area_and_interact_descends() -> void:
	_window.interact(null)
	assert_eq(_rope.collision_layer, 16)
	assert_eq(_rope.get_prompt(), "Descend rope")
	assert_true(_rope.can_interact(_player))
	_rope.interact(_player)
	assert_eq(_player.calls.size(), 1)
	assert_lt((_player.calls[0][0] as Vector3).distance_to(Vector3(1.2, 3.0, -1.4)), 0.001)
	assert_lt((_player.calls[0][1] as Vector3).distance_to(Vector3(1.2, 0.1, -1.4)), 0.001)
	assert_almost_eq(float(_player.calls[0][2]), 1.4, 0.001)


func test_cannot_interact_while_already_traversing() -> void:
	_window.interact(null)
	_player.traversing = true
	assert_false(_rope.can_interact(_player))
	_rope.interact(_player)
	assert_eq(_player.calls.size(), 0)
	_player.traversing = false
	assert_true(_rope.can_interact(_player))


func test_patio_player_climbs_when_window_is_open() -> void:
	_window.interact(null)
	_player.position = Vector3(1.2, 0.1, -1.4)
	assert_true(_rope.can_interact(_player))
	assert_eq(_rope.get_prompt_for(_player), "Climb rope")
	_rope.interact(_player)
	assert_eq(_player.ascents.size(), 1)
	assert_eq(_player.calls.size(), 0)
	assert_lt((_player.ascents[0][0] as Vector3).distance_to(Vector3(1.2, 0.1, -1.4)), 0.001)
	assert_lt((_player.ascents[0][1] as Vector3).distance_to(Vector3(1.2, 3.0, -1.4)), 0.001)
	assert_lt((_player.ascents[0][2] as Vector3).distance_to(Vector3(-0.9, 3.0, -1.4)), 0.001)
	assert_almost_eq(float(_player.ascents[0][3]), 1.4, 0.001)
	assert_true(_player.traversing)


func test_player_between_floors_cannot_use_rope() -> void:
	_window.interact(null)
	_player.position = Vector3(1.2, 2.0, -1.4)
	assert_false(_rope.can_interact(_player))


func test_closing_window_disables_area_again() -> void:
	_window.interact(null)
	assert_eq(_rope.collision_layer, 16)
	_window.interact(null)
	assert_eq(_rope.collision_layer, 0)
	assert_eq(_rope.get_prompt(), "")
	assert_false(_rope.can_interact(_player))
