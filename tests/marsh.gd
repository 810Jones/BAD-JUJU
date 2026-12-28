extends SceneTree
# Plays everything after the school on foot: real movement keys, the real prompts and
# dialogue buttons. Only the ten forest chapters and the damage dealt are simulated.
var game
var failed := false
func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	test.call_deferred()

func fail(why:String) -> bool:
	if failed: return false
	failed=true
	print("FAIL ",why," at ",Marsh.plan(game.player.position)," y ",game.player.position.y)
	quit(1)
	return false

func key(code:Key,down:bool) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)

func fight() -> void:
	for z in game.zombies.duplicate():
		if not z.dead and z.position.distance_to(game.player.position)<9: game._damage_zombie(z,999,z.position)

func walk(to:Vector3,near:float) -> bool:
	var nav:RID = game.get_world_3d().navigation_map
	key(KEY_W,true)
	var path := PackedVector3Array()
	var i := 0
	var stuck := 0
	var last:Vector3 = game.player.position
	for frame in 9000:
		var at:Vector3 = game.player.position
		if Vector2(at.x-to.x,at.z-to.z).length()<near:
			key(KEY_W,false)
			for k in 8: await physics_frame
			return true
		if frame%90==0:
			path=PineForestBase.route(nav,at,to)
			i=1
			if path.size()<2: break
			stuck=stuck+1 if at.distance_to(last)<.6 else 0
			last=at
			if stuck>5: break
		while i<path.size()-1 and Vector2(path[i].x-at.x,path[i].z-at.z).length()<.6: i+=1
		var d := path[mini(i,path.size()-1)]-at
		game.cam_yaw=atan2(-d.x,-d.z)
		fight()
		game.run.hp=game._max_hp()
		if game.player.in_dead_zone: return fail("radiation in the marsh")
		await physics_frame
	key(KEY_W,false)
	print("BLOCKED path end ",Marsh.plan(path[-1]) if path.size() else "none"," goal ",Marsh.plan(to))
	return false

func choose(step:int) -> bool:
	var guide=game.get_node("MarshStory")
	if game._interact_text()!=guide.prompt() or guide.prompt()=="": return false
	game._interact()
	if not guide.story.card.visible or not game.has_meta("forest_lock"): return false
	guide.story.choice_box.get_child(guide.story.choice_box.get_child_count()-1 if step==6 else 0).pressed.emit()
	await process_frame
	return int(game.run.marsh.step)==step+1 and not game.has_meta("forest_lock") and game.ui.visible

func test():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	while game.mode!="play" or not game.has_node("ForestStory"): await process_frame
	await create_timer(1).timeout
	if Marsh.opened or game.world.has_node("Marsh"): return fail("marsh open on a new run")
	game.get_node("ForestStory")._take_watch()
	var st := ForestStory.ensure(game.run)
	st.merge({"chapter":10,"step":"complete","jones_departed":true,"tutorial_stage":7,"lusth_rescued":true},true)
	game.run.lift_open=true
	game.run.below=false
	game._show_region(false)
	game.player.position=game._free_forest_point(Marsh.spot(Vector2(-70,-14)))
	key(KEY_W,true)
	for i in 360:
		game.cam_yaw=PI
		await physics_frame
	key(KEY_W,false)
	if game.player.position.z>44.6: return fail("walked south before the school was finished")
	game.on_school_passed()
	var marsh=game.world.get_node("Marsh")
	for i in 3000:
		if marsh.nav_ready: break
		await process_frame
	# The navigation map picks up a finished bake some frames later.
	var probe := Marsh.spot(Vector2(-78,10))
	for i in 600:
		if NavigationServer3D.map_get_closest_point(game.get_world_3d().navigation_map,probe).distance_to(probe)<2: break
		await physics_frame
	var guide=game.get_node("MarshStory")
	# The trail must never turn back at the park edge.
	for x in range(-90,-30,12):
		for y in [-1.8,-.5,.5,1.8]:
			var trail := PineForestBase.route(game.get_world_3d().navigation_map,game.world.on_terrain(Marsh.spot(Vector2(x,y))),guide.goal())
			if trail.size()<2 or trail[0].z<Marsh.spot(Vector2(x,y)).z-.7: return fail("trail turned back at the park edge from %s to %s" % [Vector2(x,y),Marsh.plan(trail[0]) if trail.size() else "nowhere"])
	for step in 7:
		print("STEP ",step," ",MarshStory.TITLES[step]," from ",Marsh.plan(game.player.position))
		if not await walk(guide.goal(),2.4 if step!=1 else 5.0): return fail("could not walk to step %d" % step)
		if step==1:
			# Let the drowned reach the boards and land a hit before fighting back.
			game.respawn_grace=0
			for i in 1500:
				if game.run.hp<game._max_hp()-3: break
				await physics_frame
			if game.run.hp>=game._max_hp()-3: return fail("nothing reached the player on the boards")
		if step in [1,5]:
			for i in 6000:
				fight()
				for z in game.zombies:
					if not z.dead and z.position.distance_to(game.player.position)>70 and z.get_meta("forest_wave",-1)==20: return fail("wave spawned out of reach")
				if int(game.run.marsh.step)>step: break
				game.run.hp=game._max_hp()
				await physics_frame
			if int(game.run.marsh.step)<=step: return fail("wave never finished")
		elif not await choose(step): return fail("dialogue for step %d" % step)
		if step==2:
			# Reload on the boards, then fall and wake at the shore.
			var at:Vector3 = game.player.position
			game._save_run()
			if not game._load_run() or int(game.run.marsh.step)!=3: return fail("progress lost on reload")
			for i in 20: await physics_frame
			guide=game.get_node("MarshStory")
			if Vector2(at.x-game.player.position.x,at.z-game.player.position.z).length()>1 or absf(at.y-game.player.position.y)>.4: return fail("reload moved the player from %s to %s" % [Marsh.plan(at),Marsh.plan(game.player.position)])
			game._respawn("night")
			if Marsh.plan(game.player.position).distance_to(Marsh.CAMP)>5: return fail("respawn point")
			for i in 20: await physics_frame
	if not guide.done() or not guide.mara.visible: return fail("ending")
	# Wander into the far edges. The player must stay on the ground.
	for corner in [Vector2(-96,190),Vector2(-5,188),Vector2(-60,-1)]:
		game.player.position=game.world.on_terrain(Marsh.spot(corner))
		key(KEY_W,true)
		for i in 240:
			game.cam_yaw=[0.0,PI/2,PI,-PI/2][i/60]
			await physics_frame
			if not PineForestBase.contains(game.player.position) or absf(game.player.position.y-game.world.on_terrain(game.player.position,0).y)>1.5: return fail("left the ground")
		key(KEY_W,false)
	if not await walk(game.world.on_terrain(Marsh.spot(Vector2(-70,-14))),2): return fail("could not walk back to the school")
	game._save_run()
	print("PASS marsh, seven steps, reload, respawn and the walk back to the school")
	quit()
	return true
