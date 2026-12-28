extends SceneTree
# Compare landscape changes in consistent light, without starting a campaign.
const VIEWS := {
	"wreck":[365,114,356,120], "south":[364,126,352,158], "evac":[350,154,353,167],
	"approach":[329,190,319,203],"door":[323,198,319,203],"return":[322,199,334,181],
	"reverse":[310,210,319,203]
}
func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	game._show_region(true)
	game.set_process(false)
	game.set_physics_process(false)
	for n in game.find_children("*","CanvasLayer",true,false):n.visible=false
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var env:Environment=game.weather.env
	cam.environment=env
	game.weather.restore_flat_sky()
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=32
	env.fog_depth_end=146
	env.fog_density=1
	env.fog_light_color=Color("83999b")
	game.weather.landscape_sky(1.1,1.)
	env.ambient_light_color=Color("b7cdd7")
	env.ambient_light_energy=.65
	game.weather.sun.light_color=Color("ffe5c5")
	game.weather.sun.light_energy=1.1*.72
	game.weather.sun.rotation_degrees=Vector3(-50,-35,0)
	var folder:=OS.get_user_data_dir()
	print("VIEWS ",folder)
	var off:=preload("res://way/farangi.gd").OFFSET
	for label in VIEWS:
		var row:Array=VIEWS[label]
		cam.position=game.world.on_terrain(off+Vector3(row[0],0,row[1]))+Vector3.UP*1.75
		var aim:=off+Vector3(row[2],0,row[3])
		aim.y=cam.position.y-Vector2(row[0]-row[2],row[1]-row[3]).length()*.19
		cam.look_at(aim)
		cam.reset_physics_interpolation()
		for j in 3:await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		if pic.save_png(folder.path_join(label+".png"))!=OK:
			quit(1)
			return
		print("VIEW ",label," ",cam.position-off)
	quit()
