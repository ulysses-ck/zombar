class_name Zombie
extends CharacterBody3D

enum State { CHASE, WINDUP, RECOVER, STAGGER, DEAD }

@export var max_health: float = 100.0
@export var speed: float = 4.2
@export var speed_variance: float = 0.08
@export var attack_range: float = 1.5
@export var attack_damage: float = 12.0
@export var windup_duration: float = 0.5
@export var attack_cooldown: float = 1.2
@export var separation_radius: float = 1.0
@export var separation_weight: float = 1.5
@export var gravity: float = 9.8
@export var step_height: float = 0.25
@export var step_forward: float = 0.4
@export var knockback_deceleration: float = 18.0
@export var flash_duration: float = 0.08
@export var sink_duration: float = 0.8
@export var vertical_tolerance: float = 1.2

var state: State = State.CHASE
var health: float = 100.0
var _state_time: float = 0.0
var _target: Node3D
var _target_stats: SurvivalStats
var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _base_color: Color
var _warning_color := Color(0.75, 0.2, 0.15)
var _flash_tween: Tween
var _move_speed: float


func _ready() -> void:
	health = max_health
	_move_speed = speed * (1.0 + randf_range(-speed_variance, speed_variance))
	_mesh = $BodyMesh
	_material = _mesh.material_override.duplicate() as StandardMaterial3D
	_mesh.material_override = _material
	_base_color = _material.albedo_color
	_target = get_tree().get_first_node_in_group("player") as Node3D
	if _target != null:
		_target_stats = _target.get_node_or_null("SurvivalStats") as SurvivalStats


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_state(delta)
	velocity.y = PlayerMotion.apply_gravity(velocity.y, gravity, delta)
	move_and_slide()
	if state == State.CHASE and is_on_floor() and is_on_wall():
		var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
		StepClimber.try_step_up(self, motion, step_height, step_forward)


func _tick_state(delta: float) -> void:
	match state:
		State.CHASE:
			_chase()
		State.WINDUP:
			_tick_windup(delta)
		State.RECOVER:
			_tick_recover(delta)
		State.STAGGER:
			_tick_stagger(delta)


func _chase() -> void:
	if _target == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	if _is_target_in_reach():
		_enter_windup()
		return
	var direction := _steering_direction()
	velocity.x = direction.x * _move_speed
	velocity.z = direction.z * _move_speed


func _is_target_in_reach() -> bool:
	if _target == null:
		return false
	var offset := _target.global_position - global_position
	if absf(offset.y) > vertical_tolerance:
		return false
	return Vector2(offset.x, offset.z).length() <= attack_range


func _steering_direction() -> Vector3:
	var to_target := _target.global_position - global_position
	var direction := Vector3(to_target.x, 0.0, to_target.z).normalized()
	var separation := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("zombies"):
		if node == self or not (node is Node3D):
			continue
		var other := node as Node3D
		var offset := global_position - other.global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		var distance := flat.length()
		if distance > 0.001 and distance < separation_radius:
			separation += flat / distance * (1.0 - distance / separation_radius)
	direction += separation * separation_weight
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()


func _enter_windup() -> void:
	state = State.WINDUP
	_state_time = windup_duration
	velocity.x = 0.0
	velocity.z = 0.0
	_set_warning(true)


func _tick_windup(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_time -= delta
	if _state_time > 0.0:
		return
	if _is_target_in_reach() and _target_stats != null:
		_target_stats.damage(attack_damage)
	_set_warning(false)
	state = State.RECOVER
	_state_time = attack_cooldown


func _tick_recover(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_time -= delta
	if _state_time <= 0.0:
		state = State.CHASE


func _tick_stagger(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, knockback_deceleration * delta)
	velocity.z = move_toward(velocity.z, 0.0, knockback_deceleration * delta)
	_state_time -= delta
	if _state_time <= 0.0:
		state = State.CHASE


func take_damage(amount: float, knockback_velocity: Vector3, stagger_duration: float) -> void:
	if state == State.DEAD or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_set_warning(false)
		_flash()
		_die()
		return
	state = State.STAGGER
	_state_time = maxf(stagger_duration, 0.0)
	velocity = Vector3(knockback_velocity.x, 0.0, knockback_velocity.z)
	_set_warning(false)
	_flash()


func _die() -> void:
	state = State.DEAD
	remove_from_group("zombies")
	collision_layer = 0
	collision_mask = 0
	var shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 1.2, sink_duration)
	tween.tween_callback(queue_free)


func _flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_material.albedo_color = Color.WHITE
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", _base_color, flash_duration)


func _set_warning(enabled: bool) -> void:
	if _material == null:
		return
	_material.albedo_color = _warning_color if enabled else _base_color
