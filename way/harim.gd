extends RefCounted

# Positions along the player-tested descent in way/layout.json coordinates.
const RIDGE := [Vector2(284,40),Vector2(274,60),Vector2(261,74),Vector2(250,91),Vector2(246,109),Vector2(250,145),Vector2(262,181),Vector2(271,216)]
const ASCENT := [Vector2(284,40),Vector2(278,58),Vector2(277,72),Vector2(280,91)]

static func offset(p:Vector2, line:Array) -> float:
	for i in range(1,line.size()):
		var a:Vector2=line[i-1]
		var b:Vector2=line[i]
		if p.y<=b.y:
			return p.x-lerpf(a.x,b.x,inverse_lerp(a.y,b.y,p.y))
	return p.x-line.back().x

static func paint(mountain:MeshInstance3D, arrays:Array, points:PackedVector3Array) -> void:
	var mask:=PackedVector2Array()
	mask.resize(points.size())
	for i in points.size():
		var p:=Vector2(points[i].x,points[i].z)
		mask[i]=Vector2(offset(p,RIDGE),offset(p,ASCENT))
	arrays[Mesh.ARRAY_TEX_UV2]=mask
	var material:=ShaderMaterial.new()
	material.shader=preload("res://way/harim.gdshader")
	material.set_shader_parameter("origin",PineForestBase.MAP_OFFSET)
	var names:={"trail":"rocky_trail_diff","needles":"forest_ground_04_diff","lichen":"mossy_rock_diff","detail":"rocky_trail_nor_gl"}
	for key in names:
		material.set_shader_parameter(key,load(EnvPolyhaven.TEX+"terrain_"+names[key]+".jpg"))
	mountain.material_override=material

static func plant(terrain:Node3D) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=43219
	var state:=terrain.get_world_3d().direct_space_state
	var trees:={"pine_a":[],"fir_a":[]}
	var low:={"fern":[],"grass":[],"rock_a":[]}
	var trunks:=StaticBody3D.new()
	trunks.name="HarimPines"
	trunks.add_to_group(World.NAV_GROUP)
	terrain.add_child(trunks)
	for i in 4800:
		var tall:=i<1150
		var p:=Vector2(rng.randf_range(145,289),rng.randf_range(24,217))
		if p.x>266 and p.y<175 or (p.x<166 and p.y>60):continue
		var distance:=absf(offset(p,RIDGE))
		if distance<(5.2 if tall else 2.2) or (not tall and distance>35):continue
		var at:=terrain.position+Vector3(p.x,0,p.y)
		var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*108,at-Vector3.UP*27,PineForestBase.GROUND))
		if not hit or not hit.collider.has_meta("harim") or hit.normal.y<.72:continue
		var pos:Vector3=hit.position-terrain.position
		if preload("res://way/mapal.gd").channel(p)>.18:continue
		if pos.y>78 or (pos.y>50 and rng.randf()<smoothstep(50,80,pos.y)):continue
		var rot:=Basis(Vector3.UP,rng.randf()*TAU)
		if tall:
			var h:=rng.randf_range(8,18)*(1.-.45*smoothstep(38,75,pos.y))
			var species:="fir_a" if pos.y>43 or rng.randf()<.4 else "pine_a"
			trees[species].append(Transform3D(rot.scaled(Vector3.ONE*h),pos-Vector3.UP*.32))
			if PineForestBase.contains(hit.position):PineForestBase._trunk(trunks,pos,h)
		else:
			var species:="rock_a" if pos.y>52 or hit.normal.y<.8 else ("fern" if rng.randf()<.46 else "grass")
			var size:=rng.randf_range(.14,.46) if species=="rock_a" else rng.randf_range(1.8,3.8) if species=="fern" else rng.randf_range(.7,1.4)
			low[species].append(Transform3D(rot.scaled(Vector3.ONE*size),pos-Vector3.UP*(.1 if species=="rock_a" else .025)))
	for key in trees:
		for lod in 4:
			var mesh:=EnvPBR.impostor("fir_a" if key=="fir_a" else "fir_b",.47,1.) if lod==3 else EnvPolyhaven.mesh(key,lod)
			var placements:=[]
			for t:Transform3D in trees[key]:placements.append(t.scaled_local(Vector3.ONE/mesh.get_aabb().size.y))
			EnvPolyhaven.cells(terrain,mesh,placements,"Harim_"+key+str(lod),[0,6,15,34][lod],[6,15,34,160][lod],14,lod==0)
	for key in low:
		EnvPolyhaven.cells(terrain,EnvPolyhaven.mesh(key,1),low[key],"PH_"+key+"_Harim",0,20,12)

# The source rock is a freestanding platform with a rounded underside.
# Fit only the underside to the mountain. Preserve both the original rim
# and walkable cap. Pull the southern overhang back from the park trail.
static func seat_cliff(land:MeshInstance3D) -> void:
	var fitted:=ArrayMesh.new()
	var inv:=land.transform.affine_inverse()
	for i in land.mesh.get_surface_count():
		var arrays:=land.mesh.surface_get_arrays(i)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for j in vertices.size():
			var p:=land.transform*vertices[j]
			if p.y>62:continue
			p.z=minf(p.z,204.+(p.z-204.)*.10)
			p.x=maxf(p.x,277.+(p.x-277.)*.28)
			p.y=lerpf(1.,p.y,smoothstep(38.,62.,p.y))
			vertices[j]=inv*p
		arrays[Mesh.ARRAY_VERTEX]=vertices
		fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		fitted.surface_set_material(i,land.mesh.surface_get_material(i))
	land.mesh=fitted
