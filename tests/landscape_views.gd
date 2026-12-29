extends SceneTree
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1000x874 --path . --script res://tests/landscape_views.gd -- above start falls
# Compare landscape changes in consistent light, without starting a campaign.
# Views are [camera x, z, look at x, z] in map coordinates. "above" is the whole map, drawn
# at the angle of Brandonn's picture (stretch it 1.155 times taller to lay them side by side).
const VIEWS := {
	"start":[364,114,352,124], "ravine":[345,133,334,158], "lair":[330,186,321,201],
	"heights":[296,186,299,120], "pass":[307,112,309,88], "summit":[284,46,262,120],
	"shelf":[238,90,216,130], "falls":[222,146,212,116], "overlook":[251,140,212,205],
	"gate":[64,92,58,72], "heli":[172,112,158,104], "clan":[106,226,86,222], "clifftop":[130,143,96,215],
	"temple":[74,290,58,276], "bridge":[249,263,249,244], "log":[141,262,140,246], "river":[238,296,190,262],
	"station":[292,304,278,296], "parking":[372,300,386,310], "ruins":[196,346,182,338], "meadow":[256,396,240,386],
	"lake":[300,412,340,394], "sinkhole":[340,420,352,428], "camp":[153,412,138,404], "school":[78,414,58,398],
	"island":[-30,395,-80,392], "stilts":[-30,346,-48,334], "wade":[18,410,-20,392], "mouth":[20,408,31,406], "village":[-46,352,-46,336], "hut":[-58,334,-68,336], "easthut":[-36,337,-24,336], "landing":[-43,322,-46,312], "truck":[-24,424,-15,429], "drum":[-98,302,-102,296], "seal":[-84,384,-80,400], "above":[]
}
func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check():
	# Draw only the frames that are saved. Needs --fixed-fps 60.
	RenderingServer.render_loop_enabled=false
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
		if label=="above":
			await _above(game,cam,env,folder)
			continue
		cam.position=game.world.on_terrain(off+Vector3(row[0],0,row[1]))+Vector3.UP*1.75
		var aim:=off+Vector3(row[2],0,row[3])
		aim.y=cam.position.y-Vector2(row[0]-row[2],row[1]-row[3]).length()*.19
		if label=="falls":aim.y=off.y+48.
		cam.look_at(aim)
		cam.reset_physics_interpolation()
		await _shoot()
		var pic:=root.get_texture().get_image()
		if pic.save_png(folder.path_join(label+".png"))!=OK:
			quit(1)
			return
		print("VIEW ",label," ",cam.position-off)
	quit()

func _above(game:Node, cam:Camera3D, env:Environment, folder:String) -> void:
	env.fog_enabled=false
	game.weather.sun.shadow_enabled=false
	for n:GeometryInstance3D in game.world.find_children("*","GeometryInstance3D",true,false):
		if n.get_parent() is Land and (n.name.begins_with("Ground_") or n.name.begins_with("Water_")):
			n.visible=n.name.ends_with("_1") if n.name.begins_with("Water_") else n.name.ends_with("_2")
			n.visibility_range_begin=0
			n.visibility_range_end=0
		elif n.visibility_range_begin<30: n.visibility_range_end=0 if n.visibility_range_begin==0 or n.visibility_range_begin==16 else n.visibility_range_end
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.far=3000
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=576
	var middle:=PineForestBase.MAP_OFFSET+Vector3(145,0,201)
	cam.look_at_from_position(middle+Vector3(0,866,500),middle)
	await _shoot()
	root.get_texture().get_image().save_png(folder.path_join("above.png"))
	print("VIEW above")

func _shoot() -> void:
	for j in 4: await process_frame
	RenderingServer.render_loop_enabled=true
	for j in 4: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled=false
