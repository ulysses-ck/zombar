class_name Rope
extends Interactable

const UPPER_FLOOR_TOLERANCE := 0.5
const LOWER_FLOOR_TOLERANCE := 1.5

@export var window_path: NodePath = ^""
@export var top_path: NodePath = ^"Top"
@export var bottom_path: NodePath = ^"Bottom"
@export var landing_path: NodePath = ^"Landing"
@export var duration: float = 1.4

var _window: HouseWindow
var _top: Node3D
var _bottom: Node3D
var _landing: Node3D


func _ready() -> void:
	_window = get_node_or_null(window_path) as HouseWindow
	_top = get_node_or_null(top_path) as Node3D
	_bottom = get_node_or_null(bottom_path) as Node3D
	_landing = get_node_or_null(landing_path) as Node3D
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


func get_prompt_for(player: Node3D) -> String:
	if not _is_window_open():
		return ""
	if player != null and _is_lower_side(player):
		return tr("Climb rope")
	return tr("Descend rope")


func can_interact(player: Node3D) -> bool:
	if not _is_window_open() or player == null or _top == null:
		return false
	if player.has_method("is_traversing") and bool(player.call("is_traversing")):
		return false
	var y := player.global_position.y
	if y >= _top.global_position.y - UPPER_FLOOR_TOLERANCE:
		return player.has_method("start_rope_descent")
	if _is_lower_side(player):
		return _landing != null and player.has_method("start_rope_ascent")
	return false


func interact(player: Node3D) -> void:
	if not can_interact(player) or _top == null or _bottom == null:
		return
	if _is_lower_side(player):
		player.call(
			"start_rope_ascent",
			_bottom.global_position,
			_top.global_position,
			_landing.global_position,
			duration
		)
	else:
		player.call("start_rope_descent", _top.global_position, _bottom.global_position, duration)


func _is_lower_side(player: Node3D) -> bool:
	return (
		_top != null and player.global_position.y <= _top.global_position.y - LOWER_FLOOR_TOLERANCE
	)
