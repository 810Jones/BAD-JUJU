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
	var clues:={
		"Flower Meadow":"Search among the flowers near the rocks.",
		"Mirror Lake":"Head east. Check the covered pier on the west bank.",
		"Road's End":"Go north around the lake. Search the abandoned vehicles.",
		"Ranger Station":"Follow the road west to the ranger cabin.",
		"The Broken Walls":"Look southwest for a break in the old stone walls.",
		"Old Logging Camp":"Keep southwest. Look for the log piles."
	}
	var spots:={}
	for m:LootMarker in get_nodes_in_group("loot"):
		m.remove_from_group("loot")
		if clues.has(m.cache_name):spots[m.position]=m.cache_name
	for label in clues:
		if not spots.values().has(label):quit(31);return
	var coins:int=game.profile.coins
	var xp:int=game.profile.xp
	var pack:Dictionary=game.run.items.duplicate(true)
	game.ui.root.hide()
	var hint:=Label.new()
	root.add_child(hint)
	hint.position=Vector2(14,14)
	hint.add_theme_color_override("font_shadow_color",Color.BLACK)
	var automated:=OS.get_cmdline_user_args().has("walk")
	var route:=PackedVector3Array()
	var leg:=0
	var waypoint:=0
	var on_step:=0.
	var stops:=[]
	for site in clues:stops.append(spots.find_key(site))
	stops.append(Land.place("Livadi"))
	var elapsed:=0.
	var found:={}
	var limit:=2. if OS.get_cmdline_user_args().has("smoke") else 300.
	while elapsed<limit:
		await process_frame
		var dt:=minf(.1,game.get_process_delta_time())
		elapsed+=dt
		if automated and leg<stops.size():
			if int(elapsed*60)%1800==0:print("Walking ",leg," at ",game.player.position," goal ",stops[leg])
			var at:Vector3=game.player.position
			var end:Vector3=stops[leg]
			if at.distance_to(end)<1.85:
				leg+=1
				route.clear()
				print("Walked to stop ",leg," at ",elapsed)
			else:
				if route.is_empty():
					route=PineForestBase.route(game.get_world_3d().navigation_map,at,game.world.on_terrain(end))
					waypoint=1
				while waypoint<route.size() and at.distance_to(route[waypoint])<.8:
					waypoint+=1
					on_step=0.
				var aim:Vector3=route[waypoint] if waypoint<route.size() else end
				var toward:Vector2=Vector2(aim.x-at.x,aim.z-at.z).normalized()
				on_step+=dt
				if on_step>3.:
					route.clear()
					on_step=0.
				elif on_step>2.:toward=toward.rotated(1.15)
				var forward:Vector3=-game.camera.global_basis.z
				var heading:=Vector2(forward.x,forward.z).normalized()
				game.debug_walk=Vector2(toward.dot(Vector2(-heading.y,heading.x)),-toward.dot(heading))
				game.debug_walk_t=dt
		game.run.fire_cd=1.
		game._update_player(dt)
		game._frame_camera("play")
		var follow:=1. if game.cam_look.distance_squared_to(game.cam_target)>100. else minf(1.,dt*10.)
		game.camera.position=game.camera.position.lerp(game.cam_pos,follow)
		game.cam_look=game.cam_look.lerp(game.cam_target,follow)
		game.camera.look_at(game.cam_look)
		for pos:Vector3 in spots:
			if game.player.position.distance_to(pos)<2.:found[spots[pos]]=true
		var cue:="Return to the meadow by a new path."
		for site in clues:
			if not found.has(site):
				cue=clues[site]
				break
		hint.text="%ds   %s"%[ceili(limit-elapsed),cue]
	if automated and (leg!=stops.size() or found.size()!=clues.size()):
		print("FAIL isolated walk stopped on leg ",leg," at ",game.player.position," toward ",stops)
		quit(33)
		return
	if coins!=game.profile.coins or xp!=game.profile.xp or pack!=game.run.items:quit(32);return
	print("PASS isolated search · sites found ",found.keys())
	quit()
