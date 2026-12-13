class_name MeleeArc
extends RefCounted


static func select_targets(
	origin: Vector3,
	forward: Vector3,
	radius: float,
	half_angle_deg: float,
	max_targets: int,
	candidates: Array,
	vertical_tolerance: float = 1.2
) -> Array[Node3D]:
	var selected: Array[Node3D] = []
	if max_targets <= 0 or radius <= 0.0:
		return selected
	var flat_forward := Vector3(forward.x, 0.0, forward.z)
	if flat_forward.length_squared() < 0.000001:
		return selected
	flat_forward = flat_forward.normalized()
	var min_dot := cos(deg_to_rad(half_angle_deg))
	for candidate in candidates:
		if not (candidate is Node3D) or not is_instance_valid(candidate):
			continue
		var node: Node3D = candidate
		var offset := node.global_position - origin
		if absf(offset.y) > vertical_tolerance:
			continue
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		var distance := flat_offset.length()
		if distance > radius:
			continue
		if distance > 0.0 and flat_forward.dot(flat_offset / distance) < min_dot:
			continue
		selected.append(node)
	selected.sort_custom(
		func(a: Node3D, b: Node3D) -> bool:
			var da := (
				Vector2(a.global_position.x - origin.x, a.global_position.z - origin.z)
				. length_squared()
			)
			var db := (
				Vector2(b.global_position.x - origin.x, b.global_position.z - origin.z)
				. length_squared()
			)
			return da < db
	)
	if selected.size() > max_targets:
		selected.resize(max_targets)
	return selected
