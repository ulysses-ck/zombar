class_name Zombie
extends CharacterBody3D

enum State { CHASE, WINDUP, RECOVER, STAGGER, FALL, TRAPPED, TRAVERSE, DEAD, SEARCH, SIEGE }

@export var max_health: float = 100.0
@export var speed: float = 4.2
@export var speed_variance: float = 0.08
@export var attack_range: float = 1.5
@export var attack_damage: float = 12.0
@export var windup_duration: float = 0.5
@export var attack_cooldown: float = 1.2
@export var separation_radius: float = 1.0
@export var separation_weight: float = 1.5
@export var gravity: float = 9.8
@export var step_height: float = 0.5
@export var step_forward: float = 0.4
@export var knockback_deceleration: float = 18.0
@export var flash_duration: float = 0.08
@export var sink_duration: float = 0.8
@export var vertical_tolerance: float = 1.2
@export var fall_threshold: float = 0.8
@export var traverse_duration: float = 0.4
@export var path_update_interval: float = 0.5
@export var path_update_jitter: float = 0.2
@export var turn_speed: float = 8.0
@export var siege_radius: float = 6.0
@export var siege_wait_min: float = 3.0
@export var siege_wait_max: float = 5.0

var state: State = State.SIEGE
var health: float = 100.0
var _state_time: float = 0.0
var _target: Node3D
var _target_stats: SurvivalStats
var _perception: ZombiePerception
var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _base_color: Color
var _warning_color := Color(0.75, 0.2, 0.15)
var _flash_tween: Tween
var _move_speed: float
var _agent: NavigationAgent3D
var _safe_velocity := Vector3.ZERO
var _use_agent_velocity := false
var _path_update_timer := 0.0
var _has_path := false
var _inside_well := false
var _exit_point: Node3D
var _airborne_peak_y := 0.0
var _shape: CollisionShape3D
var _traverse_tween: Tween
var _traverse_exit := Vector3.ZERO
var _siege_anchor := Vector3.ZERO
var _has_siege_anchor := false
var _siege_target := Vector3.ZERO
var _siege_has_target := false
var _siege_wait_timer := 0.0
var _search_turning := false
var _traverse_origin_state: State = State.CHASE
var _first_tick_done := false


func _ready() -> void:
	health = max_health
	_move_speed = speed * (1.0 + randf_range(-speed_variance, speed_variance))
	_perception = get_node_or_null("ZombiePerception") as ZombiePerception
	_mesh = $BodyMesh
	_material = _mesh.material_override.duplicate() as StandardMaterial3D
	_mesh.material_override = _material
	_base_color = _material.albedo_color
	_agent = $NavigationAgent3D
	_agent.velocity_computed.connect(_on_velocity_computed)
	_shape = get_node("CollisionShape3D") as CollisionShape3D
	_agent.link_reached.connect(_on_link_reached)
	_airborne_peak_y = global_position.y
	for node in get_tree().get_nodes_in_group("well_volume"):
		var area := node as Area3D
		if area == null:
			continue
		area.body_entered.connect(_on_well_body_entered)
		area.body_exited.connect(_on_well_body_exited)
		if _exit_point == null:
			_exit_point = area.get_node_or_null("ExitPoint") as Node3D
	_target = get_tree().get_first_node_in_group("player") as Node3D
	if _target != null:
		_target_stats = _target.get_node_or_null("SurvivalStats") as SurvivalStats


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if state == State.TRAVERSE:
		return
	if not _has_siege_anchor:
		_siege_anchor = global_position
		_has_siege_anchor = true
	if not _first_tick_done:
		_first_tick_done = true
		if _perception != null and _perception.enabled:
			_perception.check_now()
	_tick_state(delta)
	velocity.y = PlayerMotion.apply_gravity(velocity.y, gravity, delta)
	if _use_agent_velocity:
		velocity.x = _safe_velocity.x
		velocity.z = _safe_velocity.z
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	move_and_slide()
	if state == State.TRAPPED and is_on_floor() and is_on_wall():
		StepClimber.try_step_up(self, motion, step_height + 0.05, step_forward)
	elif (
		state in [State.CHASE, State.SEARCH, State.SIEGE]
		and _use_agent_velocity
		and is_on_floor()
		and is_on_wall()
	):
		StepClimber.try_step_up(self, motion, step_height, step_forward)
	_update_facing(delta)
	_update_fall()


func set_siege_anchor(point: Vector3) -> void:
	_siege_anchor = point
	_has_siege_anchor = true
	_siege_has_target = false
	_siege_wait_timer = 0.0
	_path_update_timer = 0.0


