class_name ScoutDressing
extends RefCounted






const ZONES: = preload("res://scripts/map/zones_v1.gd")
const CC0_GLTF: = "res://assets/cc0/models/%s/%s_1k.gltf"
const ENV_GLB: = "res://assets/env/pbr/%s/model.glb"
const CARVE_HALF_CAP: = 2.5
const TRUNK_SIZE: = Vector3(0.9, 4.0, 0.9)
const SAPLING_SIZE: = Vector3(0.22, 0.8, 0.22)
const WALL_CARVE_HALF: = 0.7


static func place(world: Node3D) -> void :
	if world.get_node_or_null("ScoutDressing") != null:
		return
	var root: = Node3D.new()
	root.name = "ScoutDressing"
	world.add_child(root)
	var low: bool = ZONES.low_quality()
	_forest(world, root, low)
	if bool(world.get_meta("forest_only", true)):
		_bound_forest(world, root, low)


	_pickups(world, root, low)
	_camp_and_big(world, root, low)
	_region_assets(world, root)
	_trail_refuge(root)
	_school(world, root, low)


static func _trail_refuge(root: Node3D) -> void:
	var refuge := Node3D.new()
	refuge.name = "SupplyTrailRefuge"
	refuge.position = Vector3(-310, 0, -78)
	refuge.add_to_group("map_safe_ground")
	refuge.set_meta("radius", 9.0)
	root.add_child(refuge)
	var planks: Mesh = EnvAssets.mesh("survival/resource-planks")
	if planks:
		var deck := MeshInstance3D.new()
		deck.name = "RefugeDeck"
		deck.mesh = planks
		deck.scale = Vector3.ONE * 2.4
		deck.position = Vector3(0, 0.08, 0)
		refuge.add_child(deck)
	var post: Mesh = EnvAssets.mesh("survival/signpost")
	if post:
		var marker := MeshInstance3D.new()
		marker.name = "RefugeMarker"
		marker.mesh = post
		marker.position = Vector3(1.8, 0, -1.6)
		marker.rotation.y = 0.5
		refuge.add_child(marker)
	var light := OmniLight3D.new()
	light.name = "RefugeLamp"
	light.light_color = Color(1.0, 0.72, 0.38)
	light.omni_range = 7.0
	light.light_energy = 0.65
	light.position = Vector3(0, 2.1, 0)
	refuge.add_child(light)


