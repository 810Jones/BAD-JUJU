class_name PineForestBase
extends Node3D

const ORIGIN := Vector3(-245,0,-52.5)
const CLEARING := Vector3(50,1.13,25)
const RIVER := 1 << 27
const GROUND := 1 << 26
const PLATEAU := 1 << 25
const Habitats := preload("res://way/park_habitats.gd")
const Sites := preload("res://way/park_sites.gd")
const Plants := preload("res://scripts/menu/menu_shrubs.gd")

const MAP_OFFSET := ORIGIN - Vector3(270,14,315)
const BOUNDS := Rect2(173,12,194,400)

static func on_heights(at:Vector3) -> bool:
	var p := at-MAP_OFFSET
	return p.x>265 and p.z>79 and p.z<216 and p.y>63

static func contains(p:Vector3) -> bool:
	var local := p - MAP_OFFSET
	if Rect2(366,98,22,106).has_point(Vector2(local.x,local.z)): return true
	return BOUNDS.has_point(Vector2(local.x,local.z)) or WestValley.contains(p)

static func route(nav:RID, start:Vector3, goal:Vector3) -> PackedVector3Array:
	# A direct bake can thread between overlapping faces under the west
	# lip. Send both the trail marker and navigation through the ridge.
	var a:=start-MAP_OFFSET
	var b:=goal-MAP_OFFSET
	var leaving:=_east_lip(a) and b.y<60 and b.x<400
	var returning:=_east_lip(b) and a.y<60 and a.x<400
	if leaving or returning:
		var summit:=MAP_OFFSET+Vector3(284,100,40)
		var ascent:=_path(nav,start,summit)
		var descent:=_path(nav,summit,goal)
		if not ascent.is_empty() and ascent[-1].distance_to(summit)<2. and descent.size()>1:
			ascent.append_array(descent.slice(1))
			return ascent
	return _path(nav,start,goal)

static func _east_lip(p:Vector3) -> bool:
	return p.y>63 and p.x>275 and p.x<390 and p.z>75 and p.z<220

static func _path(nav:RID,start:Vector3,goal:Vector3) -> PackedVector3Array:
	# The mountain and park together exceed the default polygon search limit.
	# Keep short combat queries at the engine default.
	if start.distance_squared_to(goal) < 10000:
		return NavigationServer3D.map_get_path(nav,start,goal,true)
	var query := NavigationPathQueryParameters3D.new()
	query.map = nav
	query.start_position = start
	query.target_position = goal
	query.path_search_max_polygons = 40000
	var result := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(query,result)
	return result.path

static func thicket(p: Vector3) -> float:
	return smoothstep(12,74,-p.z)*smoothstep(-14,40,-p.x)

static func area_name(at:Vector3) -> String:
	var p := at-ORIGIN
	if on_heights(at):
		return "Foggy Pass" if at.z-MAP_OFFSET.z<104 else "Burned Heights"
	if at.x-MAP_OFFSET.x<BOUNDS.position.x and WestValley.contains(at): return WestValley.area_name(at)
	if p.z < -100: return "Harim" if p.y > 40 else "Mountain foothills"
	if p.x < -38 and p.z < -59 and p.y < -5: return "Swamp fringe"
	if Habitats.meadow_radius(Vector2(p.x,p.z))<18: return "Flower meadow"
	if Vector2(p.x,p.z).distance_to(Habitats.LAKE)<24: return "Mirror Lake"
	if thicket(p)>0.35: return "Overgrown banks"
	if Habitats.bed(p)>.55: return "Dry creek"
	if Vector2(p.x-67,p.z+62).length()<35: return "Barren ridge"
	if Vector2(p.x-3,p.z+2).length()<38: return "Dense pines"
	return "Pine Forest"

const DIR := "res://assets/env/pine_forest/"
const TERRAIN = preload("res://assets/env/pine_forest/terrain.obj")
const MODELS := {"pine":"pine_a","fir":"fir_a","rock":"rock_a","dead":"dead_tree","fern":"fern","grass":"grass","roots":"roots"}

