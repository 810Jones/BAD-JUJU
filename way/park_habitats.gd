extends RefCounted

# Local coordinates in the imported Pine Forest. Livadi and Agam are the
# meadow and lake positions from way/layout.json minus the park offset.
const MEADOW := Vector2(-28,73)
const LAKE := Vector2(68,80)
const RIDGE := Vector2(67,-62)
const Pack := preload("res://scripts/env/td3_dressing.gd")

const CHANNEL := [Vector2(81,-87),Vector2(74,-77),Vector2(77,-68),Vector2(68,-60),Vector2(57,-56),Vector2(55,-48),Vector2(44,-43)]

static func bed(p:Vector3) -> float:
	if p.z< -94 or p.z> -37 or p.x<37 or p.x>88:return 0.
	var dist:=WestValley._along(CHANNEL,Vector2(p.x,p.z))
	return 1.-smoothstep(1.2,5.6,dist)

static func meadow_radius(p:Vector2) -> float:
	return ((p-MEADOW)*Vector2(.76,1.12)).length()

static func opens_glade(p:Vector3) -> bool:
	return meadow_radius(Vector2(p.x,p.z))<13.

static func _plant(rng:RandomNumberGenerator, point:Vector3, height:float, box:AABB) -> Transform3D:
	var basis:=Basis(Vector3.UP,TAU*rng.randf()).scaled(Vector3.ONE*(height/box.size.y))
	var base:=box.get_center()
	base.y=box.position.y
	return Transform3D(basis,point-basis*base-Vector3.UP*.03)

static func dress(park:Node3D, arrays:Array) -> void:
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var masks:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var rng:=RandomNumberGenerator.new()
	rng.seed=21457
	var groups:={"prairie_flower":[],"field_grass":[],"small_rock":[],"moss_rock":[]}
	var boxes:={}
	var meshes:={}
	for name in groups:
		var asset:=Pack._bake(name)
		boxes[name]=asset.aabb
		meshes[name]=asset.mesh
		var mat:=asset.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		mat.albedo_color=Color(.62,.69,.48) if name=="field_grass" else Color(.55,.58,.52) if name=="moss_rock" else Color(.84,.82,.71)
		mat.metallic_specular=.12
		asset.mesh.surface_set_material(0,mat)
	var stumps:=EnvPBR.model("tree_stump_01")
	var blades:=[]
	var cut:=[]
	var roots:=[]
	var ferns:=[]
	var blooms:=[]
	for i in 17:
		blooms.append(MEADOW+Vector2(rng.randf_range(-14,14),rng.randf_range(-9,9)))
	for i in points.size():
		var p:=points[i]
		var uv:=masks[i]
		if uv.x>.08 or uv.y>.85:continue
		var at:=Vector2(p.x,p.z)
		var meadow:=meadow_radius(at)
		var dry:=at.distance_to(RIDGE)
		var shore:=at.distance_to(LAKE)
		if meadow>19 and dry>31 and (uv.y<.04 or shore>31):continue
		if PineForestBase.Sites.cleared(p+PineForestBase.ORIGIN) or landing(p):continue
		if meadow<19 and uv.y<.08:
			var density:=1.-smoothstep(11.,19.,meadow)
			if rng.randf()<.86*density:
				groups.field_grass.append(_plant(rng,p,rng.randf_range(.56,1.0),boxes.field_grass))
			if rng.randf()<.42*density:
				blades.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.85,1.8)),p-Vector3.UP*.02))
			var near:=INF
			for center:Vector2 in blooms:near=minf(near,center.distance_squared_to(at))
			if rng.randf()<density*(.04+.54*(1.-smoothstep(1.,13.,near))):
				groups.prairie_flower.append(_plant(rng,p,rng.randf_range(.4,.85),boxes.prairie_flower))
		elif dry<31 and uv.y<.08 and absf(p.z+32)>3:
			var roll:=rng.randf()
			if roll<.0025 and dry>7 and bed(p)<.1:
				cut.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.56,.9)),p-Vector3.UP*.05))
			elif roll<.025:
				groups.small_rock.append(_plant(rng,p,rng.randf_range(.08,.29),boxes.small_rock))
			elif roll<.042:
				roots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.8,1.6)),p-Vector3.UP*.025))
		elif shore<31 and uv.y>.04:
			if rng.randf()<.16:
				groups.moss_rock.append(_plant(rng,p,rng.randf_range(.16,.45),boxes.moss_rock))
			elif uv.y<.39 and rng.randf()<.42:
				ferns.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(2.,4.)),p))
	for key in groups:
		EnvPolyhaven.cells(park,meshes[key],groups[key],"Park_"+key,0,33 if key=="prairie_flower" else 21,12)
	EnvPolyhaven.cells(park,stumps,cut,"RidgeStump",0,30,12,true)
	EnvPolyhaven.cells(park,EnvPolyhaven.mesh("grass",1),blades,"PH_grass_Meadow",0,10,6)
	EnvPolyhaven.cells(park,EnvPolyhaven.mesh("roots",1),roots,"ExposedRoots",0,13,12)
	EnvPolyhaven.cells(park,EnvPolyhaven.mesh("fern",1),ferns,"PH_fern_Shore",0,18,12)

