extends GutTest


func test_noon_is_full_light() -> void:
	assert_almost_eq(DayNightLighting.light_factor(12.0), 1.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(17.0), 1.0, 0.001)


func test_night_is_dark() -> void:
	assert_almost_eq(DayNightLighting.light_factor(20.0), 0.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(23.0), 0.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(5.9), 0.0, 0.001)


func test_dusk_interpolates_from_one_to_zero() -> void:
	assert_almost_eq(DayNightLighting.light_factor(18.5), 0.5, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(17.5), 0.8333, 0.001)


func test_dawn_interpolates_from_zero_to_one() -> void:
	assert_almost_eq(DayNightLighting.light_factor(6.0), 0.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(7.0), 0.5, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(8.0), 1.0, 0.001)
