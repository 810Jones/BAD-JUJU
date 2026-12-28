extends RefCounted

# Reuse the steep western reach of the imported Pine Forest river.
# Downstream in the source is -X, here it is south along Harim.
const SOURCE=preload("res://assets/env/pine_forest/river_water.obj")
static func level(z:float)->float:
	return 34.2+maxf(0.,126.-z)*.78

static func channel(p:Vector2)->float:
	var pool:=((p-Vector2(211,128))*Vector2(.78,1.)).length()
	var reach:=absf(p.x-212.)+maxf(0.,p.y-125.)
	return maxf(1.-smoothstep(3.7,8.4,pool), (1.-smoothstep(1.8,6.8,reach))*smoothstep(96.,103.,p.y))

static func fit(mountain:MeshInstance3D,source:Array,points:PackedVector3Array)->void:
	var vertices:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var inv:=mountain.transform.affine_inverse()
	for i in points.size():
		var p:=points[i]
		if p.x<193 or p.x>229 or p.z<90 or p.z>144:continue
		var weight:=channel(Vector2(p.x,p.z))
		var bed:=level(p.z)+1.65-2.55*weight
		var edge:=smoothstep(90.,101.,p.z)*(1.-smoothstep(136.,144.,p.z))*(1.-smoothstep(10.,17.,absf(p.x-211.)))
		p.y=lerpf(p.y,bed,edge)
		points[i]=p
		vertices[i]=inv*p
	source[Mesh.ARRAY_VERTEX]=vertices
	var original:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
	var updated:=normals(vertices,source[Mesh.ARRAY_INDEX])
	for i in points.size():
		if absf(points[i].x-211.)<23. and absf(points[i].z-117.)<32.:original[i]=updated[i]
	source[Mesh.ARRAY_NORMAL]=original

static func normals(v:PackedVector3Array,index:PackedInt32Array)->PackedVector3Array:
	var n:=PackedVector3Array()
	n.resize(v.size())
	if index.is_empty():index=PackedInt32Array(range(v.size()))
	for i in range(0,index.size(),3):
		var a:=index[i]
		var b:=index[i+1]
		var c:=index[i+2]
		var face:=(v[c]-v[a]).cross(v[b]-v[a])
		n[a]+=face
		n[b]+=face
		n[c]+=face
	for i in n.size():n[i]=n[i].normalized()
	return n

static func install(parent:Node3D)->void:
	var data:=SOURCE.surface_get_arrays(0)
	var original:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	if faces.is_empty():faces=PackedInt32Array(range(original.size()))
	var remap:={}
	var v:=PackedVector3Array()
	var idx:=PackedInt32Array()
	for i in range(0,faces.size(),3):
		var mid:=(original[faces[i]]+original[faces[i+1]]+original[faces[i+2]])/3.
		if mid.x< -54 or mid.x> -8 or mid.z< -62 or mid.z> -40:continue
		for j in range(i,i+3):
			var key:int=faces[j]
			if not remap.has(key):
				var p:=original[key]
				var z:=84.-p.x
				z+=maxf(0.,z-123.)*1.55
				var x:=212.+(p.z+52.)*1.85
				var y:=level(z)+.13*(p.y+8.-maxf(0.,126.-z)*.22)
				y-=maxf(0.,100.-z)*1.4+maxf(0.,z-133.)*1.6
				y-=maxf(0.,absf(x-211.)-8.)*1.3
				remap[key]=v.size()
				v.append(Vector3(x,y,z))
			idx.append(remap[key])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_INDEX]=idx
	arrays[Mesh.ARRAY_NORMAL]=normals(v,idx)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var water:=MeshInstance3D.new()
	water.name="Mapal"
	water.mesh=mesh
	var mat:ShaderMaterial=parent.get_node("Yaar/River").material_override.duplicate()
	mat.set_shader_parameter("cascade",true)
	mat.set_shader_parameter("spray",preload("res://way/particles/smoke_04.png"))
	water.material_override=mat
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(water)
	water.create_trimesh_collision()
	water.get_child(0).collision_layer=PineForestBase.RIVER
	water.get_child(0).collision_mask=0

static func banks(parent:Node3D)->void:
	var state:=parent.get_world_3d().direct_space_state
	var rng:=RandomNumberGenerator.new()
	rng.seed=7319
	var groups:={"rock_a":[],"rock_b":[],"fern":[],"roots":[]}
	var blocks:=StaticBody3D.new()
	blocks.name="MapalBanks"
	blocks.add_to_group(World.NAV_GROUP)
	parent.add_child(blocks)
	for i in 420:
		var x:=rng.randf_range(197.,227.)
		var z:=rng.randf_range(93.,141.)
		var p:=Vector2(x,z)
		var w:=channel(p)
		if z>123 and absf(x-211.)<2.8:continue
		var at:=parent.position+Vector3(x,0,z)
		var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*90.,at,PineForestBase.GROUND))
		if hit.is_empty():continue
		var pos:Vector3=hit.position-parent.position
		var up:Vector3=hit.normal
		var tilt:=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,rng.randf()*TAU)
		if i<113 or (w>.45 and z<124 and i<199):
			if p.distance_to(Vector2(220,125))<3. or p.distance_to(Vector2(211,137))<3.:continue
			if z>126 and w>.55:continue
			var id:="rock_a" if rng.randf()<.55 else "rock_b"
			var h:=rng.randf_range(.75,3.6) if w>.25 else rng.randf_range(.35,1.85)
			if z<103. or (z<124 and w<.5 and rng.randf()<.28):h*=1.42
			var mesh:=EnvPolyhaven.mesh(id,1)
			var box:=mesh.get_aabb()
			var basis:=tilt.scaled(Vector3.ONE*h/box.size.y)
			groups[id].append(Transform3D(basis,pos-basis*box.get_center()-up*h*.035))
		elif w<.45 and up.y>.6:
			var id:="fern" if rng.randf()<.84 else "roots"
			var h:=rng.randf_range(2.,5.) if id=="fern" else rng.randf_range(.7,1.6)
			groups[id].append(Transform3D(tilt.scaled(Vector3.ONE*h),pos-up*.08))
	for id in groups:
		var mesh:=EnvPolyhaven.mesh(id,1)
		var solid:bool=id.begins_with("rock")
		if solid:PineForestBase._solid_props(blocks,mesh,groups[id],"rock")
		EnvPolyhaven.cells(parent,mesh,groups[id],"Mapal_"+id,0,95 if solid else 35,18,solid)