# Use the strip of imported land between the walking boundary and mesh edge.
# Reuse the park's existing tree batches without adding unreachable colliders.
static func perimeter(groups_parent:Node3D, arrays:Array, groups:Dictionary) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=2722
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var masks:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var occupied:={}
	var thickets:=[]
	for i in points.size():
		var p:=points[i]
		if maxf(absf(p.x),p.z)<97.6 or p.z< -89 or masks[i].y>.55:continue
		if PineForestBase.contains(p+PineForestBase.ORIGIN):continue
		var cell:=Vector2i(floori(p.x/2.3),floori(p.z/2.3))
		if occupied.has(cell) or rng.randf()>.18:continue
		occupied[cell]=true
		var rot:=Basis(Vector3.UP,rng.randf()*TAU)
		var h:=rng.randf_range(6.,17.)
		var species:="fir" if rng.randf()<.66 else "pine"
		groups[species].append(Transform3D(rot.scaled(Vector3.ONE*h),p-Vector3.UP*.3))
		groups.fern.append(Transform3D(rot.scaled(Vector3.ONE*5.),p))
		if p.z>93 or p.x>93:
			thickets.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(6.,11.)),p-Vector3.UP*.15))
	for part in PineForestBase.Plants._meshes("res://way/shrub.glb"):
		var poses:=[]
		for t:Transform3D in thickets:poses.append(t*part.xf)
		EnvPolyhaven.cells(groups_parent,part.mesh,poses,"ParkHedge",0,55,18)

# Widen the supplied river bend. The two banks stay in the same order
# and the outside limits stay fixed. Apply to the water, ground and props.
static func widen(p:Vector3) -> Vector3:
	if p.z<=57 or p.z>=94 or p.x<=36 or p.x>=97:return p
	var center:=66.+.17*(p.z-68.)+.62*maxf(0,p.z-74.)
	var side:=p.x-center
	var distance:=absf(side)
	var room:=97.-center if side>0 else center-36.
	var breadth:=smoothstep(57.,74.,p.z)*(1.-smoothstep(80.,94.,p.z))
	var extra:=minf(room*.48,12.)*breadth
	var stretch:=distance/4. if distance<4. else (room-distance)/(room-4.)
	p.x+=signf(side)*stretch*extra
	return p

static func lake_surface(source:Mesh) -> Mesh:
	var arrays:=source.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():points[i]=widen(points[i])
	arrays[Mesh.ARRAY_VERTEX]=points
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return surface

const JETTY:=Vector3(56,.22,76)

static func landing(p:Vector3) -> bool:
	return p.x>43 and p.x<67 and absf(p.z-JETTY.z)<4.

static func dock(park:Node3D) -> void:
	var scene:=preload("res://way/Tropical_Jetty01.glb").instantiate() as Node3D
	scene.name="MirrorLakeJetty"
	scene.transform=Transform3D(Basis(Vector3.UP,PI),JETTY)
	park.add_child(scene)
	for node in scene.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var mat:=node.mesh.surface_get_material(i) as StandardMaterial3D
			if not mat:continue
			mat=mat.duplicate()
			mat.albedo_color=Color(.55,.6,.58) if i==0 else Color(.56,.49,.41)
			mat.metallic_specular=.18
			mat.roughness=.88
			node.set_surface_override_material(i,mat)
			if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold=.45
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		node.create_trimesh_collision()
		for child in node.get_children():
			if child is StaticBody3D:child.add_to_group(World.NAV_GROUP)