func get_siege_anchor() -> Vector3:
	return _siege_anchor


func _tick_state(delta: float) -> void:
	match state:
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			_tick_windup(delta)
		State.RECOVER:
			_tick_recover(delta)
		State.STAGGER:
			_tick_stagger(delta)
		State.FALL:
			_stop_agent()
		State.TRAPPED:
			_trapped(delta)
		State.SEARCH:
			_tick_search(delta)
		State.SIEGE:
			_tick_siege(delta)


func _is_player_visible() -> bool:
	if _perception == null or not _perception.enabled:
		return true
	return _perception.can_see


func _is_player_visible_now() -> bool:
	if _perception == null or not _perception.enabled:
		return true
	return _perception.check_now()


func _chase(delta: float) -> void:
	if _target == null:
		_stop_agent()
		return
	if _is_player_visible():
		if _is_target_in_reach():
			_enter_windup()
			return
		_navigate_toward(_target.global_position, delta)
		return
	if _perception != null and _perception.has_seen and _perception.memory_left > 0.0:
		_navigate_toward(_perception.last_seen_position, delta)
	elif _perception != null and _perception.has_seen:
		_enter_search()
	else:
		_enter_siege()


func _navigate_toward(destination: Vector3, delta: float) -> void:
	_path_update_timer -= delta
	var path := _agent.get_current_navigation_path()
	var next := _agent.get_next_path_position()
	if path.is_empty():
		_agent.velocity = Vector3.ZERO
		if _has_path:
			_use_agent_velocity = false
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			_use_agent_velocity = false
			var direction := _steering_direction_to(destination)
			velocity.x = direction.x * _move_speed
			velocity.z = direction.z * _move_speed
	else:
		_has_path = true
		_use_agent_velocity = true
		var desired := Vector3.ZERO
		if not _agent.is_navigation_finished():
			var flat := Vector3(next.x - global_position.x, 0.0, next.z - global_position.z)
			if flat.length() > 0.05:
				var combined := flat.normalized() + _separation_vector() * separation_weight
				if combined.length_squared() > 0.0001:
					desired = combined.normalized() * _move_speed
		if not _agent.is_target_reachable():
			var last := path[path.size() - 1]
			var to_last := Vector2(last.x - global_position.x, last.z - global_position.z)
			if to_last.length() < _agent.target_desired_distance:
				desired = Vector3.ZERO
		_agent.velocity = desired
	if _path_update_timer <= 0.0:
		_agent.target_position = destination
		var jitter := path_update_jitter
		_path_update_timer = randf_range(
			path_update_interval - jitter, path_update_interval + jitter
		)


func _enter_chase() -> void:
	state = State.CHASE
	_agent.target_desired_distance = 1.0
	_path_update_timer = 0.0
	_search_turning = false
	_stop_agent()


func _enter_search() -> void:
	if _perception == null or not _perception.has_seen:
		_enter_siege()
		return
	state = State.SEARCH
	_state_time = _perception.search_duration
	_search_turning = false
	_path_update_timer = 0.0
	_has_path = false
	_stop_agent()
	_agent.target_desired_distance = 0.6


func _tick_search(delta: float) -> void:
	if _is_player_visible():
		_enter_chase()
		return
	_state_time -= delta
	if _state_time <= 0.0:
		_enter_siege()
		return
	if _perception == null:
		_enter_siege()
		return
	var offset := _perception.last_seen_position - global_position
	var flat := Vector3(offset.x, 0.0, offset.z)
	if flat.length() <= 0.6:
		_search_turning = true
		_stop_agent()
	else:
		_search_turning = false
		_navigate_toward(_perception.last_seen_position, delta)


func _enter_siege() -> void:
	state = State.SIEGE
	_search_turning = false
	_path_update_timer = 0.0
	_has_path = false
	_siege_has_target = false
	_siege_wait_timer = 0.0
	_stop_agent()
	_agent.target_desired_distance = 0.6


func _tick_siege(delta: float) -> void:
	if _is_player_visible():
		_enter_chase()
		return
	if not _siege_has_target:
		_siege_wait_timer = 0.0
	_siege_wait_timer -= delta
	if _siege_wait_timer <= 0.0:
		_choose_siege_target()
		_siege_wait_timer = randf_range(siege_wait_min, siege_wait_max)
	if _siege_has_target:
		var offset := _siege_target - global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		if flat.length() <= 0.6:
			_stop_agent()
		else:
			_navigate_toward(_siege_target, delta)


