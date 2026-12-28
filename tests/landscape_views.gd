extends SceneTree
# Compare landscape changes in consistent light, without starting a campaign.
const VIEWS := {
	"pool":[211,137,212,106], "falls":[220,125,212,112], "overlook":[249,139,212,128],
	"summit":[284,40,252,115], "switchback":[245,115,271,205],
	"cliff":[252,148,270,145], "clan":[94,216,83,226],
	"gate":[61,117,58,75], "foothills":[239,220,245,131],
	"rim":[308,195,263,340], "park":[242,355,300,410],
	"banks":[230,269,244,311], "barren":[318,249,250,246],
	"pass":[270,98,181,192], "school":[198,368,198,385], "meadow":[232,389,253,385], "lake":[323,392,349,397], "ridge":[340,250,318,260], "creek":[334,259,347,247], "shore":[337,378,342,402], "jetty":[314,391,333,391], "dock":[331,391,346,393]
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
	game._show_region(false)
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
	var off:=PineForestBase.MAP_OFFSET
	for label in VIEWS:
		if OS.get_cmdline_user_args().size()>0 and not label in OS.get_cmdline_user_args():continue
		var row:Array=VIEWS[label]
		cam.position=game.world.on_terrain(off+Vector3(row[0],0,row[1]))+Vector3.UP*1.75
		var aim:=off+Vector3(row[2],0,row[3])
		aim.y=cam.position.y-Vector2(row[0]-row[2],row[1]-row[3]).length()*.19
		if label=="pool" or label=="falls":aim.y=off.y+44.
		cam.look_at(aim)
		cam.reset_physics_interpolation()
		for j in 3:await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		if pic.save_png(folder.path_join(label+".png"))!=OK:
			quit(1)
			return
		print("VIEW ",label," ",cam.position-off)
	quit()
