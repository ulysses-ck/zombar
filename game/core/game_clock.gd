class_name GameClock
extends Node

signal hour_changed(hour: int)
signal day_changed(day: int)

@export var real_seconds_per_game_day: float = 600.0
@export var start_hour: float = 18.0

var day: int = 1
var time_of_day: float = 18.0


func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	var hours_per_second := 24.0 / real_seconds_per_game_day
	var previous_hour := int(time_of_day)
	time_of_day += delta * hours_per_second
	while time_of_day >= 24.0:
		time_of_day -= 24.0
		day += 1
		day_changed.emit(day)
	if int(time_of_day) != previous_hour:
		hour_changed.emit(int(time_of_day))


func set_time(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)


func reset() -> void:
	day = 1
	time_of_day = fposmod(start_hour, 24.0)


func get_time_string() -> String:
	var hours := int(time_of_day)
	var minutes := int((time_of_day - hours) * 60.0)
	return "%02d:%02d" % [hours, minutes]
