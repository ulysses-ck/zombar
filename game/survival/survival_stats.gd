class_name SurvivalStats
extends Node

signal health_changed(health: float, max_health: float)
signal stamina_changed(stamina: float, max_stamina: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_regeneration: float = 20.0
@export var stamina_regeneration_delay: float = 0.8
@export var sprint_drain: float = 12.0

var health: float = 100.0
var stamina: float = 100.0
var _regeneration_delay_left: float = 0.0
var _dead: bool = false


func _ready() -> void:
	reset()


func _physics_process(delta: float) -> void:
	tick(delta)


func reset() -> void:
	_dead = false
	health = max_health
	stamina = max_stamina
	_regeneration_delay_left = 0.0
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)


func damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	damaged.emit(amount)
	if health <= 0.0:
		_dead = true
		died.emit()


func spend_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if _dead or stamina < amount:
		return false
	stamina -= amount
	_regeneration_delay_left = stamina_regeneration_delay
	stamina_changed.emit(stamina, max_stamina)
	return true


func drain_stamina(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	stamina = maxf(stamina - amount, 0.0)
	_regeneration_delay_left = stamina_regeneration_delay
	stamina_changed.emit(stamina, max_stamina)


func tick(delta: float) -> void:
	if _dead or delta <= 0.0:
		return
	if _regeneration_delay_left > 0.0:
		_regeneration_delay_left = maxf(_regeneration_delay_left - delta, 0.0)
		if is_zero_approx(_regeneration_delay_left):
			_regeneration_delay_left = 0.0
		return
	if stamina < max_stamina:
		stamina = minf(stamina + stamina_regeneration * delta, max_stamina)
		stamina_changed.emit(stamina, max_stamina)


func is_dead() -> bool:
	return _dead
