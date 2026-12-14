extends GutTest


func _make() -> Array:
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 18.0
	clock.reset()
	var stats: SurvivalStats = autofree(SurvivalStats.new())
	stats.reset()
	var session: GameSession = autofree(GameSession.new())
	session.setup(clock, stats)
	return [session, clock, stats]


func test_starts_playing_with_no_result() -> void:
	var context := _make()
	var session: GameSession = context[0]
	assert_eq(session.state, GameSession.State.PLAYING)
	assert_eq(session.result, GameSession.Result.NONE)


func test_hour_five_does_not_end_the_night() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var clock: GameClock = context[1]
	clock.set_time(5.9)
	clock.tick(1.0)
	assert_eq(session.state, GameSession.State.PLAYING)


func test_sunrise_ends_as_survived() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var clock: GameClock = context[1]
	clock.set_time(5.95)
	clock.tick(2.0)
	assert_eq(session.state, GameSession.State.ENDED)
	assert_eq(session.result, GameSession.Result.SURVIVED)


func test_death_ends_as_died() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var stats: SurvivalStats = context[2]
	stats.damage(100.0)
	assert_eq(session.state, GameSession.State.ENDED)
	assert_eq(session.result, GameSession.Result.DIED)


func test_end_is_emitted_only_once() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var clock: GameClock = context[1]
	var stats: SurvivalStats = context[2]
	var results: Array[int] = []
	session.ended.connect(func(result: int) -> void: results.append(result))
	stats.damage(100.0)
	clock.set_time(5.95)
	clock.tick(2.0)
	stats.damage(100.0)
	assert_eq(results.size(), 1)
	assert_eq(results[0], GameSession.Result.DIED)
