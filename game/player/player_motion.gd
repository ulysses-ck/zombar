class_name PlayerMotion
extends RefCounted


static func direction_from_input(input: Vector2, yaw: float) -> Vector3:
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw).normalized()


static func horizontal_velocity(direction: Vector3, speed: float) -> Vector3:
	return Vector3(direction.x * speed, 0.0, direction.z * speed)


static func apply_gravity(current_vertical_speed: float, gravity: float, delta: float) -> float:
	return current_vertical_speed - gravity * delta


static func is_jump_allowed(on_floor: bool, just_pressed: bool) -> bool:
	return on_floor and just_pressed
