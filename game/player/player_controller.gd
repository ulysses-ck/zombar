class_name PlayerController
extends CharacterBody3D

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var gravity: float = 9.8
@export var step_height: float = 0.25
@export var step_forward: float = 0.4

@onready var camera_rig: PlayerCameraRig = $CameraRig
@onready var body_mesh: MeshInstance3D = $BodyMesh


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


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := PlayerMotion.direction_from_input(input, camera_rig.get_yaw())
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed
	var horizontal := PlayerMotion.horizontal_velocity(direction, speed)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = PlayerMotion.apply_gravity(velocity.y, gravity, delta)
	if PlayerMotion.is_jump_allowed(is_on_floor(), Input.is_action_just_pressed("jump")):
		velocity.y = jump_velocity
	move_and_slide()
	if is_on_floor() and is_on_wall():
		_try_step_up(direction * speed * delta)


func _try_step_up(motion: Vector3) -> bool:
	if motion.length_squared() < 0.0001:
		return false
	var start := global_transform
	var direction := Vector3(motion.x, 0.0, motion.z).normalized()
	var forward := direction * (motion.length() + step_forward)
	global_position.y += step_height
	if move_and_collide(forward, true) != null:
		global_transform = start
		return false
	global_position += forward
	var from := global_position + Vector3.UP * 0.05
	var to := global_position - Vector3.UP * (step_height + 0.05)
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_transform = start
		return false
	global_position = hit.position
	return true


func _on_camera_mode_changed(mode: PlayerCameraRig.Mode) -> void:
	body_mesh.visible = mode == PlayerCameraRig.Mode.THIRD_PERSON