static func _region_assets(world: Node3D, root: Node3D) -> void:
	var region_root := Node3D.new()
	region_root.name = "ForestRegionAssets"
	root.add_child(region_root)
	var specs: Array = [
		["camp_edge","tree_pineTallA_detailed",Vector3(-278,0,-72),0.3,6.0,"none"],
		["camp_edge","tree_pineTallB_detailed",Vector3(-278,0,-66),1.5,6.0,"none"],
		["camp_edge","plant_bushDetailed",Vector3(-275,0,-74),0.8,2.5,"none"],
		["camp_edge","plant_bushLarge",Vector3(-282,0,-72),2.0,3.0,"none"],
		["camp_edge","rock_smallA",Vector3(-283,0,-62),0.6,2.5,"none"],
		["fallen_timber","log_large",Vector3(-309,0,-119),0.7,3.0,"aabb"],
		["fallen_timber","log",Vector3(-305,0,-124),2.1,3.0,"aabb"],
		["fallen_timber","stump_old",Vector3(-313,0,-116),0.4,3.0,"none"],
		["fallen_timber","stump_round",Vector3(-311,0,-132),1.0,3.0,"none"],
		["fallen_timber","tree_pineRoundC",Vector3(-320,0,-127),1.2,5.0,"none"],
		["burn_scar","tree_thin_dark",Vector3(-365,0,-154),0.9,6.0,"none"],
		["burn_scar","tree_tall_dark",Vector3(-377,0,-147),2.1,6.0,"none"],
		["burn_scar","tree_default_dark",Vector3(-371,0,-166),0.5,6.0,"none"],
		["burn_scar","rock_largeA",Vector3(-356,0,-169),0.7,3.0,"aabb"],
		["burn_scar","fence_planks",Vector3(-349,0,-155),1.6,3.0,"none"],
		["tangled_grove","plant_bush",Vector3(-345,0,-36),0.2,3.0,"none"],
		["tangled_grove","grass_large",Vector3(-348,0,-13),0.9,3.0,"none"],
		["tangled_grove","hanging_moss",Vector3(-362,0,-8),1.7,6.0,"none"],
		["tangled_grove","mushroom_redGroup",Vector3(-357,0,-30),0.4,2.0,"none"],
		["tangled_grove","mushroom_tanGroup",Vector3(-352,0,-40),1.4,2.0,"none"],
		["school_rise","tree_oak",Vector3(-311,0,13),0.5,6.0,"none"],
		["school_rise","tree_detailed",Vector3(-338,0,15),1.8,6.0,"none"],
		["school_rise","tree_fat",Vector3(-297,0,8),0.4,6.0,"none"],
		["school_rise","crops_bambooStageB",Vector3(-331,0,30),2.0,4.0,"none"],
		["school_rise","tree_pineDefaultA",Vector3(-306,0,34),0.9,6.0,"none"]
	]
	for spec in specs:
		var key := "nature/" + str(spec[1])
		var mesh: Mesh = EnvAssets.mesh(key)
		if mesh == null:
			push_warning("Forest region asset missing: " + key)
			continue
		var holder := Node3D.new()
		holder.name = "Region_%s_%s" % [spec[0],spec[1]]
		holder.position = spec[2]
		holder.rotation.y = float(spec[3])
		holder.scale = Vector3.ONE * float(spec[4])
		holder.set_meta("forest_region",spec[0])
		region_root.add_child(holder)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position.y = -mesh.get_aabb().position.y
		mi.visibility_range_end = 105.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		_add_solid(world, holder, str(spec[5]))
	region_root.set_meta("asset_count", specs.size())


static func _forest(world: Node3D, root: Node3D, low: bool) -> void :


	var n: = Node3D.new()
	n.name = "area_forest"
	root.add_child(n)




	if not EnvPolyhaven.available():
		_place_piece(world, n, "fir_tree_01", "fir_tree_01_c_LOD0", Vector3(-375, 0, -40), 0.2, 1.0, "trunk")
		_place_piece(world, n, "fir_tree_01", "fir_tree_01_c_LOD0", Vector3(-300, 0, -96), 1.1, 0.9, "trunk")
		_place_piece(world, n, "fir_tree_01", "fir_tree_01_c_LOD0", Vector3(-392, 0, 16), 0.6, 1.05, "trunk")
		_place_piece(world, n, "pine_sapling_small", "pine_sapling_small_a", Vector3(-325, 0, -28), 0.4, 1.0, "sapling")
		_place_piece(world, n, "pine_sapling_small", "pine_sapling_small_b", Vector3(-360, 0, 18), 2.2, 1.1, "sapling")
	if low:
		return
	_place(world, n, "fern_02", Vector3(-328, 0, -28), 0.3, 1.0, "none")
	_place(world, n, "fern_02", Vector3(-368, 0, -18), 1.4, 1.0, "none")
	_place(world, n, "shrub_04", Vector3(-310, 0, 8), 0.8, 1.0, "none")
	_place(world, n, "shrub_04", Vector3(-350, 0, -30), 2.0, 1.0, "none")
	_place_piece(world, n, "grass_medium_01", "grass_medium_01_mid_a_LOD0", Vector3(-325, 0, -15), 0.5, 1.0, "none")
	_place_piece(world, n, "grass_medium_01", "grass_medium_01_mid_b_LOD0", Vector3(-365, 0, 4), 1.7, 1.0, "none")
	_place(world, n, "dry_branches_medium_01", Vector3(-355, 0, -36), 0.9, 1.0, "none")
	_place(world, n, "moss_01", Vector3(-305, 0, 14), 0.2, 1.0, "none")
	_place(world, n, "boulder_01", Vector3(-388, 0, -88), 0.4, 1.0, "aabb")


