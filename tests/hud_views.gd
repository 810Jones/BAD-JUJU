extends SceneTree
# Pictures of the play screen in the real game, at desktop, phone-sideways and phone-upright size.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) xvfb-run -s "-screen 0 2600x2600x24" godot --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/hud_views.gd -- OUT_DIR [state ...]
const SIZES := {
	"desktop":[Vector2i(1280,720),1.0,false],
	"phone":[Vector2i(844,390),2.0,true],
	"upright":[Vector2i(390,844),2.0,true],
}
const STATES := ["tutorial","walk","fight","more","prompt","night","lab","difficulty"]
var game:Node
var out:=""
var problems:=0

func _initialize() -> void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	shoot.call_deferred()

func shoot() -> void:
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	var only:=args.slice(1)
	# Draws only when a picture is due. Needs --fixed-fps, or the game clock crawls without a GPU.
	RenderingServer.render_loop_enabled=false
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	# Outside a browser the title picture comes back over the game until about six seconds in.
	await create_timer(7.0).timeout
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	# Our own window sizes stand in for the device's.
	var fit:=root.get_node("PhoneScale")
	if root.size_changed.is_connected(fit._apply): root.size_changed.disconnect(fit._apply)
	for state in STATES:
		if only.size()>0 and not state in only: continue
		await _state(state)
		for label in SIZES:
			if state=="more" and label=="desktop": continue
			var row:Array=SIZES[label]
			game.profile.settings.left_handed=state=="prompt" and label=="phone"
			game.profile.settings.input_mode="touch" if row[2] else "kbm"
			root.size=Vector2i(Vector2(row[0])*row[1])
			root.content_scale_size=row[0]
			game.ui.apply_options(game.profile.settings)
			if state!="difficulty": game.ui.show_screen("play")
			game.ui.set("more_open",state=="more")
			for i in 70:
				_hold(state)
				await process_frame
			RenderingServer.render_loop_enabled=true
			for i in 2: await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled=false
			root.get_texture().get_image().save_png(out.path_join("%s-%s.png" % [state,label]))
			print("HUD ",state," ",label," prompt=",game._interact_text())
	quit(1 if problems else 0)

func _state(state:String) -> void:
	var run:Dictionary=game.run
	var story=game.get_node("ForestStory")
	StoryState.give_watch(run)
	story._close_dialogue()
	run.lift_open=true
	run.below=false
	run.forest_story={"step":"campaign","chapter":0 if state=="tutorial" else 4,"count":0,"jones_departed":true,"tutorial_stage":0 if state=="tutorial" else 7}
	game._show_region(false)
	game.player.position=game._free_forest_point(ForestStory.GEN)
	run.food=3
	run.medicine=2
	if state=="prompt":
		run.radio_found=true
		run.forest_story.food_truck_known=true
		game.player.position=game._free_forest_point(ForestStory.FOOD_TRUCK+Vector3(0,0,4))
		game.ui.play_hud.set_notice("test","Tonight: a horde from the north",PlayHud.WARN)
	if state=="night": game.cycle.start_night()
	if state=="lab":
		game.cycle.start_day()
		story.lab.enter()
	if state=="difficulty":
		story.lab.leave()
		game._enter_menu()
		game._push_into_forest()
		await create_timer(2.5).timeout
	if state=="fight":
		run.hunger=42
		run.pistol_owned=true
		run.weapon="pistol"
		run.ammo_clip=0
		run.ammo_reserve=36
		run.molotovs=2

func _hold(state:String) -> void:
	if state=="difficulty": return
	game.run.hp=24.0 if state=="fight" else 88.0
	game._update_hud()
	if state=="prompt": game.ui.toast("Picked up 2 wood and 1 scrap")
