extends Node3D

const START := Vector3(23.16,-0.66,47.56)
var walker := CharacterBody3D.new()
var eye := Camera3D.new()
var stick := -1
var origin := Vector2.ZERO
var move := Vector2.ZERO
var hint := Label.new()

func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = EnvPolyhaven.sky_texture()
	env.sky.sky_material = pano
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce8ff")
	env.ambient_light_energy = 0.58
	env.fog_enabled = true
	env.fog_light_color = Color("a4b8ba")
	env.fog_density = 0.012
	env.fog_sun_scatter = 0.35
	eye.environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(0.273,-0.513,0.814))
	sun.light_color = Color("ffedce")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 38
	add_child(walker)
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	col.shape = capsule
	col.position.y = 0.9
	walker.add_child(col)
	walker.floor_snap_length = 0.55
	walker.floor_max_angle = 0.95
	walker.position = START
	walker.rotation.y = 1.43
	walker.add_child(eye)
	eye.position.y = 1.6
	eye.current = true
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -68
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override("outline_size",6)
	hint.text = "Drag left to walk    ·    Drag right to look" if DisplayServer.is_touchscreen_available() else "Click to look    ·    WASD to walk    ·    Shift to run    ·    Esc to release"
	get_tree().create_timer(9).timeout.connect(hint.hide)
	if OS.has_feature("web"):
		await get_tree().process_frame
		JavaScriptBridge.eval("if(window.bjGameReady) window.bjGameReady()",true)

func _look(delta:Vector2):
	walker.rotate_y(-delta.x*0.003)
	eye.rotation.x = clampf(eye.rotation.x-delta.y*0.003,-1.45,1.45)

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x<get_viewport().get_visible_rect().size.x/2:
			stick=e.index
			origin=e.position
		elif not e.pressed and e.index==stick:
			stick=-1
			move=Vector2.ZERO
	elif e is InputEventScreenDrag:
		if e.index==stick: move=((e.position-origin)/90).limit_length()
		else: _look(e.relative)
	elif e is InputEventMouseButton and e.pressed and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		_look(e.relative)
	elif e.is_action_pressed("ui_cancel"):
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _physics_process(dt):
	var dir := move+Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var v := walker.basis*Vector3(dir.x,0,dir.y).limit_length()*(6 if Input.is_key_pressed(KEY_SHIFT) or move.y< -0.9 else 3)
	walker.velocity = Vector3(v.x,walker.velocity.y-20*dt,v.z)
	if walker.is_on_floor() and Input.is_key_pressed(KEY_SPACE): walker.velocity.y=5
	var before := walker.position
	walker.move_and_slide()
	if maxf(absf(walker.position.x),absf(walker.position.z))>97:
		walker.position = before
	if walker.position.y< -14: walker.position=START
