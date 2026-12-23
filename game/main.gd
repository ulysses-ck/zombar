extends Node3D

@onready var clock: GameClock = $Clock
@onready var player: PlayerController = $Player
@onready var horde: HordeDirector = $HordeDirector
@onready var session: GameSession = $GameSession
@onready var lighting: DayNightLighting = $DayNightLighting
@onready var hud: HUD = $HUD
@onready var sun: DirectionalLight3D = $DirectionalLight3D
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var navigation: NavigationService = $NavigationService


func _ready() -> void:
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	session.setup(clock, stats)
	session.ended.connect(_on_session_ended)
	lighting.setup(clock, sun, world_environment.environment)
	hud.bind(clock, stats, combat)
	var sensor := player.get_node("InteractionSensor") as InteractionSensor
	hud.bind_interaction(sensor)
	await navigation.wait_until_ready()
	horde.setup(clock)


func _on_session_ended(result: GameSession.Result) -> void:
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	hud.show_end(result)