func _choose_siege_target() -> void:
	var map := _agent.get_navigation_map()
	if map.is_valid():
		for attempt in 8:
			var angle := randf() * TAU
			var radius := randf_range(0.5, siege_radius)
			var candidate := _siege_anchor + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			var snapped := NavigationServer3D.map_get_closest_point(map, candidate)
			if Vector2(snapped.x - candidate.x, snapped.z - candidate.z).length() > 0.75:
				continue
			if NavigationServer3D.map_get_path(map, global_position, snapped, true, 1).is_empty():
				continue
			_siege_target = snapped
			_siege_has_target = true
			_path_update_timer = 0.0
			return
	_siege_target = _siege_anchor
	_siege_has_target = true
	_path_update_timer = 0.0


func _enter_state_from_perception() -> void:
	if _perception == null or not _perception.enabled:
		_enter_chase()
		return
	if _perception.can_see:
		_enter_chase()
		return
	if _perception.has_seen and _perception.memory_left > 0.0:
		_enter_chase()
		return
	if _perception.has_seen:
		_enter_search()
		return
	_enter_siege()


func _stop_agent() -> void:
	_use_agent_velocity = false
	_safe_velocity = Vector3.ZERO
	_agent.velocity = Vector3.ZERO
	velocity.x = 0.0
	velocity.z = 0.0


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	_safe_velocity = Vector3(safe_velocity.x, 0.0, safe_velocity.z)


func _is_target_in_reach() -> bool:
	if _target == null:
		return false
	var offset := _target.global_position - global_position
	if absf(offset.y) > vertical_tolerance:
		return false
	return Vector2(offset.x, offset.z).length() <= attack_range


func _steering_direction_to(destination: Vector3) -> Vector3:
	var to_destination := destination - global_position
	var direction := Vector3(to_destination.x, 0.0, to_destination.z).normalized()
	direction += _separation_vector() * separation_weight
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()


func _separation_vector() -> Vector3:
	var separation := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("zombies"):
		if node == self or not (node is Node3D):
			continue
		var other := node as Node3D
		var offset := global_position - other.global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		var distance := flat.length()
		if distance > 0.001 and distance < separation_radius:
			separation += flat / distance * (1.0 - distance / separation_radius)
	return separation


func _enter_windup() -> void:
	_stop_agent()
	state = State.WINDUP
	_state_time = windup_duration
	velocity.x = 0.0
	velocity.z = 0.0
	_set_warning(true)


