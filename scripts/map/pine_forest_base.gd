class_name PineForestBase
extends Node3D

const ORIGIN := Vector3(-245,0,-52.5)
const GROUND := 1 << 26
const Plants := preload("res://scripts/menu/menu_shrubs.gd")

static func contains(p:Vector3) -> bool:
	return absf(p.x-ORIGIN.x)<97 and absf(p.z-ORIGIN.z)<97

static func thicket(p: Vector3) -> float:
	return smoothstep(12,74,-p.z)*smoothstep(-14,40,-p.x)

static func area_name(at:Vector3) -> String:
	var p := at-ORIGIN
	if p.x < -38 and p.z < -59 and p.y < -5: return "Swamp fringe"
	if thicket(p)>0.35: return "Overgrown banks"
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
	_surface("Terrain",TERRAIN,soil,true)
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/map/pine_river.gdshader")
	_surface("River",load(DIR+"river_water.obj"),water,false)
	for id in ["01","02","03","01_001"]:
		var stone := StandardMaterial3D.new()
		stone.albedo_texture = load(DIR+"montaigle_ruins_"+id.left(2)+"_diff.jpg")
		stone.cull_mode = BaseMaterial3D.CULL_DISABLED
		_surface("Ruins"+id,load(DIR+"montaigle_ruins_"+id+".obj"),stone,true)
	var groups := {"broadleaf":[]}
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
		if absf(pos.z+32)<2.7 and pos.x>16 and pos.x<41: continue
		var dry := Vector2(pos.x-67,pos.z+62).length()
		if dry<35 and key!="rock":
			if key!="dead" or dry<9: continue
		if key in ["pine","fir"]:
			if size>4:
				_trunk(trunks,pos,size)
			pos.y -= 0.08
			if thicket(pos)>0.35 and size>4 and fposmod(float(row[5]),1.0)<0.42:
				key = "broadleaf"
		groups[key].append(Transform3D(Basis(Vector3.UP,float(row[5])).scaled(Vector3.ONE*size),pos))
	_understory(groups,trunks)
	var canopy := EnvPBR.tree("island_02","island")
	if canopy:
		var leaves:Array = groups.broadleaf
		for i in leaves.size():
			leaves[i].basis = leaves[i].basis.scaled(Vector3.ONE/canopy.get_aabb().size.y)
		EnvPolyhaven.cells(self,canopy,leaves,"WetCanopy",0,54,12)
	else:
		groups.fir.append_array(groups.broadleaf)
	for key in MODELS:
		var tree: bool = key in ["pine","fir"]
		for lod in ([0,1,2] if tree else [1]):
			var mesh := EnvPolyhaven.mesh(MODELS[key],lod)
			var xforms: Array = groups[key].duplicate()
			if tree:
				for i in xforms.size():
					xforms[i].basis = xforms[i].basis.scaled(Vector3.ONE/mesh.get_aabb().size.y)
			EnvPolyhaven.cells(self,mesh,xforms,"PH_"+key+str(lod),[0,18,40][lod] if tree else 0,[18,40,110][lod] if tree else 33,14,tree and lod==0)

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

func _trunk(trunks:StaticBody3D,pos:Vector3,size:float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = clampf(size*0.014,0.12,0.38)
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
		var p := points[i]
		if masks[i].x>0.12 or masks[i].y>0.24: continue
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
			groups.fern.append(Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(3,6)),p))
		if rng.randf()<jungle*0.12+dense*0.025:
			var k:String = ["shrub","nettle","weed"][rng.randi_range(0,2)]
			var size:Vector2 = Plants.PLANTS[k].scale
			plants[k].append(Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(size.x,size.y)*(1.0+jungle*0.45)),p))
	for k in plants:
		for part in Plants._meshes(Plants.PLANTS[k].path):
			var xs := []
			for t:Transform3D in plants[k]: xs.append(t*part.xf)
			EnvPolyhaven.cells(self,part.mesh,xs,"Brush"+k,0,26,10)
