class_name House
extends Node3D

const WALL_LAYER := 2
const NAV_BLOCKER_LAYER := 8
const GROUND_GROUP := &"nav_ground"
const UPPER_GROUP := &"nav_upper"
const PATIO_GROUP := &"nav_patio"
const NAV_CELL_SIZE := 0.2
const NAV_CELL_HEIGHT := 0.25
const NAV_AGENT_RADIUS := 0.4
const NAV_AGENT_HEIGHT := 2.0
const NAV_MAX_CLIMB := 0.25
const NAV_MAX_SLOPE := 45.0
const STAIR_STEPS := 10
const STAIR_BOTTOM_X := -11.75
const STAIR_STEP_WIDTH := 0.5
const STAIR_STEP_HEIGHT := 0.3
const STAIR_STEP_DEPTH := 1.2
const STAIR_Z := -6.7
const DEBUG_REBAKE_ACTION := &"debug_rebake"

var _material: StandardMaterial3D
var _rebake_piece: StaticBody3D

@onready var geometry: Node3D = $Geometry
@onready var ground_region: NavigationRegion3D = $GroundRegion
@onready var upper_region: NavigationRegion3D = $UpperRegion
@onready var patio_region: NavigationRegion3D = $PatioRegion


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.55, 0.57, 0.6)
	_material.roughness = 0.9
	_build_regions()
	_build_house()
	_build_stair_steps()


func _build_regions() -> void:
	var ground_aabb := AABB(Vector3(-14.4, -0.5, -8.4), Vector3(14.8, 1.7, 11.0))
	var upper_aabb := AABB(Vector3(-14.4, -0.5, -8.4), Vector3(14.8, 4.2, 10.8))
	var patio_aabb := AABB(Vector3(-15.2, -2.0, -12.2), Vector3(30.4, 2.8, 24.4))
	ground_region.navigation_mesh = _nav_mesh(GROUND_GROUP, ground_aabb)
	upper_region.navigation_mesh = _nav_mesh(UPPER_GROUP, upper_aabb)
	patio_region.navigation_mesh = _nav_mesh(PATIO_GROUP, patio_aabb)


