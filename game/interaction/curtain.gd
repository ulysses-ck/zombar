class_name Curtain
extends Interactable

@export var slide_distance: float = 0.5
@export var slide_duration: float = 0.3
@export var starts_closed: bool = false

var is_closed: bool = false

var _slide_tween: Tween

@onready var left_panel: MeshInstance3D = $LeftPanel
@onready var right_panel: MeshInstance3D = $RightPanel
@onready var vision_blocker: StaticBody3D = $VisionBlocker
@onready var pull: MeshInstance3D = $Pull


func _ready() -> void:
	is_closed = starts_closed
	_apply_blocker()
	_set_panels(not is_closed)


func get_prompt() -> String:
	if is_closed:
		return tr("Open curtains")
	return tr("Close curtains")


func interact(_player: Node3D) -> void:
	toggle()


func toggle() -> void:
	is_closed = not is_closed
	_apply_blocker()
	_animate_panels()
	state_changed.emit()


func _apply_blocker() -> void:
	vision_blocker.collision_layer = 32 if is_closed else 0


func _set_panels(open: bool) -> void:
	left_panel.position.x = -0.3 - (slide_distance if open else 0.0)
	right_panel.position.x = 0.3 + (slide_distance if open else 0.0)


func _animate_panels() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	if slide_duration <= 0.0:
		_set_panels(not is_closed)
		return
	var open := not is_closed
	_slide_tween = create_tween()
	_slide_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(
		left_panel, "position:x", -0.3 - (slide_distance if open else 0.0), slide_duration
	)
	_slide_tween.tween_property(
		right_panel, "position:x", 0.3 + (slide_distance if open else 0.0), slide_duration
	)
