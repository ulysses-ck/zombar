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


func _nearest_siege_anchor(from: Vector3) -> Vector3:
	var best := from
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("siege_point"):
		var marker := node as Node3D
		if marker == null:
			continue
		var offset := Vector2(marker.global_position.x - from.x, marker.global_position.z - from.z)
		var distance := offset.length()
		if distance < best_distance:
			best_distance = distance
			best = marker.global_position
	return best


func _spawn_zombie() -> void:
	if _spawn_points.is_empty():
		return
	var point := _spawn_points[_spawn_index % _spawn_points.size()]
	_spawn_index += 1
	var spawn_position := point.global_position + Vector3.UP * spawn_height
	var zombie: Zombie = zombie_scene.instantiate()
	zombie.set_siege_anchor(_nearest_siege_anchor(point.global_position))
	add_child(zombie)
	zombie.global_position = spawn_position
