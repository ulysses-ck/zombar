class_name ZombiePerception
extends Node

@export var enabled: bool = true
@export var sight_range: float = 14.0
@export var fov_degrees: float = 110.0
@export var vertical_tolerance: float = 3.5
@export var eye_height: float = 1.6
@export var target_height: float = 1.6
@export var memory_duration: float = 4.0
@export var search_duration: float = 3.0
@export var check_interval: float = 0.2
@export var vision_mask: int = 1 | 2 | 32

var has_seen: bool = false
var last_seen_position: Vector3 = Vector3.ZERO
var memory_left: float = 0.0
var can_see: bool:
	get:
		if not enabled:
			return true
		return _can_see

var _can_see: bool = false
var _timer: float = 0.0
var _owner: Node3D


func _ready() -> void:
	_owner = get_parent() as Node3D


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = check_interval
		_evaluate()
	if _can_see:
		memory_left = memory_duration
	else:
		memory_left = maxf(memory_left - delta, 0.0)


func check_now() -> bool:
	if not enabled:
		return true
	_timer = check_interval
	_evaluate()
	return _can_see


func _evaluate() -> void:
	var target := get_tree().get_first_node_in_group("player") as Node3D
	if _owner == null or target == null:
		_can_see = false
		return
	_can_see = _compute_visibility(target)
	if _can_see:
		last_seen_position = target.global_position
		has_seen = true
		memory_left = memory_duration


func _compute_visibility(target: Node3D) -> bool:
	var eyes := _owner.global_position + Vector3.UP * eye_height
	var head := target.global_position + Vector3.UP * target_height
	var flat := Vector3(head.x - eyes.x, 0.0, head.z - eyes.z)
	if absf(head.y - eyes.y) > vertical_tolerance or flat.length() > sight_range:
		return false
	var forward := -_owner.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return false
	forward = forward.normalized()
	if (
		flat.length() > 0.001
		and forward.angle_to(flat.normalized()) > deg_to_rad(fov_degrees * 0.5)
	):
		return false
	var query := PhysicsRayQueryParameters3D.create(eyes, head, vision_mask)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if _owner is CollisionObject3D:
		query.exclude = [(_owner as CollisionObject3D).get_rid()]
	var hit := _owner.get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.get("collider") == target
