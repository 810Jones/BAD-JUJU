extends Node3D

const ROOM = preload("res://way/frontier/scifi-reactor-room.glb")
const ORIGIN := Vector3(-1300,0,-300)
const SCALE := 1.65
const ENTRY := Vector3(0,.12,6.15)
const WORKBENCH := Vector3(-2.8,.12,4.5)
const LANDINGS := [Vector3(5.94,.12,7.28),Vector3(5.5,4.62,0),Vector3(-4.85,9.12,0)]
const JONES := Vector3(2.2,.1,4)
var game:Node
var deck:=0

func _ready() -> void:
	position=ORIGIN
	var room:Node3D=ROOM.instantiate()
	room.scale=Vector3.ONE*SCALE
	add_child(room)
	for mesh:MeshInstance3D in room.find_children("*","MeshInstance3D",true,false):
		if mesh.name=="reactor_hall":_walkable_hall(mesh)
		else:
			if mesh.name=="wall_front":mesh.position.z+=1.17
			mesh.create_trimesh_collision()
	for point in [Vector3(0,2,0),Vector3(0,7,0),Vector3(0,11,0),Vector3(-3,2,5),Vector3(4,2,4),Vector3(-5,10,0)]:
		var lamp:=OmniLight3D.new()
		lamp.position=point*SCALE
		lamp.light_color=Color("ffb677") if point.z>0 else Color("72ceff")
		lamp.omni_range=13
		lamp.light_energy=2.2
		add_child(lamp)
	_furnish()
	visible=false

func arrive(at:Vector3) -> void:
	game.player.position=ORIGIN+at*SCALE
	game.player.velocity=Vector3.ZERO
	game.player.fall_speed=0
	game.player.rotation.y=PI
	game.cam_yaw=0 if at==ENTRY else PI*0.32 if at.x<0 else PI/2
	game.cam_pitch=0
	game._frame_camera("play")
	game.camera.position=game.cam_pos
	game.cam_look=game.cam_target

func enter(from_lift:bool=false) -> void:
	game.set_meta("jones_lab",true)
	game.cycle.running=false
	game.player.floor_constant_speed=true
	game.world.get_node("Farangi").visible=false
	visible=true
	deck=2 if from_lift else 0
	arrive(LANDINGS[deck] if from_lift else ENTRY)
	game.audio.play("store_door",game.player.position,-6.0)

func leave() -> void:
	game.ui.minimap.visible=true
	game.remove_meta("jones_lab")
	visible=false
	game.cycle.running=true
	game.player.floor_constant_speed=false
	game.world.get_node("Farangi").visible=true
	game.player.position=game.world.on_terrain(preload("res://way/farangi.gd").LAIR)
	game.player.velocity=Vector3.ZERO
	game.player.fall_speed=0
	game.audio.play("store_door",game.player.position,-6.0)

func local_pos() -> Vector3:
	return (game.player.position-ORIGIN)/SCALE

func prompt() -> String:
	var p:=local_pos()
	if p.distance_to(SPECIMENS)<1.2:return "Inspect specimens"
	if p.distance_to(ARCHIVE)<1.2:return "Army archive"
	if Vector2(p.x-CLOCK.x,p.z-CLOCK.z).length()<1.64 and p.y<1:return "Examine clock"
	if p.distance_to(ENTRY)<1.65: return "Leave Jones’s lair"
	if p.distance_to(JONES)<1.7 and not game.run.forest_story.get("jones_departed",false):return "Talk to Jones"
	if p.distance_to(WORKBENCH)<1.85: return "Rest • Save • Craft"
	if p.distance_to(LANDINGS[2])<1.8: return "Lift controls"
	for i in [0,1]:
		if p.distance_to(LANDINGS[i])<2.1: return "Use catwalk access"
	return ""

func floor_index() -> int:
	return clampi(roundi(local_pos().y/4.5),0,2)

# Use the supplied stair tread vertices as a continuous collision hull.
# Small floor cables in the approach are below a normal stride.
func _walkable_hall(mesh:MeshInstance3D) -> void:
	var faces:PackedVector3Array = mesh.transform * mesh.mesh.get_faces()
	var solid:=PackedVector3Array()
	var treads:=PackedVector3Array()
	for i in range(0,faces.size(),3):
		var tri:=faces.slice(i,i+3)
		var low:=tri[0].min(tri[1]).min(tri[2])
		var high:=tri[0].max(tri[1]).max(tri[2])
		if low.x>=5.44 and high.x<=6.66 and low.z>1.75 and high.z<7.02 and high.y<4.51 and low.y>.13 and high.y-low.y<.08 and absf(high.y-(7.247-high.z)*.865)<.28:
			treads.append_array(tri)
			continue
		if low.z>6.52 and high.y<.36 and high.y>.09 and low.x>-.5:continue
		solid.append_array(tri)
	var body:=StaticBody3D.new()
	mesh.get_parent().add_child(body)
	var hall:=ConcavePolygonShape3D.new()
	hall.set_faces(solid)
	var stairs:=ConvexPolygonShape3D.new()
	# Extend just the collision at the first riser to the existing floor.
	for v in treads.duplicate():
		if v.z>7.0:treads.append(Vector3(v.x,0,v.z+.24))
	stairs.points=treads
	for shape in [hall,stairs]:
		var col:=CollisionShape3D.new()
		col.shape=shape
		body.add_child(col)