func _nav_mesh(source_group: StringName, aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = source_group
	mesh.geometry_collision_mask = WALL_LAYER | NAV_BLOCKER_LAYER
	mesh.cell_size = NAV_CELL_SIZE
	mesh.cell_height = NAV_CELL_HEIGHT
	mesh.agent_radius = NAV_AGENT_RADIUS
	mesh.agent_height = NAV_AGENT_HEIGHT
	mesh.agent_max_climb = NAV_MAX_CLIMB
	mesh.agent_max_slope = NAV_MAX_SLOPE
	mesh.filter_baking_aabb = aabb
	return mesh


func _build_house() -> void:
	var both: Array[StringName] = [GROUND_GROUP, UPPER_GROUP]
	var upper: Array[StringName] = [UPPER_GROUP]
	var patio: Array[StringName] = [PATIO_GROUP]
	var ground_patio: Array[StringName] = [GROUND_GROUP, PATIO_GROUP]
	_box(Vector3(-7.0, -0.15, -3.0), Vector3(14.0, 0.3, 10.0), both)
	_box(Vector3(-10.8, 3.0, 1.85), Vector3(6.4, 6.0, 0.3), both)
	_box(Vector3(-3.2, 3.0, 1.85), Vector3(6.4, 6.0, 0.3), both)
	_box(Vector3(-7.0, 4.1, 1.85), Vector3(1.2, 3.8, 0.3), both)
	_box(Vector3(-7.0, 3.0, -7.85), Vector3(14.0, 6.0, 0.3), both)
	_box(Vector3(-13.85, 3.0, -3.0), Vector3(0.3, 6.0, 10.0), both)
	_box(Vector3(-0.15, 0.45, -3.0), Vector3(0.3, 0.9, 10.0), both)
	_box(Vector3(-0.15, 3.0, -3.0), Vector3(0.3, 1.8, 10.0), both)
	_box(Vector3(-0.15, 5.55, -3.0), Vector3(0.3, 0.9, 10.0), both)
	_box(Vector3(-0.15, 4.5, -5.0), Vector3(0.3, 1.2, 6.0), both)
	_box(Vector3(-0.15, 4.5, 0.6), Vector3(0.3, 1.2, 2.8), both)
	_box(Vector3(-0.15, 1.5, 0.6), Vector3(0.3, 1.2, 2.8), both)
	_box(Vector3(-0.15, 1.5, -5.0), Vector3(0.3, 1.2, 6.0), both)
	_box(Vector3(-5.0, 1.5, -5.0), Vector3(0.3, 3.0, 6.0), both)
	_box(Vector3(-5.0, 1.5, 0.6), Vector3(0.3, 3.0, 2.8), both)
	_box(Vector3(-11.95, 1.5, -4.0), Vector3(3.5, 3.0, 0.3), both)
	_box(Vector3(-3.5, 2.85, -3.0), Vector3(7.0, 0.3, 10.0), upper)
	_box(Vector3(-13.0, 2.85, -3.0), Vector3(2.0, 0.3, 10.0), upper)
	_box(Vector3(-9.5, 2.85, -1.95), Vector3(5.0, 0.3, 7.9), upper)
	_box(Vector3(-5.0, 4.5, -5.0), Vector3(0.3, 3.0, 6.0), upper)
	_box(Vector3(-5.0, 4.5, 0.6), Vector3(0.3, 3.0, 2.8), upper)
	_box(Vector3(-9.5, 3.5, -5.83), Vector3(5.0, 1.0, 0.14), upper)
	_box(Vector3(-12.07, 3.5, -6.8), Vector3(0.14, 1.0, 1.8), upper)
	_box(
		Vector3(-9.44855, 1.414251, -6.7),
		Vector3(5.830952, 0.2, 1.2),
		both,
		Vector3(0, 0, 0.5404195),
		false
	)
	_box(Vector3(0.0, -0.5, -10.0), Vector3(30.0, 1.0, 4.0), patio)
	_box(Vector3(0.0, -0.5, 7.0), Vector3(30.0, 1.0, 10.0), patio)
	_box(Vector3(-14.5, -0.5, -3.0), Vector3(1.0, 1.0, 10.0), patio)
	_box(Vector3(7.5, -0.5, -6.15), Vector3(15.0, 1.0, 3.7), patio)
	_box(Vector3(7.5, -0.5, 0.65), Vector3(15.0, 1.0, 2.7), patio)
	_box(Vector3(2.6, -0.5, -2.5), Vector3(5.2, 1.0, 3.6), patio)
	_box(Vector3(11.9, -0.5, -2.5), Vector3(6.2, 1.0, 3.6), patio)
	_box(Vector3(7.0, -1.65, -2.5), Vector3(3.0, 0.3, 3.0), patio)
	_box(Vector3(7.75, -0.75, -4.15), Vector3(2.1, 1.5, 0.3), patio)
	_box(Vector3(7.0, -0.75, -0.85), Vector3(3.0, 1.5, 0.3), patio)
	_box(Vector3(5.35, -0.75, -2.5), Vector3(0.3, 1.5, 3.6), patio)
	_box(Vector3(8.65, -0.75, -2.5), Vector3(0.3, 1.5, 3.6), patio)
	_box(
		Vector3(6.1, -0.836619, -3.049972),
		Vector3(1.2, 0.2, 3.001666),
		patio,
		Vector3(0.5232783, 0, 0)
	)
	_box(Vector3(-7.0, -0.15, 2.0), Vector3(1.8, 0.3, 1.2), ground_patio)
	_rebake_piece = _box(Vector3(2.5, 0.6, -3.0), Vector3(0.3, 1.2, 4.0), patio)
	_rebake_piece.name = "RebakePiece"


func _box(
	position: Vector3,
	size: Vector3,
	groups: Array[StringName],
	rotation := Vector3.ZERO,
	with_mesh := true
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	body.position = position
	body.rotation = rotation
	for group in groups:
		body.add_to_group(group)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if with_mesh:
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh_instance.mesh = mesh
		mesh_instance.material_override = _material
		body.add_child(mesh_instance)
	geometry.add_child(body)
	return body


func _build_stair_steps() -> void:
	for i in STAIR_STEPS:
		var step := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(STAIR_STEP_WIDTH, STAIR_STEP_HEIGHT, STAIR_STEP_DEPTH)
		step.mesh = mesh
		step.material_override = _material
		step.position = Vector3(
			STAIR_BOTTOM_X + STAIR_STEP_WIDTH * i,
			STAIR_STEP_HEIGHT * 0.5 + STAIR_STEP_HEIGHT * i,
			STAIR_Z
		)
		geometry.add_child(step)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(DEBUG_REBAKE_ACTION):
		toggle_rebake_piece()


func toggle_rebake_piece() -> void:
	if _rebake_piece == null:
		return
	var layer := 0 if _rebake_piece.collision_layer != 0 else WALL_LAYER
	_rebake_piece.collision_layer = layer
	_request_rebake(&"patio")


func _request_rebake(region_id: StringName) -> void:
	var services := get_tree().get_nodes_in_group(NavigationService.GROUP)
	if services.is_empty():
		return
	var service := services[0] as NavigationService
	if service == null:
		return
	await service.mark_region_dirty(region_id)
