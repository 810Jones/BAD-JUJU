extends SceneTree
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1000x874 --path . --script res://tests/landscape_views.gd -- above start falls
# Compare landscape changes in consistent light, without starting a campaign.
# Views are [camera x, z, look at x, z] in map coordinates. "above" is the whole map, drawn
# at the angle of Brandonn's picture (stretch it 1.155 times taller to lay them side by side).
const VIEWS := {
	"boat_waterdoor":[325,392,318,392],"boat_inside":[320,392,315,392],
	"ranger_lane":[281,299,268,295.5],"ranger_door":[275,295.5,268,295.5],"ranger_inside":[270,295.5,265.5,295],"ranger_back":[258,291,268,295],
	"radio_post":[281,41,283,37],"radio_approach":[289,48,286,37],"salvage":[160,105,156,106],
	"drain_entry":[], "drain_exit":[], "school_door":[65.08,411,65.08,404],"school_b1":[],"school_b2":[],
	"sedan":[390,308,394,312],"shoulder":[386,319,387,313],
	"sign_road":[381,302,376.4,300.6],"sign_lake":[307,402,302.8,398.4],
	"boat_front":[301,402,299,392],"boat_back":[292,389,299,392],
	"mill_east":[156,408,135,403],"mill_school":[114,403,135,403],"mill_yard":[140,404,135,403],
	"aid_north":[261,351,266,356],"aid_south":[200,434,194,436],
	"gate_door":[55,80,52,69], "crash":[162,109,156,105], "forest_edge":[268,320,280,329],
	"start":[364,114,352,124], "ravine":[345,133,334,158], "lair":[330,186,321,201],
	"heights":[296,186,299,120], "pass":[307,112,309,88], "summit":[284,46,262,120],
	"shelf":[238,90,216,130], "falls":[222,146,212,116], "overlook":[251,140,212,205],
	"gate":[64,92,58,72], "heli":[172,112,158,104], "clan":[106,226,86,222], "clifftop":[130,143,96,215],
	"temple":[74,290,58,276], "bridge":[249,263,249,244], "log":[141,262,140,246], "river":[238,296,190,262],
	"station":[292,304,278,296], "parking":[372,300,386,310], "ruins":[196,346,182,338], "meadow":[256,396,240,386],
	"lake":[300,412,340,394], "sinkhole":[340,420,352,428], "camp":[153,412,138,404], "school":[78,414,58,398],
	"island":[-30,395,-80,392], "stilts":[-30,346,-48,334], "wade":[18,410,-20,392], "mouth":[20,408,31,406], "village":[-46,352,-46,336], "hut":[-58,334,-68,336], "easthut":[-36,337,-24,336], "landing":[-43,322,-46,312], "truck":[-24,424,-15,429], "drum":[-98,302,-102,296], "seal":[-84,384,-80,400], "at_naos":[66,300,58,276], "at_rangers":[284,304,268,296], "at_lot":[374,322,388,306], "at_ruins":[190,358,181,337], "at_boathouse":[322,412,308,393], "at_logging":[152,420,139,404], "at_camp1":[266,361,258,347], "at_camp2":[212,446,199,430], "at_bridge":[241,250,249,253], "at_bridge2":[236.5,261.5,250,251], "at_log":[140,262,141,251], "at_bench":[299,414.5,303,411], "at_meadow":[236,402,243,386], "at_woods":[214,300,190,290], "in_temple":[60,287,57,272], "in_lot":[377,309,392,306], "in_lot2":[398,314,384,303], "in_ruins":[182,343,182,330], "in_ruins2":[181,339,190,343], "in_ruins3":[186,334,172,344], "in_logging":[143,412,138,401], "in_camp1":[258,354,258,346], "in_camp2":[202,436,199,429], "under_falls":[212,118,212,96], "spray2":[122,160,119,150], "log2":[131,258,142,250], "bench2":[185,143,188,136], "bridge3":[249,263,248,253], "jetty2":[307,396,325,396], "above":[]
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
		if label in ["school_b1","school_b2"]:
			var floor_room:=Node3D.new()
			game.add_child(floor_room)
			var level:=1 if label=="school_b1" else 2
			var origin:=ForestStory.SCHOOL-Vector3.UP*(24+level*4)
			floor_room.position=origin
			var shot:=ForestStory.stage_school_floor(floor_room,level)
			cam.look_at_from_position(origin+shot[0],origin+shot[1])
			cam.reset_physics_interpolation()
			await _shoot()
			if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK:
				quit(1)
				return
			floor_room.queue_free()
			print("VIEW ",label)
			continue
		if label.begins_with("drain_"):
			var room:=SchoolDrain.new()
			room.game=game
			game.add_child(room)
			room.set_level(SchoolDrain.DRAINED)
			room.visible=true
			var eye:=SchoolDrain.ORIGIN+Vector3(0,1.75,16 if label=="drain_exit" else 2)
			cam.look_at_from_position(eye,eye+Vector3.BACK)
			cam.reset_physics_interpolation()
			await _shoot()
			print("OUTLET mode ",room.outlet.render_target_update_mode)
			if room.outlet.render_target_update_mode!=SubViewport.UPDATE_DISABLED or root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK:
				quit(1)
				return
			room.visible=false
			if room.outlet!=null or room.outlet_material.albedo_texture!=null:
				quit(1)
				return
			room.queue_free()
			print("VIEW ",label)
			continue
		cam.position=game.world.on_terrain(off+Vector3(row[0],0,row[1]))+Vector3.UP*1.75
		var aim:=off+Vector3(row[2],0,row[3])
		aim.y=cam.position.y-Vector2(row[0]-row[2],row[1]-row[3]).length()*.19
		if label in ["mill_east","mill_school"]:aim.y=off.y+17.
		if label=="radio_approach":aim.y=off.y+105.
		if label=="radio_post":aim.y=off.y+101.
		if label=="falls":aim.y=off.y+48.
		cam.look_at(aim)
		cam.reset_physics_interpolation()
		await _shoot()
		var pic:=root.get_texture().get_image()
		if pic.save_png(folder.path_join(label+".png"))!=OK:
			quit(1)
			return
		print("VIEW ",label," ",cam.position-off)
		if "--profile" in OS.get_cmdline_user_args():
			RenderingServer.render_loop_enabled=true
			for frame in 30:await RenderingServer.frame_post_draw
			var start:=Time.get_ticks_usec()
			for frame in 180:await RenderingServer.frame_post_draw
			print("PROFILE ",label," ms/frame ",(Time.get_ticks_usec()-start)/180000.,
				" triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				" draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			RenderingServer.render_loop_enabled=false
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