func _ready() -> void:
	var soil := ShaderMaterial.new()
	soil.shader = preload("res://scripts/map/pine_ground.gdshader")
	for key in ["forest_ground_04","rocky_trail","mossy_rock","forest_leaves_04"]:
		soil.set_shader_parameter(key,load(EnvPolyhaven.TEX+"terrain_"+key+"_diff.jpg"))
	for key in ["grass_ground","mud_cracked_dry_riverbed_002"]:
		for channel in ["diff","nor_gl"]:
			var id:String=key+"_"+channel
			soil.set_shader_parameter(id,load("res://way/soil/"+id+".jpg"))
	var ground:=WestValley.paint_lane(_levelled_terrain())
	_surface("Terrain",ground,soil,true)
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/map/pine_river.gdshader")
	water.set_shader_parameter("panorama",EnvPolyhaven.sky_texture())
	_surface("River",Habitats.lake_surface(load(DIR+"river_water.obj")),water,false)
	var river := get_node("River") as MeshInstance3D
	river.create_trimesh_collision()
	river.get_child(0).collision_layer = RIVER
	river.get_child(0).collision_mask = 0
	add_to_group(WaterQuery.GROUP)
	for id in ["01","02","03","01_001"]:
		var stone := StandardMaterial3D.new()
		stone.albedo_texture = load(DIR+"montaigle_ruins_"+id.left(2)+"_diff.jpg")
		stone.cull_mode = BaseMaterial3D.CULL_DISABLED
		_surface("Ruins"+id,load(DIR+"montaigle_ruins_"+id+".obj"),stone,true)
	var groups := {"CecropiaTree01":[], "Bamboo01":[], "Banana01":[], "ElephantEar":[], "TropicFern01":[]}
	for key in MODELS:
		groups[key] = []
	var trunks := StaticBody3D.new()
	trunks.name = "Trunks"
	trunks.add_to_group("nav_source")
	add_child(trunks)
	var file := FileAccess.open(DIR+"placements.txt", FileAccess.READ)
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size()<6: continue
		var key := row[0]
		var pos := Vector3(float(row[1]),float(row[2]),float(row[3]))
		var size := float(row[4])
		pos=Habitats.widen(pos)
		pos.y-=Habitats.bed(pos)*.68
		if Vector2(pos.x-CLEARING.x,pos.z-CLEARING.z).length()<6.5: continue
		if absf(pos.z+32)<2.7 and pos.x>16 and pos.x<41: continue
		if Habitats.landing(pos):continue
		if Habitats.opens_glade(pos) and key in ["pine","fir","dead","fern"]: continue
		if Sites.cleared(pos+ORIGIN) or WestValley.on_lane(pos+ORIGIN): continue
		var dry := Vector2(pos.x-67,pos.z+62).length()
		if dry<35 and key!="rock":
			if key!="dead" or dry<9: continue
		if key in ["pine","fir"]:
			if size>1.4:
				_trunk(trunks,pos,size)
			pos.y -= 0.08
			var wet := thicket(pos)
			if wet>0.26 and fposmod(float(row[5]),1.0)<wet*1.7:
				var species := fposmod(float(row[5])*17,1.0)
				key = "CecropiaTree01" if species<.74 else ("Banana01" if species<.94 else "Bamboo01")
				size = clampf(size/14,.65,1.25)
		groups[key].append(Transform3D(Basis(Vector3.UP,float(row[5])).scaled(Vector3.ONE*size),pos))
	_understory(groups,trunks)
	var terrain_arrays:=ground.surface_get_arrays(0)
	Habitats.dress(self,terrain_arrays)
	Habitats.perimeter(self,terrain_arrays,groups)
	Habitats.dock(self)
	for species in ["CecropiaTree01","Bamboo01","Banana01","ElephantEar","TropicFern01"]:
		for part in Plants._meshes("res://way/"+species+".glb"):
			var mesh:Mesh = part.mesh
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as StandardMaterial3D
				if mat and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
					mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold=.42
					mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			var instances := []
			for xf:Transform3D in groups[species]: instances.append(xf*part.xf)
			var tall:bool = species in ["CecropiaTree01","Bamboo01","Banana01"]
			EnvPolyhaven.cells(self,mesh,instances,species,0,36 if tall else 15,8)
	for key in MODELS:
		var tree: bool = key in ["pine","fir"]
		for lod in ([0,1,2,3] if tree else [1]):
			var mesh := EnvPBR.impostor("fir_a" if key=="fir" else "fir_b",.47,1.0) if lod==3 else EnvPolyhaven.mesh(MODELS[key],lod)
			var xforms: Array = groups[key].duplicate()
			if key in ["rock","dead","roots"]:
				_solid_props(trunks,mesh,xforms,key)
			if tree:
				for i in xforms.size():
					xforms[i].basis = xforms[i].basis.scaled(Vector3.ONE/mesh.get_aabb().size.y)
			EnvPolyhaven.cells(self,mesh,xforms,"PH_"+key+str(lod),[0,6,15,34][lod] if tree else 0,[6,15,34,140][lod] if tree else (15 if key in ["grass","fern"] else 22),8,tree and lod==0)

