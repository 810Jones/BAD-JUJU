class_name PineForestBase
extends Node3D

const DIR := "res://assets/env/pine_forest/"
const TERRAIN = preload("res://assets/env/pine_forest/terrain.obj")
const MODELS := {"pine":"pine_a","fir":"fir_a","rock":"rock_a","dead":"dead_tree","fern":"fern","grass":"grass","roots":"roots"}

func _ready() -> void:
	var soil := ShaderMaterial.new()
	soil.shader = preload("res://scripts/map/pine_ground.gdshader")
	for key in ["forest_ground_04","rocky_trail","mossy_rock","forest_leaves_04"]:
		soil.set_shader_parameter(key,load(EnvPolyhaven.TEX+"terrain_"+key+"_diff.jpg"))
	_surface("Terrain",TERRAIN,soil,true)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.13,0.32,0.33,0.69)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.17
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface("River",load(DIR+"river_water.obj"),water,false)
	for id in ["01","02","03","01_001"]:
		var stone := StandardMaterial3D.new()
		stone.albedo_texture = load(DIR+"montaigle_ruins_"+id.left(2)+"_diff.jpg")
		stone.cull_mode = BaseMaterial3D.CULL_DISABLED
		_surface("Ruins"+id,load(DIR+"montaigle_ruins_"+id+".obj"),stone,true)
	var groups := {}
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
		if key in ["pine","fir"]:
			if size>4:
				var shape := CylinderShape3D.new()
				shape.radius = clampf(size*0.014,0.12,0.38)
				shape.height = 4
				var col := CollisionShape3D.new()
				col.shape = shape
				col.position = pos+Vector3.UP*1.7
				trunks.add_child(col)
			pos.y -= 0.08
		groups[key].append(Transform3D(Basis(Vector3.UP,float(row[5])).scaled(Vector3.ONE*size),pos))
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
