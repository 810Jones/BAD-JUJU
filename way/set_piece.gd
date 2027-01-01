class_name SetPiece
extends Node3D
# Sets finished models down on the map: whole, cut to length, or scattered. Everything is
# in map coordinates, and whatever blocks the player also blocks the infected.

const JETTY = preload("res://way/Tropical_Jetty01.glb")
const Plants := preload("res://scripts/menu/menu_shrubs.gd")

func _block(low:Vector3, high:Vector3) -> void:
	var box := BoxShape3D.new()
	box.size=high-low
	_shape(box,Transform3D(Basis.IDENTITY,(low+high)*.5))

func _lamp(at:Vector3, reach:float, energy:float, tint:=Color("ffb45e")) -> void:
	var lamp := OmniLight3D.new()
	lamp.position=at
	lamp.light_color=tint
	lamp.omni_range=reach
	lamp.light_energy=energy
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=60
	lamp.distance_fade_length=15
	add_child(lamp)

func _at(p:Vector2, y:float) -> Vector3:
	return Vector3(p.x,y,p.y)

func _surface(label:String,mesh:Mesh,mat:Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=mat
	add_child(node)
	return node

func _body(faces:PackedVector3Array,ground:=false) -> StaticBody3D:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	return _shape(shape,Transform3D.IDENTITY,ground)

func _shape(shape:Shape3D,at:Transform3D,ground:=false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer=1|(PineForestBase.GROUND if ground else 0)
	body.collision_mask=0
	body.add_to_group(World.NAV_GROUP)
	var col := CollisionShape3D.new()
	col.shape=shape
	col.transform=at
	body.add_child(col)
	add_child(body)
	return body

# Place part of a finished model: keep triangles east of from_x, use a level box for
# the floor so planks do not catch the player, and keep posts, rails and walls solid.
func _timber(scene:PackedScene,at:Transform3D,from_x:float,floor_box:AABB) -> void:
	for part in Plants._meshes(scene.resource_path):
		var mesh:Mesh = part.mesh
		var cut := ArrayMesh.new()
		var solid := PackedVector3Array()
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0,index.size(),3):
				var a:Vector3 = part.xf*points[index[i]]
				var b:Vector3 = part.xf*points[index[i+1]]
				var c:Vector3 = part.xf*points[index[i+2]]
				if minf(a.x,minf(b.x,c.x))<from_x: continue
				keep.append_array(index.slice(i,i+3))
				var high := maxf(a.y,maxf(b.y,c.y))
				if high>floor_box.end.y+.12: solid.append_array(PackedVector3Array([at*a,at*b,at*c]))
			if keep.is_empty(): continue
			arrays[Mesh.ARRAY_INDEX]=keep
			cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var surface:=mesh.surface_get_material(s) as BaseMaterial3D
			if surface:
				surface=surface.duplicate()
				surface.albedo_color*=Color(.56,.52,.47)
				surface.metallic=0.
				surface.metallic_specular=.16
				surface.roughness=.89
			cut.surface_set_material(cut.get_surface_count()-1,surface)
		var node := MeshInstance3D.new()
		node.mesh=cut
		node.transform=at*part.xf
		node.visibility_range_end=120
		add_child(node)
		if not solid.is_empty(): _body(solid)
	var box := BoxShape3D.new()
	box.size=floor_box.size
	_shape(box,at*Transform3D(Basis.IDENTITY,floor_box.get_center()),true)

# A deck running from one point to another. The model's planks run along +x.
func _deck(from:Vector3,to:Vector3,shed:=false) -> void:
	var along := (to-from).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var basis := Basis(along,side.cross(along),side)
	var start := -8.1 if shed else -3.1
	var at := Transform3D(basis,from-along*start+Vector3.UP*.05)
	_timber(JETTY,at,-99.0 if shed else -3.2,AABB(Vector3(-3.1,-.25,-1.6),Vector3(10.75,.2,2.9)))
	if shed:
		var pad := BoxShape3D.new()
		pad.size=Vector3(5.1,.2,5.6)
		_shape(pad,at*Transform3D(Basis.IDENTITY,Vector3(-5.6,-.15,.1)),true)

# Retain the interactive doors, roof cutaways and cabin interiors. Restrict
# tinting to the exterior materials, including the merged surfaces.
static func age_cabin(house:Building)->void:
	var finishes:={}
	for key in ["floor_concrete","block","trim",house.plan.siding]:
		var src:=BuildingMaterials.get_mat(key)
		var mat:=src.duplicate() as StandardMaterial3D
		mat.albedo_color*=Color(.48,.47,.44) if key in ["block","floor_concrete"] else Color(.68,.65,.59)
		mat.roughness=.93
		mat.metallic_specular=.15
		finishes[src]=mat
	for part:MeshInstance3D in house.find_children("*","MeshInstance3D",true,false):
		if finishes.has(part.material_override):
			part.material_override=finishes[part.material_override]
		elif part.mesh and not part.material_override:
			for i in part.mesh.get_surface_count():
				var src:=part.get_active_material(i)
				if finishes.has(src):part.set_surface_override_material(i,finishes[src])

# Tone a bright model down to match the scanned ones around it.
static func weather(node:Node3D, tint:Color) -> void:
	for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as BaseMaterial3D
			if not mat: continue
			mat=mat.duplicate()
			mat.albedo_color*=tint
			mat.roughness=.95
			mat.metallic=0
			mesh.set_surface_override_material(i,mat)

# A finished model set down whole, solid as it looks.
func _solid_model(path:String, at:Vector2, y:float, yaw:float, size:float, solid:=true) -> Node3D:
	return _prop(load(path),at,y,Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),solid)

func _prop(scene:PackedScene,at:Vector2,y:float,basis:Basis,solid:=true) -> Node3D:
	var node:Node3D = scene.instantiate()
	add_child(node)
	node.transform=Transform3D(basis,_at(at,y))
	for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=110
		if not solid or not mesh.mesh: continue
		_body(_local(mesh)*mesh.mesh.get_faces())
	return node

func _local(node:Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n:Node = node
	while n!=self:
		if n is Node3D: xf=n.transform*xf
		n=n.get_parent()
	return xf

func _stand(at:Vector2,y:float,yaw:float,size:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),_at(at,y))
