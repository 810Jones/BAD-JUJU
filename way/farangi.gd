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

const CAVE=preload("res://way/frontier/cave-entrance.glb")
# Fit the existing canyon vertices beneath the assets before either
# physics or navigation reads them. The player route stays at floor level.
const PADS:=[Vector4(357.9,120.5,4.3,30.02),Vector4(357,163,7.6,31.08),Vector4(334.7,187,4.2,31.15),Vector4(319.4,202.7,4.3,31.22)]

func _ground_assets(ground:MeshInstance3D) -> void:
	var arrays:=ground.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var p:=vertices[i]+ground.position
		for pad:Vector4 in PADS:
			var d:=Vector2(p.x-pad.x,p.z-pad.y).length()
			if d>pad.z+5:continue
			p.y=lerpf(pad.w,p.y,smoothstep(pad.z,pad.z+5,d))
		vertices[i]=p-ground.position
	arrays[Mesh.ARRAY_VERTEX]=vertices
	var normals:=PackedVector3Array()
	normals.resize(vertices.size())
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():indices=PackedInt32Array(range(vertices.size()))
	for i in range(0,indices.size(),3):
		var a:=indices[i]
		var b:=indices[i+1]
		var c:=indices[i+2]
		var n:=(vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	for i in normals.size():normals[i]=normals[i].normalized()
	arrays[Mesh.ARRAY_NORMAL]=normals
	var fitted:=ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	ground.mesh=fitted
	var rock:=ShaderMaterial.new()
	rock.shader=preload("res://way/farangi/rock_cut.gdshader")
	rock.set_shader_parameter("cliff",preload("res://assets/cc0/materials/rock_wall/diff.jpg"))
	rock.set_shader_parameter("path",preload("res://assets/env/polyhaven/textures/terrain_rocky_trail_diff.jpg"))
	rock.set_shader_parameter("moss",preload("res://assets/env/polyhaven/textures/terrain_mossy_rock_diff.jpg"))
	rock.set_shader_parameter("detail",preload("res://assets/env/polyhaven/textures/terrain_rocky_trail_nor_gl.jpg"))
	ground.material_override=rock

func _ready() -> void:
	var ground:MeshInstance3D = $CanyonFloor
	_ground_assets(ground)
	ground.create_trimesh_collision()
	var body:StaticBody3D = ground.get_child(0)
	body.collision_layer |= PineForestBase.GROUND
	body.add_to_group("ravine_ground")
	var region := NavigationRegion3D.new()
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = "ravine_ground"
	nav.cell_size = .75
	nav.cell_height = .25
	nav.agent_max_climb = .5
	nav.agent_radius = .75
	nav.agent_height = 2.0
	nav.filter_baking_aabb = AABB(Vector3(303,24,98),Vector3(81,24,119))
	region.navigation_mesh = nav
	add_child(region)
	region.name = "RavineNav"

const TOP := PineForestBase.MAP_OFFSET + Vector3(296,70,196)

static func active(run:Dictionary) -> bool:
	return run.get("farangi",false) and (not run.get("lift_open",false) or run.get("below",true))

const CAB = preload("res://way/frontier/burnt-truck-cab.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const CAMP = preload("res://way/frontier/radio-mast-camp.glb")
const DOOR = preload("res://way/frontier/cold-war-bunker-blast-door.glb")
const EMBERS = preload("res://way/frontier/campfire-ring.glb")

func stock(world:Node3D) -> void:
	_place(world,CAB,"Wreck",WRECK+Vector3(-6.1,0,4.5),1.94).position.y-=.25
	_place(world,PICKUP,"Supply",SUPPLY+Vector3(2.8,0,0),-.32)
	_place(world,CAB,"Medical",MEDICAL+Vector3(3.7,0,1),-.76).position.y-=.25
	_place(world,CAMP,"Evac",EVAC+Vector3(6,0,2),-1.1)
	var entry:=_place(world,DOOR,"LairEntry",LAIR+Vector3(-2.6,0,3.7),2.55)
	var cliff:=_place(world,CAVE,"Limestone",LAIR+Vector3(-6.2,0,9.1),2.55)
	cliff.global_position=entry.global_position+entry.basis*Vector3(0,-1.56,-4.2)
	cliff.scale=Vector3(1.45,1.4,1.)
	var fire := _place(world,EMBERS,"Embers",WRECK+Vector3(-4.6,0,-1.6),.2)
	_light_ring(fire)
	var glow := OmniLight3D.new()
	glow.position.y=.44
	glow.light_color=Color("ff7d32")
	glow.omni_range=4.7
	glow.light_energy=3.4
	fire.add_child(glow)
	var sound := AudioStreamPlayer3D.new()
	sound.stream=preload("res://assets/audio/fire_loop.ogg")
	sound.max_distance=15
	sound.unit_size=3
	sound.volume_db=-9
	fire.add_child(sound)
	visibility_changed.connect(func():
		if is_visible_in_tree(): sound.play()
		else: sound.stop())
	landing(world,world.get_node("WayThrough"),TOP+Vector3(0,0,-2.5),0)
	_banks()
	$RavineNav.bake_navigation_mesh(true)

func _place(world:Node3D,scene:PackedScene,label:String,point:Vector3,yaw:float) -> Node3D:
	var prop:Node3D=scene.instantiate()
	prop.name=label
	add_child(prop)
	prop.global_position=world.on_terrain(point,0)
	prop.rotation.y=yaw
	for mesh:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=100
		if scene==EMBERS or not mesh.mesh: continue
		mesh.create_trimesh_collision()
		for body in mesh.get_children():
			if body is StaticBody3D: body.add_to_group("ravine_ground")
	return prop

const LIFT = preload("res://way/frontier/mine-elevator-cage.glb")

static func landing(world:Node3D, parent:Node3D, site:Vector3, yaw:float) -> Node3D:
	var frame:Node3D = LIFT.instantiate()
	frame.name="MineLift"
	parent.add_child(frame)
	var base:Vector3 = world.on_terrain(site,0)
	for dx in [-.92,.92]:
		for dz in [-.92,.92]:
			base.y=minf(base.y,world.on_terrain(site+Vector3(dx,0,dz),0).y)
	frame.global_position=base
	frame.rotation.y=yaw
	finish_cage(frame)
	return frame

static func finish_cage(frame:Node3D) -> void:
	for part:MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat:=part.get_active_material(i) as StandardMaterial3D
			if mat:
				var finish:StandardMaterial3D=mat.duplicate()
				finish.albedo_color *= Color(.33,.29,.25)
				part.set_surface_override_material(i,finish)

static func move_cage(frame:Node3D, progress:float) -> void:
	var car:Node3D = frame.find_child("*lift_car",true,false)
	var rope:Node3D = frame.find_child("*hoist_rope",true,false)
	car.position.y=progress
	rope.scale.y=1.0-progress/1.7

const FLAMES := [preload("res://way/particles/flame_01.png"),preload("res://way/particles/flame_02.png"),preload("res://way/particles/flame_03.png"),preload("res://way/particles/fire_01.png"),preload("res://way/particles/fire_02.png")]
var flames:Array[Sprite3D]=[]
var fire_time:=0.
func _light_ring(ring:Node3D) -> void:
	for i in 3:
		var flame:=Sprite3D.new()
		flame.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		flame.texture=FLAMES[i]
		flame.pixel_size=.00165
		flame.modulate=Color("ff8b28df") if i!=1 else Color("ffe5a1eb")
		flame.position=Vector3((i-1)*.11,.37,.06*i)
		particle_material(flame)
		ring.add_child(flame)
		flames.append(flame)
	var smoke:=Sprite3D.new()
	smoke.texture=preload("res://way/particles/smoke_04.png")
	smoke.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	smoke.modulate=Color("60595177")
	smoke.pixel_size=.0022
	smoke.position.y=1.23
	particle_material(smoke)
	ring.add_child(smoke)

func _process(delta:float) -> void:
	if not visible or flames.is_empty():return
	fire_time+=delta
	for i in flames.size():
		var phase:=fire_time*5.+float(i)*1.7
		var texture:Texture2D=FLAMES[(int(phase)+i)%FLAMES.size()]
		if texture!=flames[i].texture:
			flames[i].texture=texture
			flames[i].material_override.set_shader_parameter("sprite",texture)
		flames[i].scale.y=.95+.15*sin(phase*1.35)
		flames[i].position.x=(i-1)*.11+.04*sin(phase)

static func particle_material(sprite:Sprite3D) -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://way/particles/kenney.gdshader")
	mat.set_shader_parameter("sprite",sprite.texture)
	mat.set_shader_parameter("tint",sprite.modulate)
	sprite.material_override=mat

# Seat cover on the same imported canyon faces that the player walks on.
# Keep the floor, wreck, camp and truck searches free of solid obstacles.
func _banks() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=7393
	var groups:={"rock_a":[],"rock_b":[],"fir_a":[],"fern":[],"roots":[]}
	var solids:=StaticBody3D.new()
	solids.name="BankRocks"
	solids.add_to_group("ravine_ground")
	add_child(solids)
	var blocks:=[]
	for i in 2400:
		var point:=Vector3(rng.randf_range(298,389),30,rng.randf_range(91,218))
		var dist:=INF
		var site:=Vector2(point.x,point.z)
		for j in range(1,CORRIDOR.size()):
			var a:Vector3=CORRIDOR[j-1]-OFFSET
			var b:Vector3=CORRIDOR[j]-OFFSET
			dist=minf(dist,site.distance_to(Geometry2D.get_closest_point_to_segment(site,Vector2(a.x,a.z),Vector2(b.x,b.z))))
		if dist<4.7 or dist>32:continue
		var probe:=OFFSET+point
		var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(probe+Vector3.UP*60,probe-Vector3.UP*5,PineForestBase.GROUND))
		if hit.is_empty():continue
		var pos:Vector3=hit.position-OFFSET
		var normal:Vector3=hit.normal
		var rise:=pos.y-30.
		if rise<.1 or rise>42.:continue
		var clear:=true
		for pad:Vector4 in PADS:
			if site.distance_to(Vector2(pad.x,pad.y))<pad.z+.55:clear=false
		if not clear:continue
		var rot:=Basis(Vector3.UP,rng.randf()*TAU)
		if rise>9. and normal.y>.6 and rng.randf()<.46:
			var h:=rng.randf_range(7.,16.)
			groups.fir_a.append(Transform3D(rot.scaled(Vector3.ONE*h),pos-Vector3.UP*.8))
		elif rise>3. and dist>8. and rng.randf()<.34:
			var size:=rng.randf_range(1.4,4.5)
			var basis:=Basis(Quaternion(Vector3.UP,normal))*rot
			var pose:=Transform3D(basis.scaled(Vector3.ONE*size),pos-normal*.47*size)
			groups.rock_b.append(pose)
			if dist<18 and rise<12:blocks.append(pose)
		elif rise<7. and normal.y>.65:
			var size:=rng.randf_range(.15,.42)
			groups.rock_a.append(Transform3D(rot.scaled(Vector3.ONE*size),pos-Vector3.UP*.18*size))
			if rng.randf()<.65:
				groups.fern.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(2.,5.)),pos-Vector3.UP*.09))
			else:
				groups.roots.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(.7,1.7)),pos-Vector3.UP*.07))
	for id in ["rock_a","rock_b","fern","roots"]:
		var mesh:=EnvPolyhaven.mesh("rock_a" if id=="rock_b" else id,1)
		if id=="rock_b":PineForestBase._solid_props(solids,mesh,blocks,"rock")
		EnvPolyhaven.cells(self,mesh,groups[id],"Bank_"+id,0,80 if id=="rock_b" else 24,15,id=="rock_b")
	for lod in [1,2]:
		var mesh:=EnvPolyhaven.mesh("fir_a",lod)
		var trees:=[]
		for pose:Transform3D in groups.fir_a:trees.append(pose.scaled_local(Vector3.ONE/mesh.get_aabb().size.y))
		EnvPolyhaven.cells(self,mesh,trees,"GorgeFir"+str(lod),0 if lod==1 else 15,15 if lod==1 else 98,16,lod==1)
