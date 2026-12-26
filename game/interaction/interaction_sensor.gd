class_name InteractionSensor
extends Node3D

signal target_changed(target: Interactable)
signal prompt_changed(prompt: String)

const CHEST_HEIGHT := 1.1

@export var max_distance: float = 2.5
@export var ray_length: float = 6.5
@export var ray_mask: int = 2 | 16
@export var camera_path: NodePath = ^"../CameraRig/PitchPivot/SpringArm3D/Camera3D"
@export var enabled: bool = true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if not enabled:
			_apply_target(null)

var target: Interactable
var prompt: String = ""

var _player: Node3D
var _camera: Camera3D


func _ready() -> void:
	_player = get_parent() as Node3D
	_camera = get_node_or_null(camera_path) as Camera3D


func _physics_process(_delta: float) -> void:
	if not enabled:
		_apply_target(null)
		return
	_update_target()


func _update_target() -> void:
	var found_target := _find_target()
	_apply_target(found_target)
	var found_prompt := target.get_prompt_for(_player) if target != null else ""
	if found_prompt != prompt:
		prompt = found_prompt
		prompt_changed.emit(prompt)


func _find_target() -> Interactable:
	if (
		_player == null
		or _camera == null
		or not _player.is_inside_tree()
		or not _camera.is_inside_tree()
	):
		return null
	var from := _camera.global_position
	var to := from - _camera.global_transform.basis.z * ray_length
	var exclude: Array[RID] = []
	if _player is CollisionObject3D:
		exclude.append((_player as CollisionObject3D).get_rid())
	var query := PhysicsRayQueryParameters3D.create(from, to, ray_mask, exclude)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider := hit.get("collider") as Interactable
	if collider == null:
		return null
	var chest := _player.global_position + Vector3.UP * CHEST_HEIGHT
	var hit_position: Vector3 = hit.get("position", Vector3.ZERO)
	if chest.distance_to(hit_position) > max_distance:
		return null
	if not collider.can_interact(_player):
		return null
	return collider


func _apply_target(new_target: Interactable) -> void:
	if new_target == target:
		return
	target = new_target
	target_changed.emit(target)
	if target == null and not prompt.is_empty():
		prompt = ""
		prompt_changed.emit(prompt)