func _tick_windup(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_time -= delta
	if _state_time > 0.0:
		return
	if _is_player_visible_now() and _is_target_in_reach() and _target_stats != null:
		_target_stats.damage(attack_damage)
	_set_warning(false)
	state = State.RECOVER
	_state_time = attack_cooldown


func _tick_recover(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_time -= delta
	if _state_time <= 0.0:
		_enter_state_from_perception()


func _tick_stagger(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, knockback_deceleration * delta)
	velocity.z = move_toward(velocity.z, 0.0, knockback_deceleration * delta)
	_state_time -= delta
	if _state_time <= 0.0:
		_enter_state_from_perception()


func take_damage(amount: float, knockback_velocity: Vector3, stagger_duration: float) -> void:
	if state == State.DEAD or amount <= 0.0:
		return
	_cancel_traverse()
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_set_warning(false)
		_flash()
		_die()
		return
	state = State.STAGGER
	_state_time = maxf(stagger_duration, 0.0)
	_stop_agent()
	velocity = Vector3(knockback_velocity.x, 0.0, knockback_velocity.z)
	_set_warning(false)
	_flash()


func _die() -> void:
	state = State.DEAD
	remove_from_group("zombies")
	collision_layer = 0
	collision_mask = 0
	var shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 1.2, sink_duration)
	tween.tween_callback(queue_free)


func _flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_material.albedo_color = Color.WHITE
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", _base_color, flash_duration)


func _set_warning(enabled: bool) -> void:
	if _material == null:
		return
	_material.albedo_color = _warning_color if enabled else _base_color


func _on_well_body_entered(body: Node3D) -> void:
	if body == self:
		_inside_well = true


func _on_well_body_exited(body: Node3D) -> void:
	if body == self:
		_inside_well = false
		if state == State.TRAPPED:
			_enter_state_from_perception()


func _enter_trapped() -> void:
	state = State.TRAPPED
	_stop_agent()
	_agent.target_desired_distance = 0.4
	_path_update_timer = 0.0
	if _exit_point != null:
		_agent.target_position = _exit_point.global_position


func _trapped(delta: float) -> void:
	_use_agent_velocity = true
	if _exit_point == null:
		_enter_state_from_perception()
		return
	var exit_offset := Vector2(
		global_position.x - _exit_point.global_position.x,
		global_position.z - _exit_point.global_position.z
	)
	if exit_offset.length() < 0.5:
		_enter_state_from_perception()
		return
	_path_update_timer -= delta
	var path := _agent.get_current_navigation_path()
	var next := _agent.get_next_path_position()
	var desired := Vector3.ZERO
	if not path.is_empty() and not _agent.is_navigation_finished():
		var flat := Vector3(next.x - global_position.x, 0.0, next.z - global_position.z)
		if flat.length() > 0.05:
			desired = flat.normalized() * _move_speed
	_agent.velocity = desired
	if _path_update_timer <= 0.0:
		_agent.target_position = _exit_point.global_position
		_path_update_timer = 0.25 if path.is_empty() else 1.0


func _update_fall() -> void:
	if state in [State.TRAVERSE, State.TRAPPED, State.FALL]:
		if state == State.FALL and is_on_floor():
			if _inside_well:
				_enter_trapped()
			else:
				_enter_state_from_perception()
			_airborne_peak_y = global_position.y
		return
	if is_on_floor():
		_airborne_peak_y = global_position.y
		return
	_airborne_peak_y = maxf(_airborne_peak_y, global_position.y)
	if _airborne_peak_y - global_position.y > fall_threshold:
		state = State.FALL
		_use_agent_velocity = false
		_agent.velocity = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0


func _on_link_reached(details: Dictionary) -> void:
	if state not in [State.CHASE, State.SEARCH, State.SIEGE]:
		return
	var entry: Vector3 = details.get("link_entry_position", global_position)
	var exit: Vector3 = details.get("link_exit_position", global_position)
	if not _is_link_enabled(entry, exit):
		_use_agent_velocity = false
		_agent.velocity = Vector3.ZERO
		_safe_velocity = Vector3.ZERO
		_agent.target_position = global_position
		velocity.x = 0.0
		velocity.z = 0.0
		_has_path = false
		_path_update_timer = 0.0
		return
	_traverse_origin_state = state
	state = State.TRAVERSE
	_use_agent_velocity = false
	_agent.velocity = Vector3.ZERO
	_safe_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	_traverse_exit = exit
	_shape.set_deferred("disabled", true)
	global_position = entry
	if _traverse_tween != null and _traverse_tween.is_valid():
		_traverse_tween.kill()
	_traverse_tween = create_tween()
	_traverse_tween.tween_property(self, "global_position", exit, traverse_duration)
	_traverse_tween.tween_callback(_finish_traverse)


func _is_link_enabled(entry: Vector3, exit: Vector3) -> bool:
	var service := get_tree().get_first_node_in_group(NavigationService.GROUP) as NavigationService
	if service == null:
		return true
	return service.is_link_enabled_at(entry, exit)


func _finish_traverse() -> void:
	_traverse_tween = null
	global_position = _traverse_exit
	_shape.set_deferred("disabled", false)
	if _perception == null or not _perception.enabled:
		_enter_chase()
		return
	if _perception.can_see:
		_enter_chase()
		return
	match _traverse_origin_state:
		State.SEARCH:
			_enter_search()
		State.SIEGE:
			_enter_siege()
		_:
			if _perception.has_seen and _perception.memory_left > 0.0:
				_enter_chase()
			elif _perception.has_seen:
				_enter_search()
			else:
				_enter_siege()


func _cancel_traverse() -> void:
	if _traverse_tween != null and _traverse_tween.is_valid():
		_traverse_tween.kill()
	_traverse_tween = null
	if state == State.TRAVERSE:
		global_position = _traverse_exit
		_shape.set_deferred("disabled", false)
		_enter_chase()


func _update_facing(delta: float) -> void:
	if state == State.DEAD or state == State.TRAVERSE:
		return
	if state == State.SEARCH and _search_turning:
		rotation.y = wrapf(rotation.y + turn_speed * delta, -PI, PI)
		return
	var motion := _safe_velocity if _use_agent_velocity else velocity
	var flat := Vector3(motion.x, 0.0, motion.z)
	if flat.length_squared() > 0.04:
		_face_direction(flat, delta)
		return
	if (
		_target != null
		and (state == State.WINDUP or (state == State.CHASE and _is_player_visible()))
	):
		_face_direction(_target.global_position - global_position, delta)


func _face_direction(direction: Vector3, delta: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-flat.x, -flat.z)
	rotation.y = rotate_toward(rotation.y, target_yaw, turn_speed * delta)
