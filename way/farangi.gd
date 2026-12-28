extends Node3D

# Keep the enclosed terrain on its own navigation island below the lift exit.
const OFFSET := PineForestBase.MAP_OFFSET + Vector3(520,0,0)
const WRECK := OFFSET + Vector3(364,30,116)
const EVAC := OFFSET + Vector3(351,31,161)
const SUPPLY := OFFSET + Vector3(361,30,144)
const MEDICAL := OFFSET + Vector3(331,31,186)
const LAIR := OFFSET + Vector3(322,31,199)
const CORRIDOR := [WRECK, SUPPLY, EVAC, MEDICAL, LAIR]

static func contains_point(at:Vector3) -> bool:
	var p := Vector2(at.x,at.z)
	for i in range(1,CORRIDOR.size()):
		var a:Vector3 = CORRIDOR[i-1]
		var b:Vector3 = CORRIDOR[i]
		if Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.z),Vector2(b.x,b.z)).distance_to(p) < 16:
			return true
	return false

func _ready() -> void:
	var ground:MeshInstance3D = $CanyonFloor
	ground.create_trimesh_collision()
	var body:StaticBody3D = ground.get_child(0)
	body.collision_layer |= PineForestBase.GROUND
	body.add_to_group("ravine_ground")
	var region := NavigationRegion3D.new()
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = "ravine_ground"
	nav.cell_size = .5
	nav.cell_height = .25
	nav.agent_max_climb = .5
	nav.agent_radius = .5
	nav.agent_height = 2.0
	nav.filter_baking_aabb = AABB(Vector3(303,24,98),Vector3(81,24,119))
	region.navigation_mesh = nav
	add_child(region)
	region.bake_navigation_mesh(true)

const TOP := PineForestBase.MAP_OFFSET + Vector3(296,70,196)

static func active(run:Dictionary) -> bool:
	return run.get("farangi",false) and (not run.get("lift_open",false) or run.get("below",true))