static func add_swamp(world: Node3D) -> void :
	var root: = world.get_node_or_null("ScoutDressing")
	if root == null or root.get_node_or_null("area_swamp") != null:
		return
	_swamp(world, root, ZONES.low_quality())


static func _bound_forest(world: Node3D, root: Node3D, _low: bool) -> void :
	var n: = Node3D.new()
	n.name = "forest_bound"
	root.add_child(n)
	var x: = -420.0
	while x < -24.0:
		if x < -350.0 or x > -294.0:
			_place(world, n, "modular_chainlink_fence", Vector3(x, 0, 56), 0.0, 1.0, "aabb")
		x += 22.0
	if not EnvPolyhaven.available():
		var z: = -180.0
		while z < 48.0:
			_place_piece(world, n, "fir_tree_01", "fir_tree_01_c_LOD0", Vector3(-430, 0, z), 0.3, 1.0, "trunk")
			z += 28.0


static func _school_gate(root: Node3D) -> void :
	var area: = Area3D.new()
	area.name = "SchoolGate"
	area.position = Vector3(-322, 1.2, 28)
	area.monitoring = true
	area.monitorable = false
	area.set_script(load("res://scripts/school_gate.gd"))
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(6.0, 2.4, 2.0)
	shape.shape = box
	area.add_child(shape)
	root.add_child(area)


static func _swamp(world: Node3D, root: Node3D, low: bool) -> void :
	var n: = Node3D.new()
	n.name = "area_swamp"
	root.add_child(n)
	_place(world, n, "tree_stump_01", Vector3(-340, 0, 48), 0.3, 1.0, "aabb")
	_place(world, n, "tree_stump_02", Vector3(-300, 0, 70), 1.1, 1.0, "aabb")
	_place(world, n, "dead_tree_trunk", Vector3(-370, 0, 88), 0.6, 1.0, "aabb")
	_place(world, n, "single_root", Vector3(-330, 0, 60), 0.2, 1.0, "aabb")

	_place_piece(world, n, "modular_wooden_pier", "modular_wooden_pier_section_01", Vector3(-280, 0, 96), 1.57, 1.0, "aabb")
	_place(world, n, "fern_02", Vector3(-350, 0, 52), 0.8, 1.0, "none")
	if not low:
		_place(world, n, "weed_plant_02", Vector3(-310, 0, 80), 0.4, 1.0, "none")
		_place(world, n, "nettle_plant", Vector3(-360, 0, 72), 1.3, 1.0, "none")
		_place(world, n, "moss_01", Vector3(-325, 0, 90), 0.5, 1.0, "none")
		_place(world, n, "moss_wood", Vector3(-265, 0, 108), 0.0, 1.0, "none")
	_plane(n, "swamp_dock_planks", Vector3(-278, 0.04, 100), Vector2(6, 2.2), "moss_wood", 0.2)
	_plane(n, "swamp_log_deck", Vector3(-286, 0.05, 92), Vector2(3.5, 1.4), "wooden_rough_planks", 0.7)


static func _school(_world: Node3D, root: Node3D, _low: bool) -> void:
	var school := load("res://assets/env/models/tevy/school.glb") as PackedScene
	if not school:
		return
	var building: Node3D = school.instantiate()
	building.name = "area_ruined_school"
	building.position = Vector3(-318.85, 0, 15.4)
	building.scale = Vector3.ONE * 0.55
	root.add_child(building)
	for mesh in building.find_children("*", "MeshInstance3D", true, false):
		mesh.create_trimesh_collision()


