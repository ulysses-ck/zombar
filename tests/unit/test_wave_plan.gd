extends GutTest


func test_wave_sizes_per_hour() -> void:
	assert_eq(WavePlan.size_for_hour(18), 3)
	assert_eq(WavePlan.size_for_hour(20), 3)
	assert_eq(WavePlan.size_for_hour(22), 2)
	assert_eq(WavePlan.size_for_hour(0), 2)


func test_total_is_ten_zombies() -> void:
	assert_eq(WavePlan.total_size(), 10)


func test_hours_without_wave_return_zero() -> void:
	assert_eq(WavePlan.size_for_hour(19), 0)
	assert_eq(WavePlan.size_for_hour(23), 0)
	assert_eq(WavePlan.size_for_hour(6), 0)
