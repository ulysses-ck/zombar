class_name WavePlan
extends RefCounted

const HOURS := [18, 20, 22, 0]
const SIZES := [3, 3, 2, 2]


static func size_for_hour(hour: int) -> int:
	var index := HOURS.find(hour)
	if index < 0:
		return 0
	return int(SIZES[index])


static func total_size() -> int:
	var total := 0
	for size in SIZES:
		total += int(size)
	return total