static func _underground(world: Node3D, root: Node3D, low: bool) -> void :
	var n: = Node3D.new()
	n.name = "area_underground"
	root.add_child(n)
	var origin: = Vector3(-352, 0, 22)
	_box(n, "crypt_floor", origin + Vector3(0, 0.02, 0), Vector3(5.0, 0.05, 4.2), 0.0, "castle_brick_01")
	_box(n, "crypt_wall_l", origin + Vector3(-2.55, 1.5, 0), Vector3(0.18, 3.0, 4.2), 0.0, "medieval_wall_02")
	_box(n, "crypt_wall_r", origin + Vector3(2.55, 1.5, 0), Vector3(0.18, 3.0, 4.2), 0.0, "castle_brick_01")
	_box(n, "crypt_wall_b", origin + Vector3(0, 1.5, -2.15), Vector3(5.0, 3.0, 0.18), 0.0, "medieval_wall_02")
	_decal_vert(n, "crypt_leak", origin + Vector3(-2.45, 1.6, -0.4), Vector2(1.0, 2.4), "Leaking004")
	var spots: Array = [
		[origin + Vector3(0.0, 0, 2.0), "large_castle_door", 3.14, 1.0, "aabb"], 
		[origin + Vector3(-1.6, 0, 0.6), "treasure_chest", 0.5, 1.0, "aabb"], 
		[origin + Vector3(1.5, 0, 0.8), "wooden_crate_02", 0.3, 1.0, "aabb"], 
		[origin + Vector3(1.7, 0, -1.2), "modular_industrial_pipes_01", 0.8, 1.0, "aabb"], 
		[origin + Vector3(-2.0, 0, -1.4), "wooden_lantern_01", 0.2, 1.0, "none"], 
		[origin + Vector3(2.0, 0, 1.4), "Lantern_01", 5.0, 1.0, "none"], 
		[origin + Vector3(0.4, 0, -1.6), "root_cluster_02", 0.4, 1.0, "aabb"], 
	]
	for s in spots:
		_place(world, n, s[1], s[0], s[2], s[3], s[4])
	if not low:
		_place(world, n, "large_iron_gate", origin + Vector3(-8.0, 0, 4.0), 0.4, 1.0, "aabb")
		_place(world, n, "gothic_statue", origin + Vector3(-6.0, 0, -2.0), 2.6, 1.0, "aabb")


		_place_piece(world, n, "modular_fort_01", "modular_fort_01_wall_thin_straight_03", Vector3(-355.4, 0, 25.2), 0.0, 0.4, "wall")
		_place_piece(world, n, "modular_fort_01", "modular_fort_01_wall_thick_end_01", Vector3(-348.8, 0, 25.0), 3.34, 0.4, "wall")


static func _debris(world: Node3D, root: Node3D, low: bool) -> void :
	var n: = Node3D.new()
	n.name = "area_debris"
	root.add_child(n)
	_place(world, n, "Barrel_01", Vector3(-360, 0, -150), 0.3, 1.0, "aabb")
	_place(world, n, "Barrel_01", Vector3(-358, 0, -148), 1.6, 1.0, "aabb")
	_place(world, n, "covered_car", Vector3(-322, 0, -166), 0.7, 1.0, "aabb")
	_place(world, n, "old_tyre", Vector3(-318, 0, -160), 0.4, 1.0, "none")
	_place(world, n, "rusted_wheel_rim_01", Vector3(-314, 0, -162), 1.1, 1.0, "none")
	_place(world, n, "concrete_road_barrier_02", Vector3(-370, 0, -140), 0.2, 1.0, "aabb")
	_place(world, n, "cement_bag", Vector3(-348, 0, -154), 0.5, 1.0, "aabb")

	_place_piece(world, n, "modular_chainlink_fence", "modular_chainlink_fence", Vector3(-330, 0, -144), 0.9, 1.0, "aabb")
	if not low:
		_place(world, n, "Barrel_01", Vector3(-240, 0, -64), 0.2, 1.0, "aabb")
		_place(world, n, "cement_bag", Vector3(-246, 0, -58), 1.4, 1.0, "aabb")
	_plane(n, "debris_planks", Vector3(-344, 0.04, -146), Vector2(2.4, 1.2), "weathered_planks", 0.4)
	_plane(n, "debris_iron", Vector3(-336, 0.05, -152), Vector2(1.8, 1.0), "worn_corrugated_iron", 0.9)
	_plane(n, "asphalt_damage", Vector3(-338, 0.03, -138), Vector2(3.0, 2.2), "AsphaltDamageSet001", 0.15)


