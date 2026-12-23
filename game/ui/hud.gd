class_name HUD
extends CanvasLayer

@export var hint_duration: float = 8.0

var _clock: GameClock
var _damage_tween: Tween
var _stamina_tween: Tween
var _hint_hidden := false

@onready var health_bar: ProgressBar = $Root/HealthGroup/HealthBar
@onready var stamina_bar: ProgressBar = $Root/HealthGroup/StaminaBar
@onready var health_label: Label = $Root/HealthGroup/HealthLabel
@onready var stamina_label: Label = $Root/HealthGroup/StaminaLabel
@onready var clock_label: Label = $Root/ClockLabel
@onready var controls_hint: Label = $Root/ControlsHint
@onready var prompt_label: Label = $Root/PromptLabel
@onready var damage_overlay: ColorRect = $Root/DamageOverlay
@onready var end_panel: Control = $Root/EndPanel
@onready var end_title: Label = $Root/EndPanel/Center/EndTitle
@onready var restart_button: Button = $Root/EndPanel/Center/RestartButton
@onready var quit_button: Button = $Root/EndPanel/Center/QuitButton


func _ready() -> void:
	health_label.text = tr("Health")
	stamina_label.text = tr("Stamina")
	controls_hint.text = tr(
		"WASD move · Shift sprint · Left click attack · Right click shove · C camera · E interact"
	)
	restart_button.text = tr("Restart (R)")
	quit_button.text = tr("Quit")
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	end_panel.visible = false
	prompt_label.visible = false
	get_tree().create_timer(hint_duration, true).timeout.connect(_hide_hint)


func bind(clock: GameClock, stats: SurvivalStats, combat: PlayerCombat) -> void:
	_clock = clock
	stats.health_changed.connect(_on_health_changed)
	stats.stamina_changed.connect(_on_stamina_changed)
	stats.damaged.connect(_on_damaged)
	combat.stamina_rejected.connect(_on_stamina_rejected)
	_on_health_changed(stats.health, stats.max_health)
	_on_stamina_changed(stats.stamina, stats.max_stamina)


func bind_interaction(sensor: InteractionSensor) -> void:
	sensor.prompt_changed.connect(_on_prompt_changed)


func _process(_delta: float) -> void:
	if _clock == null:
		return
	var night := _clock.day if _clock.time_of_day >= 12.0 else _clock.day - 1
	clock_label.text = "%s %d   %s" % [tr("Night"), maxi(night, 1), _clock.get_time_string()]


func _unhandled_input(event: InputEvent) -> void:
	if not _hint_hidden:
		if event is InputEventKey and event.pressed:
			_hide_hint()
		elif event is InputEventMouseButton and event.pressed:
			_hide_hint()
	if end_panel.visible and event.is_action_pressed("restart"):
		_on_restart_pressed()


func _on_health_changed(health: float, max_health: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = health


func _on_stamina_changed(stamina: float, max_stamina: float) -> void:
	stamina_bar.max_value = max_stamina
	stamina_bar.value = stamina


func _on_damaged(_amount: float) -> void:
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	damage_overlay.modulate.a = 0.35
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "modulate:a", 0.0, 0.25)


func _on_stamina_rejected() -> void:
	if _stamina_tween != null and _stamina_tween.is_valid():
		_stamina_tween.kill()
	stamina_bar.modulate = Color(1.0, 0.3, 0.3)
	_stamina_tween = create_tween()
	_stamina_tween.tween_property(stamina_bar, "modulate", Color.WHITE, 0.3)


func _on_prompt_changed(prompt: String) -> void:
	if prompt.is_empty():
		prompt_label.visible = false
		prompt_label.text = ""
	else:
		prompt_label.text = "[E] %s" % prompt
		prompt_label.visible = true


func _hide_hint() -> void:
	_hint_hidden = true
	controls_hint.visible = false


func show_end(result: GameSession.Result) -> void:
	if result == GameSession.Result.DIED:
		end_title.text = tr("You died.")
	else:
		end_title.text = tr("You survived the night.")
		end_panel.visible = true
	prompt_label.visible = false
	restart_button.grab_focus()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().quit()
