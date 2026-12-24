class_name HouseWindow
extends Interactable

@export var link_path: NodePath = ^""
@export var width: float = 1.2
@export var height: float = 1.2
@export var sill: float = 0.9
@export var open_angle_deg: float = 60.0
@export var swing_duration: float = 0.3
@export var starts_open: bool = false

var is_open: bool = false

var _link: NavigationLink3D
var _swing_tween: Tween

@onready var pivot: Node3D = $Pivot
@onready var sash: AnimatableBody3D = $Pivot/Sash
@onready var _shape_front: CollisionShape3D = $InteractionFront
@onready var _shape_back: CollisionShape3D = $InteractionBack


func _ready() -> void:
	if not link_path.is_empty():
		_link = get_node_or_null(link_path) as NavigationLink3D
	is_open = starts_open
	pivot.rotation.y = _target_angle()
	_apply_link_state()
	_sync_interaction_shapes()


func _physics_process(_delta: float) -> void:
	_sync_interaction_shapes()


func get_prompt() -> String:
	if is_open:
		return tr("Close window")
	return tr("Open window")


func interact(_player: Node3D) -> void:
	toggle()


func toggle() -> void:
	is_open = not is_open
	_apply_link_state()
	_animate_swing()
	state_changed.emit()


func _target_angle() -> float:
	if is_open:
		return -deg_to_rad(open_angle_deg)
	return 0.0


func _apply_link_state() -> void:
	if _link != null:
		_link.enabled = is_open


func _animate_swing() -> void:
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	if swing_duration <= 0.0:
		pivot.rotation.y = _target_angle()
		return
	_swing_tween = create_tween()
	_swing_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_swing_tween.tween_property(pivot, "rotation:y", _target_angle(), swing_duration)


func _sync_interaction_shapes() -> void:
	_shape_front.transform = (
		pivot.transform * Transform3D(Basis(), Vector3(width - 0.15, height * 0.5, 0.15))
	)
	_shape_back.transform = (
		pivot.transform * Transform3D(Basis(), Vector3(width - 0.15, height * 0.5, -0.15))
	)
