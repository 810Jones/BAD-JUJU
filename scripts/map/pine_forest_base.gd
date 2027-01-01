class_name PineForestBase
extends RefCounted
# Shared constants and helpers for the outdoor map. The ground itself is way/land.gd.

# World position of map point (0,0) at swamp level. Map coordinates are in way/layout.json.
const MAP_OFFSET := Vector3(-515,-14,-367.5)
const GROUND := 1 << 26

static func on_heights(at:Vector3) -> bool:
	return at.y-MAP_OFFSET.y>60 and Land.burned(Land.plan(at))>.5

static func contains(p:Vector3) -> bool:
	return Land.contains(p)

static func route(nav:RID, start:Vector3, goal:Vector3) -> PackedVector3Array:
	# The map exceeds the default polygon search limit. Keep short combat queries
	# at the engine default.
	if start.distance_squared_to(goal) < 10000:
		var near := NavigationServer3D.map_get_path(nav,start,goal,true)
		if near.size() and near[-1].distance_to(goal)<3: return near
	var query := NavigationPathQueryParameters3D.new()
	query.map = nav
	query.start_position = start
	query.target_position = goal
	query.path_search_max_polygons = 200000
	var result := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(query,result)
	return result.path

static func area_name(at:Vector3) -> String:
	return Land.area_name(at)

const MODELS := {"pine":"pine_a","fir":"fir_a","rock":"rock_a","dead":"dead_tree","fern":"fern","grass":"grass","roots":"roots"}

static func _solid_props(parent:StaticBody3D, mesh:Mesh, instances:Array, key:String) -> void:
	# Share one simplified hull across placements of the same imported mesh.
	var hull := mesh.create_convex_shape(true,true)
	for xf:Transform3D in instances:
		if key=="rock" and xf.basis.x.length()<0.28: continue
		var shape := CollisionShape3D.new()
		shape.shape=hull
		shape.transform=xf
		parent.add_child(shape)

static func _trunk(trunks:StaticBody3D,pos:Vector3,size:float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = clampf(size*0.020,0.075,0.53)
	shape.height = 4
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = pos+Vector3.UP*1.7
	trunks.add_child(col)

# The eastern burn scar is hazardous. The trail from the lift to Foggy Pass stays clear.
static func fallout(at:Vector3) -> float:
	if not on_heights(at): return 0.
	var p := at-MAP_OFFSET
	return 1.-smoothstep(6.,22.,Vector2(p.x-376.,p.z-157.).length())
