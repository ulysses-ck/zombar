class_name PlayerController
extends CharacterBody3D

signal traversal_finished

const ROPE_APPROACH_DURATION := 0.2
const BASE_COLLISION_MASK := 6

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var gravity: float = 9.8
@export var step_height: float = 0.25
@export var step_forward: float = 0.4

var _traversing := false
var _traverse_tween: Tween

@onready var camera_rig: PlayerCameraRig = $CameraRig
@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var stats: SurvivalStats = $SurvivalStats
@onready var interaction: InteractionSensor = $InteractionSensor


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	camera_rig.mode_changed.connect(_on_camera_mode_changed)
	_on_camera_mode_changed(camera_rig.mode)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		camera_rig.add_look(event.screen_relative)
	if event.is_action_pressed("toggle_camera"):
		camera_rig.toggle_mode()
	if event.is_action_pressed("pause"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event.is_action_pressed("interact") and not _traversing and interaction.target != null:
		interaction.target.interact(self)


func _physics_process(delta: float) -> void:
	if _traversing:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := PlayerMotion.direction_from_input(input, camera_rig.get_yaw())
	var wants_sprint := (
		Input.is_action_pressed("run") and direction.length_squared() > 0.0 and is_on_floor()
	)
	var sprinting := wants_sprint and stats.stamina > 0.0
	if sprinting:
		stats.drain_stamina(stats.sprint_drain * delta)
	var speed := run_speed if sprinting else walk_speed
	var horizontal := PlayerMotion.horizontal_velocity(direction, speed)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = PlayerMotion.apply_gravity(velocity.y, gravity, delta)
	if PlayerMotion.is_jump_allowed(is_on_floor(), Input.is_action_just_pressed("jump")):
		velocity.y = jump_velocity
	move_and_slide()
	if is_on_floor() and is_on_wall():
		StepClimber.try_step_up(self, direction * speed * delta, step_height, step_forward)


func _on_camera_mode_changed(mode: PlayerCameraRig.Mode) -> void:
	body_mesh.visible = mode == PlayerCameraRig.Mode.THIRD_PERSON


func is_traversing() -> bool:
	return _traversing


func start_rope_descent(top: Vector3, bottom: Vector3, duration: float) -> void:
	if not _begin_traversal():
		return
	_traverse_tween = create_tween()
	_traverse_tween.tween_property(self, "global_position", top, ROPE_APPROACH_DURATION)
	_traverse_tween.tween_property(
		self, "global_position", bottom, maxf(duration - ROPE_APPROACH_DURATION, 0.01)
	)
	_traverse_tween.tween_callback(_finish_traversal)


func start_rope_ascent(bottom: Vector3, top: Vector3, landing: Vector3, duration: float) -> void:
	if not _begin_traversal():
		return
	_traverse_tween = create_tween()
	_traverse_tween.tween_property(self, "global_position", bottom, ROPE_APPROACH_DURATION)
	_traverse_tween.tween_property(
		self, "global_position", top, maxf(duration - ROPE_APPROACH_DURATION, 0.01)
	)
	_traverse_tween.tween_property(self, "global_position", landing, ROPE_APPROACH_DURATION)
	_traverse_tween.tween_callback(_finish_traversal)


func _begin_traversal() -> bool:
	if _traversing:
		return false
	_traversing = true
	interaction.enabled = false
	velocity = Vector3.ZERO
	collision_layer = 1
	collision_mask = 0
	if _traverse_tween != null and _traverse_tween.is_valid():
		_traverse_tween.kill()
	_traverse_tween = null
	return true


func _finish_traversal() -> void:
	_traverse_tween = null
	_traversing = false
	collision_mask = BASE_COLLISION_MASK
	interaction.enabled = true
	velocity = Vector3.ZERO
	traversal_finished.emit()
