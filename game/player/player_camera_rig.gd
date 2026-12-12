class_name PlayerCameraRig
extends Node3D

signal mode_changed(mode: Mode)

enum Mode { FIRST_PERSON, THIRD_PERSON }

@export var third_person_distance: float = 3.0
@export var mouse_sensitivity: float = 0.0025
@export var pitch_limit_deg: float = 85.0

var mode: Mode = Mode.FIRST_PERSON

@onready var pitch_pivot: Node3D = $PitchPivot
@onready var spring_arm: SpringArm3D = $PitchPivot/SpringArm3D


func _ready() -> void:
	_apply_mode()


func add_look(delta: Vector2) -> void:
	rotation.y -= delta.x * mouse_sensitivity
	var limit := deg_to_rad(pitch_limit_deg)
	pitch_pivot.rotation.x = clampf(
		pitch_pivot.rotation.x - delta.y * mouse_sensitivity, -limit, limit
	)


func get_yaw() -> float:
	return rotation.y


func set_mode(new_mode: Mode) -> void:
	var changed := mode != new_mode
	mode = new_mode
	_apply_mode()
	if changed:
		mode_changed.emit(mode)


func toggle_mode() -> void:
	if mode == Mode.FIRST_PERSON:
		set_mode(Mode.THIRD_PERSON)
	else:
		set_mode(Mode.FIRST_PERSON)


func _apply_mode() -> void:
	spring_arm.spring_length = 0.0 if mode == Mode.FIRST_PERSON else third_person_distance
