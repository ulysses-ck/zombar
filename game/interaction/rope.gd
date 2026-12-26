class_name Rope
extends Interactable

const UPPER_FLOOR_TOLERANCE := 0.5

@export var window_path: NodePath = ^""
@export var top_path: NodePath = ^"Top"
@export var bottom_path: NodePath = ^"Bottom"
@export var duration: float = 1.4

var _window: HouseWindow
var _top: Node3D
var _bottom: Node3D


func _ready() -> void:
	_window = get_node_or_null(window_path) as HouseWindow
	_top = get_node_or_null(top_path) as Node3D
	_bottom = get_node_or_null(bottom_path) as Node3D
	if _window != null:
		_window.state_changed.connect(_on_window_state_changed)
	_sync_enabled()


func _on_window_state_changed() -> void:
	_sync_enabled()


func _is_window_open() -> bool:
	return _window != null and _window.is_open


func _sync_enabled() -> void:
	collision_layer = 16 if _is_window_open() else 0


func get_prompt() -> String:
	if _is_window_open():
		return tr("Descend rope")
	return ""


func can_interact(player: Node3D) -> bool:
	if not _is_window_open() or player == null:
		return false
	if player.has_method("is_traversing") and bool(player.call("is_traversing")):
		return false
	if _top != null and player.global_position.y < _top.global_position.y - UPPER_FLOOR_TOLERANCE:
		return false
	return player.has_method("start_rope_descent")


func interact(player: Node3D) -> void:
	if not can_interact(player) or _top == null or _bottom == null:
		return
	player.call("start_rope_descent", _top.global_position, _bottom.global_position, duration)
