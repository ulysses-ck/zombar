class_name PlayerCombat
extends Node

signal stamina_rejected

@export var attack_damage: float = 40.0
@export var attack_stamina_cost: float = 16.0
@export var attack_cooldown: float = 0.45
@export var attack_radius: float = 2.4
@export var attack_half_angle_deg: float = 65.0
@export var attack_max_targets: int = 3
@export var attack_knockback: float = 4.5
@export var attack_stagger: float = 0.25
@export var attack_hit_delay: float = 0.08
@export var shove_damage: float = 5.0
@export var shove_stamina_cost: float = 24.0
@export var shove_cooldown: float = 0.7
@export var shove_radius: float = 2.6
@export var shove_half_angle_deg: float = 55.0
@export var shove_max_targets: int = 5
@export var shove_knockback: float = 8.0
@export var shove_stagger: float = 0.6
@export var shove_hit_delay: float = 0.12
@export var vertical_tolerance: float = 1.2
@export var swing_duration: float = 0.28
@export var hitstop_enabled: bool = true
@export var hitstop_duration: float = 0.04
@export var hitstop_time_scale: float = 0.1
@export var stats_path: NodePath = ^"../SurvivalStats"
@export var camera_rig_path: NodePath = ^"../CameraRig"
@export var bat_pivot_path: NodePath = ^"../CameraRig/BatPivot"

var _stats: SurvivalStats
var _camera_rig: PlayerCameraRig
var _bat_pivot: Node3D
var _bat_rest_rotation: Vector3
var _cooldown_left: float = 0.0
var _swing_tween: Tween


func _ready() -> void:
	_stats = get_node(stats_path)
	_camera_rig = get_node(camera_rig_path)
	_bat_pivot = get_node(bat_pivot_path)
	_bat_rest_rotation = _bat_pivot.rotation


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if Input.is_action_just_pressed("attack"):
		try_attack()
	if Input.is_action_just_pressed("shove"):
		try_shove()


func try_attack() -> bool:
	if _is_player_traversing():
		return false
	if _cooldown_left > 0.0:
		return false
	if not _stats.spend_stamina(attack_stamina_cost):
		stamina_rejected.emit()
		return false
	_cooldown_left = attack_cooldown
	_play_swing()
	_schedule_hit(attack_hit_delay, false)
	return true


func try_shove() -> bool:
	if _is_player_traversing():
		return false
	if _cooldown_left > 0.0:
		return false
	if not _stats.spend_stamina(shove_stamina_cost):
		stamina_rejected.emit()
		return false
	_cooldown_left = shove_cooldown
	_play_swing()
	_schedule_hit(shove_hit_delay, true)
	return true


func _is_player_traversing() -> bool:
	var player := get_parent() as PlayerController
	return player != null and player.is_traversing()


func _schedule_hit(delay: float, is_shove: bool) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void: _resolve_hit(is_shove))


func _resolve_hit(is_shove: bool) -> void:
	var origin := (get_parent() as Node3D).global_position
	var forward := -_camera_rig.global_transform.basis.z
	forward.y = 0.0
	var candidates: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("zombies"):
		if node is Node3D:
			candidates.append(node as Node3D)
	var targets := MeleeArc.select_targets(
		origin,
		forward,
		shove_radius if is_shove else attack_radius,
		shove_half_angle_deg if is_shove else attack_half_angle_deg,
		shove_max_targets if is_shove else attack_max_targets,
		candidates,
		vertical_tolerance
	)
	for target in targets:
		var zombie := target as Zombie
		if zombie == null or zombie.state == Zombie.State.DEAD:
			continue
		var knockback := target.global_position - origin
		knockback.y = 0.0
		knockback = knockback.normalized() * (shove_knockback if is_shove else attack_knockback)
		zombie.take_damage(
			shove_damage if is_shove else attack_damage,
			knockback,
			shove_stagger if is_shove else attack_stagger
		)
	if not targets.is_empty():
		_start_hitstop()


func _play_swing() -> void:
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	_bat_pivot.rotation = _bat_rest_rotation
	_swing_tween = create_tween()
	_swing_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(
		_bat_pivot, "rotation:y", _bat_rest_rotation.y - deg_to_rad(75.0), swing_duration * 0.35
	)
	_swing_tween.tween_property(
		_bat_pivot, "rotation:y", _bat_rest_rotation.y + deg_to_rad(55.0), swing_duration * 0.4
	)
	_swing_tween.tween_property(_bat_pivot, "rotation", _bat_rest_rotation, swing_duration * 0.25)


func _start_hitstop() -> void:
	if not hitstop_enabled or Engine.time_scale != 1.0:
		return
	Engine.time_scale = hitstop_time_scale
	var timer := get_tree().create_timer(hitstop_duration, true, false, true)
	timer.timeout.connect(func() -> void: Engine.time_scale = 1.0)
