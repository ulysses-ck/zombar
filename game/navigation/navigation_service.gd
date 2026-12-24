class_name NavigationService
extends Node

signal navigation_ready
signal region_rebaked(region_id: StringName)

const GROUP := &"navigation_service"
const SYNC_FRAMES := 2
const SETTLE_FRAMES := 4

var _regions: Dictionary = {}
var _links: Dictionary = {}
var _map: RID
var _is_ready := false
var _is_syncing := false


func _ready() -> void:
	add_to_group(GROUP)
	var world := get_viewport().find_world_3d()
	if world == null:
		push_error("NavigationService needs a World3D")
		return
	_map = world.navigation_map
	_discover()
	_sync_map()


func wait_until_ready() -> void:
	if _is_ready:
		return
	await navigation_ready


func find_path(from: Vector3, to: Vector3, layer: int = 1) -> PackedVector3Array:
	if not _is_ready:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(_map, from, to, true, layer)


func is_reachable(from: Vector3, to: Vector3, layer: int = 1) -> bool:
	var path := find_path(from, to, layer)
	if path.is_empty():
		return false
	var last := path[path.size() - 1]
	var flat := Vector2(last.x - to.x, last.z - to.z)
	return flat.length() < 0.5 and absf(last.y - to.y) < 1.0


func register_region(region: NavigationRegion3D, region_id: StringName) -> void:
	if region == null or _regions.has(region_id):
		return
	_regions[region_id] = region


func register_link(link: NavigationLink3D, link_id: StringName) -> void:
	if link == null or _links.has(link_id):
		return
	_links[link_id] = link


func mark_region_dirty(region_id: StringName) -> void:
	var region := _regions.get(region_id) as NavigationRegion3D
	if region == null or not region.is_inside_tree():
		return
	region.bake_navigation_mesh(true)
	await region.bake_finished
	for i in SETTLE_FRAMES:
		await get_tree().physics_frame
	region_rebaked.emit(region_id)


func set_link_enabled(link_id: StringName, enabled: bool) -> void:
	var link := _links.get(link_id) as NavigationLink3D
	if link != null:
		link.enabled = enabled


func set_link_cost(link_id: StringName, cost: float) -> void:
	var link := _links.get(link_id) as NavigationLink3D
	if link != null:
		link.travel_cost = maxf(cost, 0.0)
		link.enter_cost = 0.0


func is_link_enabled_at(entry: Vector3, exit: Vector3, tolerance: float = 0.75) -> bool:
	for node in _links.values():
		var link := node as NavigationLink3D
		if link == null or not link.enabled or not link.is_inside_tree():
			continue
		var start := link.to_global(link.start_position)
		var end := link.to_global(link.end_position)
		var direct := entry.distance_to(start) <= tolerance and exit.distance_to(end) <= tolerance
		var reverse := entry.distance_to(end) <= tolerance and exit.distance_to(start) <= tolerance
		if direct or reverse:
			return true
	return false


func _discover() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for node in parent.find_children("*", "NavigationRegion3D", true, false):
		var region := node as NavigationRegion3D
		if region != null:
			register_region(region, _id_for(region.name, "Region"))
	for node in parent.find_children("*", "NavigationLink3D", true, false):
		var link := node as NavigationLink3D
		if link != null:
			register_link(link, _id_for(link.name, "Link"))


func _id_for(node_name: String, suffix: String) -> StringName:
	return StringName(node_name.trim_suffix(suffix).to_snake_case())


func _sync_map() -> void:
	if _is_syncing:
		return
	_is_syncing = true
	for i in SYNC_FRAMES:
		await get_tree().physics_frame
	for region in _regions.values():
		var nav_region := region as NavigationRegion3D
		if nav_region == null or not nav_region.is_inside_tree():
			continue
		nav_region.bake_navigation_mesh(true)
		await nav_region.bake_finished
	for i in SETTLE_FRAMES:
		await get_tree().physics_frame
	_is_syncing = false
	_is_ready = true
	navigation_ready.emit()
