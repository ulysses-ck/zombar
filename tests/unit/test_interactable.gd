extends GutTest


func test_base_defaults_prompt_and_can_interact() -> void:
	var interactable := Interactable.new()
	assert_eq(interactable.collision_layer, 16)
	assert_eq(interactable.collision_mask, 0)
	assert_false(interactable.monitoring)
	assert_true(interactable.monitorable)
	assert_true(interactable.can_interact(null))
	interactable.prompt_key = "Open door"
	assert_eq(interactable.get_prompt(), "Open door")
	interactable.free()


func test_base_interact_requires_override() -> void:
	var interactable := Interactable.new()
	interactable.interact(null)
	assert_push_error("must be overridden")
	interactable.free()
