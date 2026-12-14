extends GutTest

const MainScene := preload("res://game/main.tscn")


func test_main_boots_with_hud_and_first_wave() -> void:
	var main: Node3D = MainScene.instantiate()
	add_child_autofree(main)
	await wait_physics_frames(2)
	assert_not_null(main.get_node_or_null("HUD"))
	assert_not_null(main.get_node_or_null("Player/SurvivalStats"))
	assert_not_null(main.get_node_or_null("Player/PlayerCombat"))
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)
	Engine.time_scale = 1.0
