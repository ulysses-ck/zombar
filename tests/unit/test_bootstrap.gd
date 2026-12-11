extends GutTest


func test_gut_runs_on_godot_48() -> void:
	var info := Engine.get_version_info()
	assert_eq(info.major, 4)
	assert_eq(info.minor, 8)