static func _pickups(world: Node3D, root: Node3D, low: bool) -> void :
	var n: = Node3D.new()
	n.name = "area_survival_pickups"
	root.add_child(n)

	var items: Array = [
		[Vector3(-370, 0, -150), "medical_box", 0.3, 1.0], 
		[Vector3(-310, 0, -172), "long_life_food", 1.0, 1.0], 
		[Vector3(-341, 0, -132), "plastic_bottle_gallon", 0.5, 1.0], 
		[Vector3(-310, 0, -40), "metal_jerrycan", 0.2, 1.0], 
		[Vector3(-369, 0, -96), "vintage_flashlight", 1.2, 1.0], 
		[Vector3(-293, 0, -104), "crowbar_01", 0.8, 1.0], 
		[Vector3(-376, 0, 6), "ammo_box", 0.4, 1.0], 
	]
	if low:
		items = items.slice(0, 4)
	for s in items:
		_place(world, n, s[1], s[0], s[2], s[3], "none")


static func _camp_and_big(world: Node3D, root: Node3D, low: bool) -> void :
	var n: = Node3D.new()
	n.name = "area_camp_big"
	root.add_child(n)

	place_campsite(n, Omj.MENU_CAMP)
	if not low:
		_place(world, n, "mountainside", Vector3(-396, 0, -160), 1.2, 1.0, "aabb")



static func place_campsite(parent: Node3D, at: Vector3) -> void :
	var pit_at: = at + Vector3(1.7, 0.0, 0.5)
	_mesh_at(parent, EnvPBR.model("stone_fire_pit"), "FirePit", pit_at, 0.3, 1.45)
	var fire:=Campfire.new()
	fire.position=pit_at+Vector3.UP*0.22
	parent.add_child(fire)
	fire._flames.preprocess=0.8
	fire._light.light_energy=0.65
	
	var stool: Mesh = EnvPBR.model("folding_wooden_stool")
	_mesh_at(parent, stool, "StoolA", pit_at + Vector3(0.15, 0.0, -1.55), 0.4, 1.25)
	_mesh_at(parent, stool, "StoolB", pit_at + Vector3(1.85, 0.0, 1.55), 2.6, 1.25)
	var light: = OmniLight3D.new()
	light.name = "CampfireLight"
	light.light_color = Color("ff8a3a")
	light.light_energy = 2.2
	light.omni_range = 8.0
	light.shadow_enabled = false
	light.position = pit_at + Vector3(0, 0.7, 0)
	parent.add_child(light)


static func _mesh_at(parent: Node3D, mesh: Mesh, node_name: String, at: Vector3, yaw: float, scale: float) -> void :
	if mesh == null:
		return
	var mi: = MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	var lift: = - mesh.get_aabb().position.y * scale
	mi.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at + Vector3(0, lift, 0))
	parent.add_child(mi)


static func _place(world: Node3D, parent: Node3D, id: String, pos: Vector3, rot_y: float, scale: float, solid: String, snap: bool = true) -> void :
	var packed: PackedScene = _load_scene(id)
	if packed == null:
		return
	var o: Node3D = packed.instantiate()
	o.name = "scout_%s_%d_%d" % [id, int(pos.x), int(pos.z)]
	o.position = pos
	o.rotation.y = rot_y
	o.scale = Vector3.ONE * scale
	parent.add_child(o)
	if snap:
		_snap_to_y0(o)
	_add_solid(world, o, solid)


static func _place_piece(world: Node3D, parent: Node3D, id: String, piece_name: String, pos: Vector3, rot_y: float, scale: float, solid: String, snap: bool = true) -> void :
	var packed: PackedScene = _load_scene(id)
	if packed == null:
		return
	var o: = _take_piece(packed, piece_name)
	if o == null:
		return
	o.name = "scout_%s_%s_%d_%d" % [id, piece_name, int(pos.x), int(pos.z)]
	o.position = pos
	o.rotation.y = rot_y
	o.scale = Vector3.ONE * scale
	parent.add_child(o)
	if snap:
		_snap_to_y0(o)
	_add_solid(world, o, solid)


