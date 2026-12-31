extends Node3D
# The places chapters 3 to 10 send the player to, standing on the park terrain.

const Farangi = preload("res://way/farangi.gd")
const CAB = preload("res://way/frontier/burnt-truck-cab.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const FIRE = preload("res://way/frontier/campfire-ring.glb")
const BENCH = preload("res://way/frontier/salvage-workbench.glb")
const BUILDING = preload("res://assets/env/models/tevy/school.glb")
const HELICOPTER = preload("res://way/frontier/utility-helicopter.glb")

const SCHOOL := ForestStory.MAP + Vector3(62,0,398)
const SCHOOL_SCALE := .55
var flames:Array[Sprite3D]=[]
var fire_time:=0.0

func stock(world:Node3D) -> void:
	_prop(world,CAB,"SupplyTruck",ForestStory.TRUCK+Vector3(-1.6,0,-1.2),.4)
	_prop(world,PICKUP,"MedicalTruck",ForestStory.TRUCK2+Vector3(-1.6,0,-1.2),-.6)
	_light(_prop(world,FIRE,"CampFire",ForestStory.CAMP+Vector3(2.4,0,1.8),0))
	_prop(world,BENCH,"CampBench",ForestStory.CAMP+Vector3(4.2,0,3.6),-2.2)
	var school:=_prop(world,BUILDING,"AbandonedSchool",SCHOOL,0,SCHOOL_SCALE)
	school.position.y+=.08
	SetPiece.weather(school,Color(.49,.53,.49))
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
	# The radio table faces the south-west repair approach.
	var tower:=_prop(world,Farangi.CAMP,"RadioTower",ForestStory.TOWER,-.6)
	SetPiece.weather(tower,Color(.76,.74,.69))
	for mesh:MeshInstance3D in tower.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=180

func _helicopter(world:Node3D) -> void:
	# Bank the complete rescue aircraft into the slope, leaving the east
	# cabin above the trail. The imported collision follows the same roll.
	var wreck:=_prop(world,HELICOPTER,"CrashedHelicopter",ForestStory.HELI+Vector3(-5.7,0,0),.24)
	wreck.rotation=Vector3(.13,.24,.46)
	wreck.position.y-=.74
	SetPiece.weather(wreck,Color(.52,.48,.43))
	# Slide the source door back on its rail, including its collision.
	var door:=wreck.find_child("door_cabin_L",true,false) as Node3D
	if door:door.position.z-=1.48
	for part:MeshInstance3D in wreck.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(i).resource_name!="glass":continue
			var glass:=part.get_active_material(i) as StandardMaterial3D
			glass.albedo_color=Color("253640")
			glass.roughness=.38
