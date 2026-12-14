class_name GameSession
extends Node

signal ended(result: Result)

enum Result { NONE, SURVIVED, DIED }
enum State { PLAYING, ENDED }

var state: State = State.PLAYING
var result: Result = Result.NONE
var _clock: GameClock
var _stats: SurvivalStats


func setup(clock: GameClock, stats: SurvivalStats) -> void:
	_clock = clock
	_stats = stats
	if not _clock.hour_changed.is_connected(_on_hour_changed):
		_clock.hour_changed.connect(_on_hour_changed)
	if not _stats.died.is_connected(_on_died):
		_stats.died.connect(_on_died)


func _on_hour_changed(hour: int) -> void:
	if hour == 6:
		finish(Result.SURVIVED)


func _on_died() -> void:
	finish(Result.DIED)


func finish(new_result: Result) -> void:
	if state == State.ENDED or new_result == Result.NONE:
		return
	state = State.ENDED
	result = new_result
	ended.emit(result)
