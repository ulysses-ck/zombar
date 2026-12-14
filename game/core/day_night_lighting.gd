class_name DayNightLighting
extends Node

@export var sun_min_energy: float = 0.05
@export var sun_max_energy: float = 1.0
@export var ambient_min_energy: float = 0.12
@export var ambient_max_energy: float = 0.6
@export var sky_min_energy: float = 0.05
@export var sky_max_energy: float = 1.0
@export var day_color: Color = Color(1.0, 0.92, 0.78)
@export var night_color: Color = Color(0.55, 0.65, 0.9)

var _clock: GameClock
var _sun: DirectionalLight3D
var _environment: Environment


func setup(clock: GameClock, sun: DirectionalLight3D, environment: Environment) -> void:
	_clock = clock
	_sun = sun
	_environment = environment
	apply(_clock.time_of_day)


func _process(_delta: float) -> void:
	if _clock != null:
		apply(_clock.time_of_day)


# La lectura por frame es intencional: el reloj solo emite horas enteras y la noche
# necesita un degradado continuo entre las 17:00 y las 20:00.
static func light_factor(hour: float) -> float:
	var normalized := fposmod(hour, 24.0)
	if normalized >= 8.0 and normalized < 17.0:
		return 1.0
	if normalized >= 17.0 and normalized < 20.0:
		return 1.0 - (normalized - 17.0) / 3.0
	if normalized >= 20.0 or normalized < 6.0:
		return 0.0
	return (normalized - 6.0) / 2.0


func apply(hour: float) -> void:
	var factor := light_factor(hour)
	if _sun != null:
		_sun.light_energy = lerpf(sun_min_energy, sun_max_energy, factor)
		_sun.light_color = night_color.lerp(day_color, factor)
	if _environment != null:
		_environment.ambient_light_energy = lerpf(ambient_min_energy, ambient_max_energy, factor)
		_environment.background_energy_multiplier = lerpf(sky_min_energy, sky_max_energy, factor)