static func _take_piece(packed: PackedScene, piece_name: String) -> Node3D:
	var kit: = packed.instantiate() as Node3D
	if kit == null:
		return null
	var piece: = kit.find_child(piece_name, true, false) as Node3D
	if piece == null:
		kit.free()
		return null
	var holder: = Node3D.new()
	var basis: = piece.transform.basis
	piece.owner = null
	piece.get_parent().remove_child(piece)
	holder.add_child(piece)
	piece.transform = Transform3D(basis, Vector3.ZERO)
	kit.free()
	return holder


static func _snap_to_y0(o: Node3D) -> void :
	var box: = _global_aabb(o)
	if box.size == Vector3.ZERO:
		return
	o.position.y += - box.position.y


static func _global_aabb(o: Node3D) -> AABB:
	var box: = AABB()
	var first: = true
	var list: Array = o.find_children("*", "MeshInstance3D", true, false)
	if o is MeshInstance3D:
		list.append(o)
	for mi in list:
		var xf: = Transform3D.IDENTITY
		if (mi as Node).is_inside_tree():
			xf = (mi as MeshInstance3D).global_transform
		else:
			var chain: Array = []
			var n: Node = mi
			while n is Node3D:
				chain.append(n)
				if n == o:
					break
				n = n.get_parent()
			chain.reverse()
			for node in chain:
				xf *= (node as Node3D).transform
		var b: AABB = xf * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func _add_solid(world: Node3D, o: Node3D, mode: String) -> void :
	if mode == "" or mode == "none" or mode == "false":
		return
	if mode == "trunk":
		var body: = StaticBody3D.new()
		body.collision_layer = 1
		body.add_to_group("nav_source")
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = TRUNK_SIZE
		shape.shape = box
		shape.position = Vector3(0, TRUNK_SIZE.y * 0.5, 0)
		body.add_child(shape)
		o.add_child(body)
		_carve_capped(o, 1.2)
		return
	if mode == "sapling":
		var body: = StaticBody3D.new()
		body.collision_layer = 1
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = SAPLING_SIZE
		shape.shape = box
		shape.position = Vector3(0, SAPLING_SIZE.y * 0.5, 0)
		body.add_child(shape)
		o.add_child(body)

		return
	if mode == "wall":
		_add_aabb_capped(o)
		_carve_capped(o, WALL_CARVE_HALF)
		return
	_add_aabb_capped(o)
	_carve_capped(o, CARVE_HALF_CAP)



static func _add_aabb_capped(o: Node3D) -> void :
	var aabb: = AABB()
	var first: = true
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		var local: AABB = mi.transform * mi.get_aabb()
		aabb = local if first else aabb.merge(local)
		first = false
	if first:
		return
	var size: = aabb.size
	size.x = minf(size.x, 4.0)
	size.z = minf(size.z, 4.0)
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group("nav_source")
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = aabb.get_center()
	body.add_child(shape)
	o.add_child(body)


static func _carve_capped(o: Node3D, max_half: float) -> void :
	for body in o.find_children("*", "StaticBody3D", false, false):
		var cs: CollisionShape3D = null
		if body.get_child_count() > 0:
			cs = body.get_child(0) as CollisionShape3D
		if cs == null or not (cs.shape is BoxShape3D):
			continue
		var sz: Vector3 = (cs.shape as BoxShape3D).size * o.scale
		var h: = minf(maxf(sz.x, sz.z) * 0.5 + 0.5, max_half)
		var ob: = NavigationObstacle3D.new()
		ob.name = "nav_carve"
		ob.avoidance_enabled = false
		ob.affect_navigation_mesh = true
		ob.height = 2.0
		ob.vertices = PackedVector3Array([Vector3( - h, 0, - h), Vector3(h, 0, - h), Vector3(h, 0, h), Vector3( - h, 0, h)])
		ob.position = cs.position * Vector3(1, 0, 1)
		ob.add_to_group("nav_source")
		o.add_child(ob)


