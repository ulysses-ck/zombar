extends GutTest


func test_reset_applies_start_hour_and_day_one() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 6.0
	clock.reset()
	assert_almost_eq(clock.time_of_day, 6.0, 0.001)
	assert_eq(clock.day, 1)


func test_set_time_wraps_around_midnight() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(24.0)
	assert_almost_eq(clock.time_of_day, 0.0, 0.001)
	clock.set_time(-1.0)
	assert_almost_eq(clock.time_of_day, 23.0, 0.001)


func test_time_string_formats_hours_and_minutes() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(18.5)
	assert_eq(clock.get_time_string(), "18:30")
	clock.set_time(0.0)
	assert_eq(clock.get_time_string(), "00:00")
	clock.set_time(9.25)
	assert_eq(clock.get_time_string(), "09:15")


func test_tick_advances_at_configured_rate() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.real_seconds_per_game_day = 600.0
	clock.set_time(18.0)
	clock.tick(60.0)
	assert_almost_eq(clock.time_of_day, 20.4, 0.001)


func test_midnight_wrap_increments_day() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(23.5)
	var days: Array[int] = []
	var hours: Array[int] = []
	clock.day_changed.connect(func(day: int) -> void: days.append(day))
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.tick(60.0)
	assert_eq(clock.day, 2)
	assert_almost_eq(clock.time_of_day, 1.9, 0.001)
	assert_eq(days, [2])
	assert_eq(hours, [1])


func test_tick_ignores_zero_and_negative_delta() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(12.0)
	clock.tick(0.0)
	clock.tick(-5.0)
	assert_almost_eq(clock.time_of_day, 12.0, 0.001)
	assert_eq(clock.day, 1)


func test_hour_changed_emitted_once_per_hour() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(18.0)
	var hours: Array[int] = []
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.tick(30.0)
	assert_eq(hours, [19])


func test_hour_changed_not_emitted_within_same_hour() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(18.0)
	var hours: Array[int] = []
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.tick(1.0)
	assert_eq(hours.size(), 0)
