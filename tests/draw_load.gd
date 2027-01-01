extends SceneTree
# Prints how much the game draws at places along the story, on phone settings.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) xvfb-run -a godot --rendering-driver opengl3 --resolution 844x390 --path . --script res://tests/draw_load.gd -- --map-low

const SPOTS := {"camp":ForestStory.CAMP,"generator":ForestStory.GEN,"pack":ForestStory.PACK,"tower":ForestStory.REPAIR_AT,"helicopter":ForestStory.HELI,"school":ForestStory.SCHOOL+Vector3(0,0,-14)}
var game:Node
var worst := 0

func _initialize() -> void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	run.call_deferred()

func frames(n:int) -> void:
	for i in n: await process_frame

func sample(label:String) -> void:
	var out:=[]
	for i in 4:
		if game.mode=="play":
			game.player.rotation.y=i*PI/2
			game.cam_yaw=i*PI/2
		await frames(6)
		RenderingServer.force_draw()
		var prims:=int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		out.append("%dk/%d" % [prims/1000,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		worst=maxi(worst,prims)
		if game.mode!="play": break
	print("LOAD %-11s triangles/draws by direction: %s  textures %d MB" % [label,"  ".join(out),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1000000])

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	game.profile.settings.quality="low"
	game._apply_settings()
	await frames(20)
	await sample("menu")
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	await sample("ravine")
	var story=game.get_node("ForestStory")
	StoryState.give_watch(game.run)
	story._close_dialogue()
	game.run.lift_open=true
	game.run.below=false
	game.run.forest_story={"step":"campaign","chapter":6,"count":0,"jones_departed":true}
	game._show_region(false)
	game.run.hp=100
	for label in SPOTS:
		game.player.position=game._free_forest_point(SPOTS[label])
		await frames(10)
		await sample(label)
	print("LOAD worst %dk triangles" % (worst/1000))
	quit()
