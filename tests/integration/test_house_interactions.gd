extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")

var _root: Node3D
var _house: House
var _service: NavigationService


class StubPlayer:
	extends Node3D
	var traversing := false

	func is_traversing() -> bool:
		return traversing

	func start_rope_descent(_top: Vector3, _bottom: Vector3, _duration: float) -> void:
		pass

	func start_rope_ascent(
		_bottom: Vector3, _top: Vector3, _landing: Vector3, _duration: float
	) -> void:
		pass


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func _spawn_world(with_service := true) -> void:
	_house = HouseScene.instantiate()
	_root.add_child(_house)
	if with_service:
		_service = ServiceScript.new()
		_root.add_child(_service)
		await wait_for_signal(_service.navigation_ready, 20.0)


func _assert_position(actual: Vector3, expected: Vector3) -> void:
	assert_almost_eq(actual.x, expected.x, 0.01)
	assert_almost_eq(actual.y, expected.y, 0.01)
	assert_almost_eq(actual.z, expected.z, 0.01)


func test_thresholds_are_wired_with_positions_and_initial_states() -> void:
	await _spawn_world(false)
	var thresholds := _house.get_node("Thresholds")
	assert_eq(thresholds.get_child_count(), 6)
	var door_south := thresholds.get_node("DoorSouth") as Door
	var door_inner := thresholds.get_node("DoorInner") as Door
	var window_lower := thresholds.get_node("WindowLower") as HouseWindow
	var window_upper := thresholds.get_node("WindowUpper") as HouseWindow
	var curtain_upper := thresholds.get_node("CurtainUpper") as Curtain
	var rope_upper := thresholds.get_node("RopeUpper") as Rope
	assert_not_null(door_south)
	assert_not_null(door_inner)
	assert_not_null(window_lower)
	assert_not_null(window_upper)
	assert_not_null(curtain_upper)
	assert_not_null(rope_upper)
	if (
		door_south == null
		or door_inner == null
		or window_lower == null
		or window_upper == null
		or curtain_upper == null
		or rope_upper == null
	):
		return
	_assert_position(door_south.global_position, Vector3(-7, 0, 1.85))
	_assert_position(door_inner.global_position, Vector3(-5, 0, -1.4))
	_assert_position(window_lower.global_position, Vector3(-0.15, 0, -1.4))
	_assert_position(window_upper.global_position, Vector3(-0.15, 3.0, -1.4))
	_assert_position(curtain_upper.global_position, Vector3(-0.38, 4.5, -1.4))
	_assert_position(rope_upper.global_position, Vector3(1.2, 3.0, -1.4))
	_assert_position(
		(rope_upper.get_node("../RopeUpper/Landing") as Node3D).global_position,
		Vector3(-0.9, 3.0, -1.4)
	)
	assert_almost_eq(door_south.rotation.y, 0.0, 0.01)
	assert_almost_eq(door_inner.rotation.y, -PI / 2.0, 0.01)
	assert_almost_eq(window_lower.rotation.y, PI / 2.0, 0.01)
	assert_almost_eq(window_upper.rotation.y, PI / 2.0, 0.01)
	assert_almost_eq(curtain_upper.rotation.y, PI / 2.0, 0.01)
	assert_almost_eq(rope_upper.rotation.y, 0.0, 0.01)
	assert_false(door_south.is_open)
	assert_true(door_inner.is_open)
	assert_false(window_lower.is_open)
	assert_false(window_upper.is_open)
	assert_false(curtain_upper.is_closed)
	assert_eq(rope_upper.collision_layer, 0)
	assert_eq(rope_upper.get_prompt(), "")
	var links := _house.get_node("Links")
	assert_eq(links.get_child_count(), 4)
	var door_south_link := links.get_node("DoorSouthLink") as NavigationLink3D
	var door_inner_link := links.get_node("DoorInnerLink") as NavigationLink3D
	var window_patio_link := links.get_node("WindowPatioLink") as NavigationLink3D
	var rope_link := links.get_node("RopeLink") as NavigationLink3D
	assert_not_null(door_south_link)
	assert_not_null(door_inner_link)
	assert_not_null(window_patio_link)
	assert_not_null(rope_link)
	if (
		door_south_link == null
		or door_inner_link == null
		or window_patio_link == null
		or rope_link == null
	):
		return
	assert_false(door_south_link.enabled)
	assert_true(door_inner_link.enabled)
	assert_false(window_patio_link.enabled)
	assert_true(rope_link.enabled)
	assert_false(rope_link.bidirectional)
	assert_eq(rope_link.navigation_layers, 2)
	assert_null(_house.get_node_or_null("WindowPatioLink"))


func test_navigation_service_discovers_new_link_ids() -> void:
	await _spawn_world()
	var cases := [
		[&"door_south", "DoorSouthLink", false],
		[&"door_inner", "DoorInnerLink", true],
		[&"window_patio", "WindowPatioLink", false],
		[&"rope", "RopeLink", true],
	]
	for entry in cases:
		var link_id: StringName = entry[0]
		var node_name: String = entry[1]
		var enabled: bool = entry[2]
		var link := _house.get_node("Links/" + node_name) as NavigationLink3D
		assert_not_null(link)
		if link == null:
			continue
		assert_eq(link.enabled, enabled)
		_service.set_link_enabled(link_id, not enabled)
		assert_eq(link.enabled, not enabled)
		_service.set_link_enabled(link_id, enabled)
		assert_eq(link.enabled, enabled)