static func _load_scene(id: String) -> PackedScene:
	var paths: PackedStringArray = [
		CC0_GLTF % [id, id + "_used"], 
		CC0_GLTF % [id, id], 
		ENV_GLB % id, 
	]
	if id == "metal_jerrycan":
		paths.append("res://assets/env/pbr/metal_jerrycan_green/model.glb")
	for p in paths:
		if ResourceLoader.exists(p):
			var packed: = load(p) as PackedScene
			if packed:
				return packed
	return null


static func _mat(id: String) -> StandardMaterial3D:
	if id == "":
		return null
	var dir: = "res://assets/cc0/materials/%s/" % id
	var has_diff: = ResourceLoader.exists(dir + "diff.jpg") or ResourceLoader.exists(dir + "diff.png")
	if not has_diff and ThemePBR.web_tex_path(dir + "diff.jpg") != "":
		has_diff = ResourceLoader.exists(ThemePBR.web_tex_path(dir + "diff.jpg"))
	if not has_diff:
		return null
	var m: StandardMaterial3D = ThemePBR.material(id)
	if m:
		m = m.duplicate()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		return m
	return null


static func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, rot_y: float, mat_id: String) -> void :
	var mi: = MeshInstance3D.new()
	var box: = BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat: = _mat(mat_id)
	if mat:
		mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.name = name
	parent.add_child(mi)



static func _opacity_path(mat_id: String) -> String:
	var op: = "res://assets/cc0/materials/%s/opacity.jpg" % mat_id
	var alt: = ThemePBR.web_tex_path(op)
	if OS.has_feature("web") and alt != "" and ResourceLoader.exists(alt):
		return alt
	if ResourceLoader.exists(op):
		return op
	op = "res://assets/cc0/materials/%s/opacity.png" % mat_id
	if ResourceLoader.exists(op):
		return op
	return ""


static func _decal_mat(mat_id: String) -> Material:
	var base: = _mat(mat_id)
	var op_path: = _opacity_path(mat_id)
	if base == null:
		return null
	if op_path == "":
		base.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return base
	var shader: = Shader.new()
	shader.code = "shader_type spatial;\nrender_mode cull_disabled, blend_mix, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;\nuniform sampler2D albedo_tex : source_color;\nuniform sampler2D opacity_tex;\nuniform float albedo_mul : hint_range(0.1, 1.0) = 1.0;\nvoid fragment() {\n\tvec4 c = texture(albedo_tex, UV);\n\tALBEDO = c.rgb * albedo_mul;\n\tROUGHNESS = 0.92;\n\tMETALLIC = 0.0;\n\tfloat a = texture(opacity_tex, UV).r;\n\tALPHA = a;\n\tif (a < 0.12) {\n\t\tdiscard;\n\t}\n}\n"
















	var sm: = ShaderMaterial.new()
	sm.shader = shader
	if base.albedo_texture:
		sm.set_shader_parameter("albedo_tex", base.albedo_texture)
	var opac: = load(op_path) as Texture2D
	if opac:
		sm.set_shader_parameter("opacity_tex", opac)

	if mat_id.begins_with("AsphaltDamage"):
		sm.set_shader_parameter("albedo_mul", 0.42)
	else:
		sm.set_shader_parameter("albedo_mul", 0.75)
	return sm


static func _plane(parent: Node3D, name: String, pos: Vector3, size: Vector2, mat_id: String, rot_y: float) -> void :
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var use_decal: = mat_id.begins_with("Leaking") or mat_id.begins_with("AsphaltDamage")
	var mat: Material = _decal_mat(mat_id) if use_decal else _mat(mat_id)
	if mat and mat is StandardMaterial3D and not use_decal:
		var st: = (mat as StandardMaterial3D).duplicate()
		st.uv1_triplanar = false
		st.uv1_scale = Vector3(size.x / 2.0, size.y / 2.0, 1.0)
		mat = st
	if mat:
		mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.name = name
	parent.add_child(mi)


static func _decal_vert(parent: Node3D, name: String, pos: Vector3, size: Vector2, mat_id: String) -> void :


	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var mat: = _decal_mat(mat_id)
	if mat:
		mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(0, 0, PI * 0.5)
	mi.name = name
	parent.add_child(mi)
