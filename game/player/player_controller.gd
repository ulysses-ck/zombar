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
	if event.is_action_pressed("interact") and interaction.target != null:
		interaction.target.interact(self)


func _physics_process(delta: float) -> void:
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