func _levelled_terrain() -> Mesh:
	var arrays := TERRAIN.surface_get_arrays(0)
	var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var mask:=PackedVector2Array()
	mask.resize(points.size())
	for i in points.size():
		points[i]=Habitats.widen(points[i])
		var bed:=Habitats.bed(points[i])
		points[i].y = Sites.levelled(points[i]+ORIGIN)-ORIGIN.y-bed*.68
		mask[i]=Vector2(bed,0)
	arrays[Mesh.ARRAY_TEX_UV2]=mask
	arrays[Mesh.ARRAY_VERTEX] = points
	var ground := ArrayMesh.new()
	ground.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return ground

func depth_at(pos:Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(pos.x,maxf(30.,pos.y+3.),pos.z), Vector3(pos.x,-20,pos.z),RIVER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return 0.0 if hit.is_empty() else maxf(0.0,hit.position.y-pos.y)

static func _solid_props(parent:StaticBody3D, mesh:Mesh, instances:Array, key:String) -> void:
	# Share one simplified hull across placements of the same imported mesh.
	var hull := mesh.create_convex_shape(true,true)
	for xf:Transform3D in instances:
		if key=="rock" and xf.basis.x.length()<0.28: continue
		var shape := CollisionShape3D.new()
		shape.shape=hull
		shape.transform=xf
		parent.add_child(shape)

func _surface(label:String,mesh:Mesh,mat:Material,solid:bool)->void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = mat
	add_child(node)
	if solid:
		node.create_trimesh_collision()
		node.get_child(0).add_to_group("nav_source")
		if label=="Terrain": node.get_child(0).collision_layer |= GROUND

static func _trunk(trunks:StaticBody3D,pos:Vector3,size:float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = clampf(size*0.020,0.075,0.53)
	shape.height = 4
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = pos+Vector3.UP*1.7
	trunks.add_child(col)

func _understory(groups:Dictionary,trunks:StaticBody3D) -> void:
	# Anchor cover on the imported vertices. UV holds the trail and river masks.
	var arrays := TERRAIN.surface_get_arrays(0)
	var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var masks:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var plants := {"shrub":[],"nettle":[],"weed":[]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	for i in points.size():
		var p := Habitats.widen(points[i])
		p.y-=Habitats.bed(p)*.68
		if masks[i].x>0.12 or masks[i].y>0.24 or Sites.cleared(p+ORIGIN): continue
		var jungle := thicket(p)
		var dense := 1.0-smoothstep(14,43,Vector2(p.x-3,p.z+2).length())
		var dry := Vector2(p.x-67,p.z+62).length()
		var spin := Basis(Vector3.UP,rng.randf()*TAU)
		if dry<34 and rng.randf()<0.007:
			groups.dead.append(Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(1,2)),p))
			continue
		if absf(p.z+32)<3 and p.x>15: continue
		if rng.randf()<dense*0.024:
			var height := rng.randf_range(10,19)
			_trunk(trunks,p,height)
			groups.fir.append(Transform3D(spin.scaled(Vector3.ONE*height),p-Vector3.UP*0.1))
		if rng.randf()<jungle*0.34+dense*0.08:
			if jungle>.32:
				var species := "ElephantEar" if rng.randf()<.24 else "TropicFern01"
				groups[species].append(Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(.65,1.2)),p))
			else:
				groups.fern.append(Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(3,6)),p))
		if rng.randf()<jungle*0.12+dense*0.025:
			var k:String = ["shrub","nettle","weed"][rng.randi_range(0,2)]
			var size:Vector2 = Plants.PLANTS[k].scale
			plants[k].append(Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(size.x,size.y)*(1.0+jungle*0.45)),p))
	# Cleared afterwards, so the random plants everywhere else stay where they were tested.
	for kinds in [groups,plants]:
		for k in kinds: kinds[k]=kinds[k].filter(func(t): return not WestValley.on_lane(t.origin+ORIGIN))
	for k in plants:
		for part in Plants._meshes(Plants.PLANTS[k].path):
			var xs := []
			for t:Transform3D in plants[k]: xs.append(t*part.xf)
			EnvPolyhaven.cells(self,part.mesh,xs,"Brush"+k,0,14,8)

# The eastern burn scar is hazardous. The western shop-to-pass route stays clear.
static func fallout(at:Vector3) -> float:
	if not on_heights(at): return 0.
	var p:=at-MAP_OFFSET
	var radius:=Vector2((p.x-348.)*.95,(p.z-158.)*.77).length()
	return 1.-smoothstep(8.,36.,radius)
