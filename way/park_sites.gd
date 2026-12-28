extends Node3D
# The places chapters 3 to 10 send the player to, standing on the park terrain.

const Farangi = preload("res://way/farangi.gd")
const CAB = preload("res://way/frontier/burnt-truck-cab.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const FIRE = preload("res://way/frontier/campfire-ring.glb")
const BENCH = preload("res://way/frontier/salvage-workbench.glb")
const BUILDING = preload("res://assets/env/models/tevy/school.glb")
const HELICOPTER := "res://assets/props/models/helicopter.glb"

const SCHOOL := Vector3(-318.85,0,15.4)
const SCHOOL_SCALE := .55
# Trees, rocks and brush stay out of these circles: x, z, radius.
const CLEARED: Array[Vector3] = [Vector3(-318.85,15.4,15),Vector3(-329,-24,7),Vector3(-318,-16,6.5),Vector3(-299,-104,3.5),Vector3(-316,-40,3.5)]

# The paving sits at the park's zero height. The ground under and around the
# building is levelled just below it, then blends back over GROUND_BLEND metres.
const SCHOOL_GROUND := Rect2(-331.0,9.3,24.3,14.5)
const GROUND_BLEND := 3.0
const GROUND_LEVEL := -.08

static func levelled(at:Vector3) -> float:
	var out:=Vector2(maxf(SCHOOL_GROUND.position.x-at.x,at.x-SCHOOL_GROUND.end.x),maxf(SCHOOL_GROUND.position.y-at.z,at.z-SCHOOL_GROUND.end.y)).max(Vector2.ZERO)
	return lerpf(GROUND_LEVEL,at.y,smoothstep(0.0,GROUND_BLEND,out.length()))

var flames:Array[Sprite3D]=[]
var fire_time:=0.0

static func cleared(at:Vector3) -> bool:
	for site in CLEARED:
		if Vector2(at.x-site.x,at.z-site.y).length()<site.z: return true
	return false

func stock(world:Node3D) -> void:
	_prop(world,CAB,"SupplyTruck",ForestStory.TRUCK+Vector3(-1.6,0,-1.2),.4)
	_prop(world,PICKUP,"MedicalTruck",ForestStory.TRUCK2+Vector3(-1.6,0,-1.2),-.6)
	_light(_prop(world,FIRE,"CampFire",ForestStory.CAMP+Vector3(2.4,0,1.8),0))
	_prop(world,BENCH,"CampBench",ForestStory.CAMP+Vector3(4.2,0,3.6),-2.2)
	var school:=_prop(world,BUILDING,"AbandonedSchool",SCHOOL,0,SCHOOL_SCALE)
	school.position.y=0
	_tower(world)
	_helicopter(world)

func _prop(world:Node3D,scene:PackedScene,label:String,at:Vector3,yaw:float,size:=1.0) -> Node3D:
	var prop:Node3D=scene.instantiate()
	prop.name=label
	add_child(prop)
	prop.position=world.on_terrain(at,0)
	prop.rotation.y=yaw
	prop.scale=Vector3.ONE*size
	for mesh:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=160 if scene==BUILDING else 90
		if scene==FIRE or not mesh.mesh: continue
		mesh.create_trimesh_collision()
		for body in mesh.get_children():
			if body is StaticBody3D: body.add_to_group(World.NAV_GROUP)
	return prop

func _light(fire:Node3D) -> void:
	for i in 3:
		var flame:=Sprite3D.new()
		flame.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		flame.texture=Farangi.FLAMES[i]
		flame.pixel_size=.00165
		flame.modulate=Color("ff8b28df") if i!=1 else Color("ffe5a1eb")
		flame.position=Vector3((i-1)*.11,.37,.06*i)
		flame.visibility_range_end=60
		Farangi.particle_material(flame)
		fire.add_child(flame)
		flames.append(flame)
	var glow:=OmniLight3D.new()
	glow.position.y=.6
	glow.light_color=Color("ff7d32")
	glow.omni_range=7
	glow.light_energy=3
	fire.add_child(glow)

func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	fire_time+=delta
	for i in flames.size():
		var phase:=fire_time*5+i*1.7
		flames[i].scale.y=.95+.15*sin(phase*1.35)
		flames[i].position.x=(i-1)*.11+.04*sin(phase)

func _tower(world:Node3D) -> void:
	var tower:=MapTowerStation.new()
	tower.name="RadioTower"
	add_child(tower)
	tower.position=world.on_terrain(ForestStory.TOWER,0)
	# Turn the stairs away from the repair point.
	tower.rotation.y=PI
	# The first flight has collapsed. Enemies walk the terrain, so an open deck
	# would let the player sit out the last stand.
	var planks:=StandardMaterial3D.new()
	planks.albedo_color=Color("4a3b2a")
	planks.roughness=1
	var body:=StaticBody3D.new()
	body.add_to_group(World.NAV_GROUP)
	tower.add_child(body)
	for i in 5:
		var board:=MeshInstance3D.new()
		var shape:=BoxMesh.new()
		shape.size=Vector3(2.0,.16,.07)
		board.mesh=shape
		board.material_override=planks
		board.position=Vector3(3.4,.35+i*.42,-2.75)
		board.rotation.z=[.12,-.22,.3,-.1,.2][i]
		body.add_child(board)
	for block in [[Vector3(3.4,1.5,-2.75),Vector3(1.6,3,.2)],[Vector3(0,1,0),Vector3(4.2,2,4.2)],[Vector3(4.1,1.5,0),Vector3(2.8,3,7.4)]]:
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=block[1]
		shape.shape=box
		shape.position=block[0]
		body.add_child(shape)

func _helicopter(world:Node3D) -> void:
	var wreck:=Node3D.new()
	wreck.name="CrashedHelicopter"
	add_child(wreck)
	var hull:=Node3D.new()
	wreck.add_child(hull)
	var mesh:=LootPropKit.add_glb_model(hull,HELICOPTER,Color("3a3328"),10.0)
	hull.rotation=Vector3(.05,.25,.35)
	LootPropKit.sit_on_ground(hull)
	var body:=LootPropKit.add_model_body(hull,mesh,.55)
	if body: body.add_to_group(World.NAV_GROUP)
	wreck.position=world.on_terrain(ForestStory.HELI+Vector3(-4,0,0),-.25)
	var smoke:=OmniLight3D.new()
	smoke.light_color=Color("ff8a3c")
	smoke.light_energy=1.6
	smoke.omni_range=6
	smoke.position=Vector3(1.5,1,0)
	wreck.add_child(smoke)
