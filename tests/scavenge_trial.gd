extends SceneTree

func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	await create_timer(3).timeout
	var story=game.get_node("ForestStory")
	if story._dialogue_kind=="jones_intro":story._take_watch()
	# Test-only tree. Advance movement and camera alone, never survival,
	# story, spawns, pickups or the campaign clock.
	game.set_process(false)
	story.process_mode=Node.PROCESS_MODE_DISABLED
	game.loot._close_loot()
	game.run.below=false
	game.run.lift_open=true
	game._show_region(false)
	game.player.position=Land.place("Livadi")
	var spots:={}
	for m:LootMarker in get_nodes_in_group("loot"):
		m.remove_from_group("loot")
		if m.cache_name in ["Flower Meadow","Mirror Lake"]:spots[m.position]=m.cache_name
	if not spots.values().has("Mirror Lake") or not spots.values().has("Flower Meadow"):quit(31);return
	var coins:int=game.profile.coins
	var xp:int=game.profile.xp
	var pack:Dictionary=game.run.items.duplicate(true)
	game.ui.root.hide()
	var hint:=Label.new()
	root.add_child(hint)
	hint.position=Vector2(14,14)
	hint.add_theme_color_override("font_shadow_color",Color.BLACK)
	var elapsed:=0.
	var found:={}
	var limit:=2. if OS.get_cmdline_user_args().has("smoke") else 300.
	while elapsed<limit:
		await process_frame
		var dt:=minf(.1,game.get_process_delta_time())
		elapsed+=dt
		game.run.fire_cd=1.
		game._update_player(dt)
		game._frame_camera("play")
		game.camera.position=game.camera.position.lerp(game.cam_pos,minf(1.,dt*10.))
		game.camera.look_at(game.cam_look)
		for pos:Vector3 in spots:
			if game.player.position.distance_to(pos)<2.:found[spots[pos]]=true
		var cue:="Search the meadow for a cache"
		if found.has("Flower Meadow"):cue="Follow the trail to the lake and search its banks"
		if found.size()==2:cue="Find another way back to the meadow"
		hint.text="%ds   %s"%[ceili(limit-elapsed),cue]
	if coins!=game.profile.coins or xp!=game.profile.xp or pack!=game.run.items:quit(32);return
	print("PASS isolated search · sites found ",found.keys())
	quit()
