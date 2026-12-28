extends Node3D

const ROOM = preload("res://way/frontier/scifi-reactor-room.glb")
const ORIGIN := Vector3(-690,0,-300)
const SCALE := 1.65
const ENTRY := Vector3(0,.12,6.15)
const WORKBENCH := Vector3(-2.8,.12,4.5)
const LANDINGS := [Vector3(5.8,.16,5.6),Vector3(5.5,4.62,0),Vector3(-4.85,9.12,0)]
const JONES := Vector3(2.2,.1,4)
var game:Node
var deck:=0

func _ready() -> void:
	position=ORIGIN
	var room:Node3D=ROOM.instantiate()
	room.scale=Vector3.ONE*SCALE
	add_child(room)
	for mesh:MeshInstance3D in room.find_children("*","MeshInstance3D",true,false):
		mesh.create_trimesh_collision()
	for point in [Vector3(0,2,0),Vector3(0,7,0),Vector3(0,11,0),Vector3(-3,2,5),Vector3(4,2,4),Vector3(-5,10,0)]:
		var lamp:=OmniLight3D.new()
		lamp.position=point*SCALE
		lamp.light_color=Color("ffb677") if point.z>0 else Color("72ceff")
		lamp.omni_range=13
		lamp.light_energy=5.0
		add_child(lamp)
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
	game.world.get_node("Farangi").visible=true
	game.player.position=game.world.on_terrain(preload("res://way/farangi.gd").LAIR)
	game.player.velocity=Vector3.ZERO
	game.player.fall_speed=0
	game.audio.play("store_door",game.player.position,-6.0)

func local_pos() -> Vector3:
	return (game.player.position-ORIGIN)/SCALE

func prompt() -> String:
	var p:=local_pos()
	if p.distance_to(ENTRY)<1.65: return "Leave Jones’s lair"
	if p.distance_to(JONES)<1.7 and not game.run.forest_story.get("jones_departed",false):return "Talk to Jones"
	if p.distance_to(WORKBENCH)<1.85: return "Rest • Save • Craft"
	if p.distance_to(LANDINGS[2])<1.8: return "Lift controls"
	for i in [0,1]:
		if p.distance_to(LANDINGS[i])<2.1: return "Use catwalk access"
	return ""

func floor_index() -> int:
	return clampi(roundi(local_pos().y/4.5),0,2)
