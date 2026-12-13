extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const RoomScene := preload("res://game/levels/graybox_room.tscn")


func test_combat_and_restart_actions_exist() -> void:
	assert_true(InputMap.has_action("attack"))
	assert_true(InputMap.has_action("shove"))
	assert_true(InputMap.has_action("restart"))


func test_camera_toggle_uses_c() -> void:
	var events := InputMap.action_get_events("toggle_camera")
	assert_eq(events.size(), 1)
	var key := events[0] as InputEventKey
	assert_not_null(key)
	assert_eq(key.physical_keycode, KEY_C)


func test_player_collides_with_world_and_zombies() -> void:
	var player: PlayerController = PlayerScene.instantiate()
	assert_eq(player.collision_layer, 1)
	assert_eq(player.collision_mask, 6)
	player.free()


func test_room_has_no_high_crate() -> void:
	var room: Node3D = RoomScene.instantiate()
	assert_null(room.get_node_or_null("CrateHigh"))
	room.free()
