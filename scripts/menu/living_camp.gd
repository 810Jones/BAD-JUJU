extends Node3D
var game:Node
var jones:Player
var lamp:OmniLight3D
var dressing:Node3D
var level:=-1
var clock:=0.0
var next_call:=12.0
var maintenance:=4.0
const FIRE:=Omj.MENU_CAMP+Vector3(1.7,0.0,0.5)
func build(g:Node) -> void:
	game=g
	jones=Player.new()
	jones.set_meta("agent_jones",true)
	jones.collision_layer=0
	jones.collision_mask=0
	add_child(jones)
	jones.setup()
	jones.play("idle")
	jones.visible=false
	jones.avatar.reload(2.4)
	jones.avatar.hold("gun","pistol",false)
	jones.position=FIRE+game.menu_right*1.7+game.menu_fwd*0.95
	jones.face(FIRE-game.menu_fwd*1.2)
	lamp=OmniLight3D.new()
	lamp.position=FIRE+Vector3.UP*0.65
	lamp.light_color=Color("ffa755")
	lamp.omni_range=6
	add_child(lamp)
	refresh(0)

func _prop(mesh:Mesh,p:Vector3,yaw:float,scale_by:float) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=mesh
	m.position=p
	m.rotation.y=yaw
	m.scale=Vector3.ONE*scale_by
	dressing.add_child(m)
	return m

func refresh(n:int) -> void:
	if n==level: return
	level=n
	if dressing: dressing.queue_free()
	dressing=Node3D.new()
	add_child(dressing)
	var right:Vector3=game.menu_right
	var fwd:Vector3=game.menu_fwd
	var yaw:=atan2(-right.z,right.x)
	var bedroll:=BoxMesh.new()
	bedroll.size=Vector3(1.65,0.08,0.75)
	var bed:=_prop(bedroll,FIRE+fwd*2.5+right*3.3,yaw,1.0)
	var cloth:=StandardMaterial3D.new()
	cloth.albedo_color=Color("515245")
	cloth.roughness=1.0
	bed.material_override=cloth
	if n>=2:
		_prop(EnvPBR.model("medical_box"),FIRE-right*2.1,0.2,1.4)
		_prop(EnvAssets.mesh("pirate/crate"),FIRE-right*2.6+fwd*0.8,0.8,0.55)
	if n>=4:
		for k in [-3,-1,1,3]:
			_prop(EnvAssets.mesh("survival/fence-fortified"),FIRE+fwd*4.1+right*k,yaw,1.1)
	if n>=6:
		_prop(EnvAssets.mesh("factory/machine"),FIRE+fwd*2.8+right*3,yaw,1.2)
		var gen:=OmniLight3D.new()
		gen.light_color=Color("92dcff")
		gen.light_energy=3
		gen.position=FIRE+fwd*2.8+right*3+Vector3.UP
		gen.omni_range=7
		dressing.add_child(gen)
	if n>=10:
		var pool:=PlaneMesh.new()
		pool.size=Vector2(24,9)
		var water:=_prop(pool,FIRE+fwd*7.5+Vector3.UP*0.09,yaw,1)
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("243735")
		mat.roughness=0.15
		water.material_override=mat
		_prop(EnvAssets.mesh("pirate/boat-row-small"),FIRE+fwd*5.2-right*1.5,yaw+0.4,1.8)

func _process(delta:float) -> void:
	visible=game.mode=="menu" and game.menu_push_t<0
	if not visible:return
	clock+=delta
	jones.visible = clock > 0.28 and level < 3
	lamp.light_energy=1.4+0.3*sin(clock*11)+0.25*sin(clock*17)
	maintenance-=delta
	if maintenance<=0:
		jones.avatar.reload(2.4)
		maintenance=10
	next_call-=delta
	if next_call<=0:
		next_call=28
		game.audio.play("radio_static",null,-14,0.0)
