class_name HordeDirector
extends Node3D

@export var zombie_scene: PackedScene = preload("res://game/zombies/zombie.tscn")
@export var spawn_height: float = 0.1

var _clock: GameClock
var _spawn_points: Array[Marker3D] = []
var _spawn_index: int = 0
var _spawned_hours: Dictionary = {}


func _ready() -> void:
	for child in get_children():
		if child is Marker3D:
			_spawn_points.append(child)


func setup(clock: GameClock) -> void:
	_clock = clock
	if not _clock.hour_changed.is_connected(_on_hour_changed):
		_clock.hour_changed.connect(_on_hour_changed)
	_spawn_wave(int(_clock.time_of_day))


func _on_hour_changed(hour: int) -> void:
	_spawn_wave(hour)


func _spawn_wave(hour: int) -> void:
	var size := WavePlan.size_for_hour(hour)
	if size <= 0 or _spawned_hours.has(hour):
		return
	_spawned_hours[hour] = true
	for _count in size:
		_spawn_zombie()


func _spawn_zombie() -> void:
	if _spawn_points.is_empty():
		return
	var point := _spawn_points[_spawn_index % _spawn_points.size()]
	_spawn_index += 1
	var zombie: Zombie = zombie_scene.instantiate()
	add_child(zombie)
	zombie.global_position = point.global_position + Vector3.UP * spawn_height
