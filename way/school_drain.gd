class_name SchoolDrain
extends Node3D
# The school's lower level. It is flooded to the pipes until the valve is opened, then
# drained to the waist, which uncovers the storm drain out to the swamp. The rooms are the
# supplied boiler room and the vaulted shell of the supplied bunker, kept apart from the map.

const ORIGIN := Vector3(-1300,0,200)
const FULL := 2.95                     # up to the pipes, over the top of the drain
const DRAINED := .95                   # waist deep. Swimming starts at 1.3
const START := Vector3(.6,.05,.2)
const LADDER := Vector3(1.2,0,-2.3)
const VALVE := Vector3(-1.99,3.3,-1.9)
const SEGMENTS := 4
const LENGTH := 4.0
const FAR := 4.0+SEGMENTS*LENGTH
const WALL := 1.42                     # half the width between the drain's walls

const BOILER = preload("res://assets/env/models/tevy/boiler.glb")
static var _shell:Array[Mesh] = []

var game:Node
var water := MeshInstance3D.new()
var level := FULL
var outlet:SubViewport
var outlet_material:StandardMaterial3D

func _ready() -> void:
	name="SchoolDrain"
	position=ORIGIN
	add_to_group(WaterQuery.GROUP)
	var room:Node3D = BOILER.instantiate()
	add_child(room)
	# Leave an opening in the front wall where the drain meets it.
	var front:MeshInstance3D = room.find_child("wall_front",true,false)
	var box := front.transform*front.mesh.get_aabb()
	for piece in [[-5.3,-1.56,0.0,4.5],[1.56,5.3,0.0,4.5],[-1.56,1.56,3.02,4.5]]:
		var part := MeshInstance3D.new()
		part.mesh=front.mesh
		var size := Vector3((piece[1]-piece[0])/box.size.x,(piece[3]-piece[2])/box.size.y,1)
		part.transform=Transform3D(Basis.from_scale(size),Vector3(piece[0]-box.position.x*size.x,piece[2]-box.position.y*size.y,0))*front.transform
		front.get_parent().add_child(part)
	front.visible=false
	var red := StandardMaterial3D.new()
	red.albedo_color=Color("b3261c")
	red.roughness=.8
	(room.find_child("valve_wheel_1_mesh",true,false) as MeshInstance3D).material_override=red
	for i in SEGMENTS: vault(self,Transform3D(Basis.IDENTITY,Vector3(0,0,4.0+LENGTH*(i+.5))))
	var day := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=Vector2(4,3.5)
	day.mesh=quad
	day.position=Vector3(0,1.75,FAR-.05)
	day.rotation.y=PI
	var glare := StandardMaterial3D.new()
	glare.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glare.albedo_color=Color("9fb79c")
	outlet_material=glare
	day.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	day.material_override=glare
	add_child(day)
	var plane := PlaneMesh.new()
	plane.size=Vector2(10,FAR+4.2)
	water.mesh=plane
	var tunnel_water:=EnvNature.water_material(.55).duplicate() as ShaderMaterial
	tunnel_water.set_shader_parameter("sky",Color("394e48"))
	tunnel_water.set_shader_parameter("clarity",.94)
	water.material_override=tunnel_water
	water.position.z=(FAR-4)*.5
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	for lamp in [[Vector3(-1.2,3.5,-.6),"ffd2a0",2.0,8.0],[Vector3(2.6,3.3,1.6),"c3d6ed",1.4,8.0],[Vector3(0,2.5,8),"ffd2a0",.9,6.0],[Vector3(0,1.9,FAR-1.5),"b9d8ae",1.3,8.0]]:
		var light := OmniLight3D.new()
		light.position=lamp[0]
		light.light_color=Color(lamp[1])
		light.light_energy=lamp[2]
		light.omni_range=lamp[3]
		add_child(light)
	# Plain boxes, so pipes on the floor do not catch anyone's feet.
	for b in [[Vector3(-5,-.5,-4),Vector3(5,0,FAR)],[Vector3(-5.4,0,-4),Vector3(-4.8,4,4)],[Vector3(4.8,0,-4),Vector3(5.4,4,4)],[Vector3(-5,0,-4.5),Vector3(5,4,-3.8)],
		[Vector3(-5,0,3.8),Vector3(-WALL,4,4.6)],[Vector3(WALL,0,3.8),Vector3(5,4,4.6)],[Vector3(-3,0,4),Vector3(-WALL,4,FAR)],[Vector3(WALL,0,4),Vector3(3,4,FAR)],[Vector3(-3,0,FAR-.3),Vector3(3,4,FAR+.4)],
		[Vector3(-3.6,0,-4),Vector3(-1.2,3,.9)],[Vector3(2.7,0,-3.6),Vector3(4.4,3,-1.9)],[Vector3(-5,3.7,-4),Vector3(5,4.2,4)],[Vector3(-3,3.0,4),Vector3(3,3.4,FAR)]]:
		solid(self,b[0],b[1])
	set_level(FULL)
	visible=false
	visibility_changed.connect(_refresh_outlet)