func test_blockers_are_bake_only_and_grouped() -> void:
	await _spawn_world(false)
	var blockers := _house.get_node("NavBlockers")
	assert_eq(blockers.get_child_count(), 3)
	var cases := [
		[
			"DoorSouthBlocker",
			Vector3(-7, 1.1, 1.85),
			Vector3(1.4, 2.2, 0.1),
			[&"nav_ground", &"nav_upper", &"nav_patio"],
		],
		[
			"DoorInnerBlocker",
			Vector3(-5, 1.1, -1.4),
			Vector3(0.1, 2.2, 1.4),
			[&"nav_ground", &"nav_upper"],
		],
		[
			"WindowPatioBlocker",
			Vector3(-0.15, 1.1, -1.4),
			Vector3(0.1, 2.2, 1.4),
			[&"nav_ground", &"nav_upper", &"nav_patio"],
		],
	]
	for entry in cases:
		var blocker := blockers.get_node(entry[0]) as StaticBody3D
		assert_not_null(blocker)
		if blocker == null:
			continue
		assert_eq(blocker.collision_layer, 8)
		assert_eq(blocker.collision_mask, 0)
		_assert_position(blocker.global_position, entry[1])
		assert_true(blocker.find_children("*", "MeshInstance3D", true, false).is_empty())
		var expected_groups: Array = entry[3]
		assert_eq(blocker.get_groups().size(), expected_groups.size())
		for group in expected_groups:
			assert_has(blocker.get_groups(), group)
		var shapes := blocker.find_children("*", "CollisionShape3D", true, false)
		assert_eq(shapes.size(), 1)
		if shapes.is_empty():
			continue
		var shape := shapes[0] as CollisionShape3D
		var box := shape.shape as BoxShape3D
		assert_not_null(box)
		if box == null:
			continue
		assert_eq(box.size, entry[2])


func test_siege_points_are_six_reachable_markers() -> void:
	await _spawn_world()
	var points := _house.get_node("SiegePoints")
	assert_eq(points.get_child_count(), 6)
	var expected := {
		"SiegeSouthDoor": Vector3(-7, 0, 3.6),
		"SiegePatioA": Vector3(3, 0, -6),
		"SiegePatioB": Vector3(12, 0, 5),
		"SiegePatioC": Vector3(3.5, 0, -2.5),
		"SiegeNorth": Vector3(-7, 0, -9.5),
		"SiegeEast": Vector3(13, 0, -2.5),
	}
	var from := Vector3(-7, 0.1, 3.6)
	for marker_name in expected:
		var marker := points.get_node(marker_name) as Marker3D
		assert_not_null(marker)
		if marker == null:
			continue
		assert_true(marker.is_in_group(&"siege_point"))
		_assert_position(marker.global_position, expected[marker_name])
		assert_true(_service.is_reachable(from, marker.global_position), marker_name)


func test_opening_door_south_enables_crossing() -> void:
	await _spawn_world()
	var door := _house.get_node("Thresholds/DoorSouth") as Door
	var link := _house.get_node("Links/DoorSouthLink") as NavigationLink3D
	var from := Vector3(-7, 0.1, 3.6)
	var to := Vector3(-7, 0.1, -2.0)
	assert_not_null(door)
	assert_not_null(link)
	if door == null or link == null:
		return
	assert_false(_service.is_reachable(from, to))
	door.interact(null)
	await wait_physics_frames(3)
	assert_true(link.enabled)
	assert_true(_service.is_reachable(from, to))
	door.interact(null)
	await wait_physics_frames(3)
	assert_false(link.enabled)
	assert_false(_service.is_reachable(from, to))


func test_upper_thresholds_drive_curtain_and_rope() -> void:
	await _spawn_world(false)
	var window_upper := _house.get_node("Thresholds/WindowUpper") as HouseWindow
	var rope := _house.get_node("Thresholds/RopeUpper") as Rope
	var curtain := _house.get_node("Thresholds/CurtainUpper") as Curtain
	assert_not_null(window_upper)
	assert_not_null(rope)
	assert_not_null(curtain)
	if window_upper == null or rope == null or curtain == null:
		return
	window_upper.interact(null)
	assert_eq(rope.collision_layer, 16)
	assert_eq(rope.get_prompt(), "Descend rope")
	window_upper.interact(null)
	assert_eq(rope.collision_layer, 0)
	assert_eq(rope.get_prompt(), "")
	var blocker := curtain.get_node("VisionBlocker") as StaticBody3D
	assert_not_null(blocker)
	if blocker == null:
		return
	curtain.interact(null)
	assert_eq(blocker.collision_layer, 32)
	curtain.interact(null)
	assert_eq(blocker.collision_layer, 0)


func test_rope_resolves_window_upper() -> void:
	await _spawn_world(false)
	var window_upper := _house.get_node("Thresholds/WindowUpper") as HouseWindow
	var rope := _house.get_node("Thresholds/RopeUpper") as Rope
	var stub := StubPlayer.new()
	stub.position = Vector3(1.2, 0.1, -1.4)
	add_child_autofree(stub)
	assert_not_null(window_upper)
	assert_not_null(rope)
	if window_upper == null or rope == null:
		return
	assert_eq(rope.window_path, ^"../WindowUpper")
	assert_false(rope.can_interact(stub))
	window_upper.interact(null)
	assert_true(rope.can_interact(stub))
	assert_eq(rope.get_prompt_for(stub), "Climb rope")
	stub.position = Vector3(1.2, 3.0, -1.4)
	assert_true(rope.can_interact(stub))
	assert_eq(rope.get_prompt_for(stub), "Descend rope")
	stub.traversing = true
	assert_false(rope.can_interact(stub))
	stub.traversing = false
	assert_true(rope.can_interact(stub))
	window_upper.interact(null)
	assert_false(rope.can_interact(stub))
