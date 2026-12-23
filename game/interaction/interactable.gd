class_name Interactable
extends Area3D

signal state_changed

@export var prompt_key: String = ""


func _init() -> void:
	collision_layer = 16
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_prompt() -> String:
	return tr(prompt_key)


func can_interact(_player: Node3D) -> bool:
	return true


func interact(_player: Node3D) -> void:
	push_error("Interactable.interact() must be overridden")