# The far end looks west from the actual outfall. Capture only on entry,
# while the day cycle is paused, and release the buffer on departure.
func _refresh_outlet()->void:
	if not is_visible_in_tree():
		outlet_material.albedo_texture=null
		if is_instance_valid(outlet):
			outlet.queue_free()
			outlet=null
		return
	if DisplayServer.get_name()=="headless" or is_instance_valid(outlet):return
	outlet=SubViewport.new()
	outlet.name="OutfallView"
	outlet.size=Vector2i(512,448)
	outlet.render_target_update_mode=SubViewport.UPDATE_ONCE
	outlet.gui_disable_input=true
	add_child(outlet)
	var camera:=Camera3D.new()
	outlet.add_child(camera)
	camera.environment=game.weather.env
	camera.far=155.
	camera.fov=70.
	var eye:Vector3=game.world.on_terrain(Marsh.spot(Marsh.OUTFALL))+Vector3.UP*1.75
	camera.look_at_from_position(eye,eye+Vector3.LEFT)
	camera.current=true
	outlet_material.albedo_color=Color.WHITE
	outlet_material.albedo_texture=outlet.get_texture()
	var capture:=outlet
	await RenderingServer.frame_post_draw
	if is_instance_valid(capture) and capture==outlet:
		capture.render_target_update_mode=SubViewport.UPDATE_DISABLED

static func solid(parent:Node3D, low:Vector3, high:Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=high-low
	col.shape=box
	col.position=(low+high)*.5
	body.add_child(col)
	parent.add_child(body)
	return body

# One length of the bunker's vault, open at both ends, without its back wall, desks and dials.
static func vault(parent:Node3D, at:Transform3D) -> void:
	const Plants := preload("res://scripts/menu/menu_shrubs.gd")
	if _shell.is_empty():
		for part in Plants._meshes("res://way/frontier/cold-war-bunker-control-room.glb"):
			var cut := ArrayMesh.new()
			for s in part.mesh.get_surface_count():
				var arrays:Array = part.mesh.surface_get_arrays(s)
				var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var index:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				for i in points.size(): points[i]=part.xf*points[i]
				arrays[Mesh.ARRAY_VERTEX]=points
				var keep := PackedInt32Array()
				for i in range(0,index.size(),3):
					var low := points[index[i]].min(points[index[i+1]]).min(points[index[i+2]])
					var high := points[index[i]].max(points[index[i+1]]).max(points[index[i+2]])
					if high.z<-1.8: continue
					if high.y>.02 and high.y<2.36 and high.z<1.7 and maxf(absf(low.x),absf(high.x))<1.845: continue
					keep.append_array(index.slice(i,i+3))
				if keep.is_empty(): continue
				arrays[Mesh.ARRAY_INDEX]=keep
				cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				cut.surface_set_material(cut.get_surface_count()-1,part.mesh.surface_get_material(s))
			_shell.append(cut)
	for mesh in _shell:
		var node := MeshInstance3D.new()
		node.mesh=mesh
		node.transform=at
		parent.add_child(node)

func set_level(y:float) -> void:
	level=y
	water.position.y=y

func lower() -> void:
	set_level(FULL)
	game.audio.play("swim",ORIGIN+Vector3.UP,-2)
	create_tween().tween_method(set_level,FULL,DRAINED,4.5).set_trans(Tween.TRANS_SINE)

func depth_at(at:Vector3) -> float:
	var p := at-ORIGIN
	if not visible or absf(p.x)>6 or p.z<-5 or p.z>FAR+1 or absf(p.y)>5: return 0.0
	return clampf(level-p.y,0.0,2.0)

func _place(at:Vector3, yaw:float) -> void:
	game.player.position=at
	game.player.velocity=Vector3.ZERO
	game.player.fall_speed=0
	game.player.rotation.y=yaw
	game.cam_yaw=yaw+PI
	game.cam_pitch=0
	game._frame_camera("play")
	game.camera.position=game.cam_pos
	game.cam_look=game.cam_target

func enter(from_swamp:=false) -> void:
	set_level(DRAINED)
	visible=true
	game.set_meta("school_drain",true)
	game.cycle.running=false
	_place(ORIGIN+(Vector3(0,.05,FAR-2.2) if from_swamp else START),PI if from_swamp else 0.0)
	game.audio.play("splash",game.player.position,-6.0)

func leave(to_swamp:bool) -> void:
	game.remove_meta("school_drain")
	visible=false
	game.cycle.running=true
	game.ui.minimap.visible=true
	if to_swamp: _place(game.world.on_terrain(Marsh.spot(Marsh.OUTFALL)),-PI/2)
	else: _place(game._free_forest_point(ForestStory.SCHOOL),0.0)
	game.audio.play("splash" if to_swamp else "store_door",game.player.position,-6.0)

func prompt() -> String:
	var p:Vector3 = game.player.position-ORIGIN
	if p.z>FAR-2.6: return "Wade out to the swamp"
	if Vector2(p.x-LADDER.x,p.z-LADDER.z).length()<1.5: return "Climb back up to the school"
	return ""
