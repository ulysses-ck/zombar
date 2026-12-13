extends GutTest


func _stats() -> SurvivalStats:
	var stats: SurvivalStats = autofree(SurvivalStats.new())
	stats.reset()
	return stats


func test_reset_restores_full_health_and_stamina() -> void:
	var stats := _stats()
	stats.damage(30.0)
	stats.spend_stamina(40.0)
	stats.reset()
	assert_eq(stats.health, 100.0)
	assert_eq(stats.stamina, 100.0)
	assert_false(stats.is_dead())


func test_damage_reduces_health_and_emits() -> void:
	var stats := _stats()
	var health_events: Array[Vector2] = []
	var damage_events: Array[float] = []
	stats.health_changed.connect(
		func(health: float, maximum: float) -> void: health_events.append(Vector2(health, maximum))
	)
	stats.damaged.connect(func(amount: float) -> void: damage_events.append(amount))
	stats.damage(25.0)
	assert_eq(stats.health, 75.0)
	assert_eq(health_events.size(), 1)
	assert_eq(health_events[0], Vector2(75.0, 100.0))
	assert_eq(damage_events.size(), 1)
	assert_eq(damage_events[0], 25.0)


func test_health_does_not_regenerate() -> void:
	var stats := _stats()
	stats.damage(10.0)
	stats.tick(10.0)
	assert_eq(stats.health, 90.0)


func test_death_emits_once_and_ignores_further_damage() -> void:
	var stats := _stats()
	var deaths: Array[int] = [0]
	stats.died.connect(func() -> void: deaths[0] += 1)
	stats.damage(100.0)
	stats.damage(50.0)
	assert_true(stats.is_dead())
	assert_eq(stats.health, 0.0)
	assert_eq(deaths[0], 1)


func test_spend_stamina_succeeds_with_enough_stamina() -> void:
	var stats := _stats()
	assert_true(stats.spend_stamina(16.0))
	assert_eq(stats.stamina, 84.0)


func test_spend_stamina_is_rejected_without_enough_stamina() -> void:
	var stats := _stats()
	assert_false(stats.spend_stamina(101.0))
	assert_eq(stats.stamina, 100.0)


func test_stamina_waits_for_delay_then_regenerates() -> void:
	var stats := _stats()
	stats.spend_stamina(50.0)
	stats.tick(0.79)
	assert_eq(stats.stamina, 50.0)
	stats.tick(0.01)
	assert_eq(stats.stamina, 50.0)
	stats.tick(1.0)
	assert_almost_eq(stats.stamina, 70.0, 0.001)


func test_sprint_drain_clamps_at_zero_and_delays_regeneration() -> void:
	var stats := _stats()
	stats.drain_stamina(12.0)
	assert_eq(stats.stamina, 88.0)
	stats.drain_stamina(200.0)
	assert_eq(stats.stamina, 0.0)
	stats.tick(0.8)
	assert_eq(stats.stamina, 0.0)
	stats.tick(0.5)
	assert_almost_eq(stats.stamina, 10.0, 0.001)