const ARCHIVE:=Vector3(-3.2,4.55,0)
const SPECIMENS:=Vector3(3.45,4.55,0)
const CLOCK:=Vector3(-1.15,1.41,8.35)
var hands:Array[Node3D]=[]
var doors:Array[Node3D]=[]
var unlocked:=false

func _furnish() -> void:
	# The refuge shares the reactor's original service floor and both galleries.
	_prop(preload("res://way/frontier/salvage-workbench.glb"),Vector3(-2.2,0,3.87),.08)
	_prop(preload("res://way/frontier/armchair.glb"),Vector3(-5.88,.02,2.2),1.22)
	_prop(preload("res://way/frontier/rumpled-single-bed.glb"),Vector3(-6.25,.02,0),0)
	_prop(preload("res://way/frontier/lab-island-bench.glb"),Vector3(-5.5,.02,-2.3),0)
	var shelf:=_prop(preload("res://way/frontier/specimen-jar-shelf.glb"),Vector3(3.42,4.505,-1.05),.20)
	# Compatibility rendering lacks glTF transmission. Keep the supplied
	# liquid colours and use alpha blending for the glass and its contents.
	for mesh:MeshInstance3D in shelf.find_children("*","MeshInstance3D",true,false):
		for index in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(index) as StandardMaterial3D
			if not mat:continue
			var glass:="glass" in mat.resource_name
			if not glass and not "liquid" in mat.resource_name:continue
			var surface:StandardMaterial3D=mat.duplicate()
			surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			surface.albedo_color.a=.13 if glass else .48
			surface.render_priority=2 if glass else 1
			mesh.set_surface_override_material(index,surface)
	var safe:=_prop(preload("res://way/frontier/double-door-office-safe.glb"),Vector3(-3.02,4.505,-1.08),.05,false)
	for side in ["left","right"]:
		var door:Node3D=safe.find_child("safe_door_"+side,true,false)
		doors.append(door)
		door.rotation.y=0
	var clock:=_prop(preload("res://way/frontier/wall-clock.glb"),CLOCK,PI,false)
	clock.scale=Vector3.ONE*2.0
	for hand in ["hour","minute","second"]:
		hands.append(clock.find_child("hand_"+hand,true,false))
	for spot in [ARCHIVE,SPECIMENS,WORKBENCH,CLOCK]:
		var light:=OmniLight3D.new()
		light.position=spot*SCALE+Vector3.UP*1.8
		light.light_color=Color("98e4ff") if spot.y>4 else Color("ffb877")
		light.omni_range=4.5
		light.light_energy=1.1
		add_child(light)

func _prop(asset:PackedScene,at:Vector3,yaw:float,solid:=true) -> Node3D:
	var prop:Node3D=asset.instantiate()
	add_child(prop)
	prop.position=at*SCALE
	prop.rotation.y=yaw
	if solid:
		for mesh:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			mesh.create_trimesh_collision()
	return prop

func _process(_delta:float) -> void:
	if not visible or not game:return
	var seconds:=Time.get_ticks_msec()/1000.
	for i in hands.size():
		hands[i].rotation.z=TAU*fmod(seconds/[43200.,3600.,60.][i],1.)
	var open:bool=game.run.get("army_file",false)
	if unlocked!=open:
		unlocked=open
		for i in doors.size():
			var angle:=(-1.22 if i==0 else 1.65) if open else 0.
			create_tween().tween_property(doors[i],"rotation:y",angle,.6)

func inspect(kind:String) -> void:
	var shot: Array
	match kind:
		"specimens":shot=[Vector3(3.56,5.35,.25),Vector3(3.42,5.04,-1.05)]
		"archive":shot=[Vector3(-2.95,5.26,.06),Vector3(-3.02,4.68,-1.08)]
		"clock":shot=[Vector3(-1.10,1.57,7.22),CLOCK-Vector3.UP*.20]
		"workbench":shot=[Vector3(-2.38,1.05,5.55),Vector3(-2.2,.23,3.87)]
		_:return
	game.set_meta("forest_cam",[ORIGIN+shot[0]*SCALE,ORIGIN+shot[1]*SCALE])
	game.player.visible=false
