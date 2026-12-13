class_name StepClimber
extends RefCounted


static func try_step_up(
	body: CharacterBody3D, motion: Vector3, step_height: float, step_forward: float
) -> bool:
	if motion.length_squared() < 0.0001:
		return false
	var start := body.global_transform
	var direction := Vector3(motion.x, 0.0, motion.z).normalized()
	var forward := direction * (motion.length() + step_forward)
	body.global_position.y += step_height
	if body.move_and_collide(forward, true) != null:
		body.global_transform = start
		return false
	body.global_position += forward
	var from := body.global_position + Vector3.UP * 0.05
	var to := body.global_position - Vector3.UP * (step_height + 0.05)
	var query := PhysicsRayQueryParameters3D.create(from, to, body.collision_mask)
	query.exclude = [body.get_rid()]
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		body.global_transform = start
		return false
	body.global_position = hit.position
	return true
