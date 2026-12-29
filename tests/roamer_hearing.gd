extends SceneTree
# Run via tools/check.sh with isolated storage.
func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func fail(reason:String)->void:
	print("FAIL ",reason)
	quit(1)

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
	story.choice_box.get_child(1).pressed.emit()
	await create_timer(2).timeout
	game.set_process(false)
	game.set_physics_process(false)
	game._clear_zombies()
	game._spawn_roamers()
	if not game.zombies.is_empty():return fail("roamers spawned below the lift")
	game.run.below=false
	game.run.lift_open=true
	game._show_region(false)
	var nav:RID=game.get_world_3d().navigation_map
	var source:=NavigationServer3D.map_get_closest_point(nav,Land.place("Livadi"))
	game.player.position=source
	game.debug_bot_days=1
	game.debug_seed=42
	game._spawn_roamers()
	if game.zombies.size()!=20:return fail("park population")
	for actor in game.zombies:
		if actor.position.distance_to(source)<25. or Minimap.cache_below(actor.position):return fail("unsafe spawn")
	var patrols:=0
	for actor:Zombie in game.zombies:
		if not actor.has_meta("patrol"):continue
		patrols+=1
		var index:int=actor.get_meta("patrol_next")
		actor.position=actor.get_meta("patrol")[index]
		Roamers.tick(actor,.01,source,nav,25.)
		if actor.get_meta("patrol_next")==index:return fail("patrol stalled")
		actor.set_meta("wait",0.)
		var origin:=actor.position
		for frame in 60:Roamers.tick(actor,1./60.,source,nav,25.)
		if actor.position.distance_to(origin)<.25:return fail("patrol did not leave its stop")
	if patrols<3:return fail("no patrol circuit")
	print("PATROL ",patrols)
	game._clear_zombies()
	var listener:Zombie=game._spawn_at("walker",source+Vector3.RIGHT*18)
	listener.set_meta("roam",true)
	listener.set_meta("home",listener.position)
	var other:Zombie=game._spawn_at("runner",source+Vector3.RIGHT*45)
	other.set_meta("roam",true)
	var wave:Zombie=game._spawn_at("walker",source+Vector3.RIGHT*10)
	wave.set_meta("forest_wave",3)
	game.run.weapon="pistol"
	game.run.pistol_owned=true
	game.run.gun="pistol"
	game.run.ammo_clip=0
	game.run.ammo_reserve=0
	game.run.fire_cd=0.
	game.run.reloading=0.
	game._fire_at(null,source+Vector3.FORWARD*10)
	if listener.has_meta("heard"):return fail("dry fire attracted infected")
	game.run.ammo_clip=3
	game._fire_at(null,source+Vector3.FORWARD*10)
	if game.run.ammo_clip!=2 or listener.get_meta("heard",Vector3.INF)!=source:return fail("missed shot unheard")
	if other.has_meta("heard") or wave.has_meta("heard"):return fail("out of radius or scripted enemy diverted")
	game._update_hud()
	if game.ui.minimap.searching.count(1)!=1:return fail("watch did not identify the listener")
	game.player.position=source+Vector3.BACK*25
	var start:=listener.position
	for frame in 90:
		if Roamers.tick(listener,1./60.,game.player.position,nav,25.)!="investigate":return fail("search cut short")
	if listener.position.distance_to(start)<.5 or listener.get_meta("heard")!=source:return fail("failed to approach last heard location")
	Roamers.tick(listener,30.,game.player.position,nav,25.)
	if listener.has_meta("heard") or listener.has_meta("nest"):return fail("search never ended")
	game._update_hud()
	if game.ui.minimap.searching.count(1)!=0:return fail("stale search marker")
	listener.position=source+Vector3.RIGHT*5
	if Roamers.tick(listener,.01,source,nav,25.,true)!="wander":return fail("crouched player exposed")
	var blocker:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1,3,3)
	blocker.add_child(shape)
	game.add_child(blocker)
	blocker.position=source+Vector3(2.5,1,0)
	await physics_frame
	await physics_frame
	if Roamers.tick(listener,.01,source,nav,25.)!="wander":return fail("saw through wall")
	blocker.collision_layer=0
	await physics_frame
	await physics_frame
	if Roamers.tick(listener,.01,source,nav,25.)!="notice":return fail("standing player ignored")
	if Roamers.tick(listener,.01,source,nav,25.)!="chase":return fail("no chase")
	if Roamers.hear(listener,source,52.):return fail("chaser distracted")
	blocker.collision_layer=1
	await physics_frame
	await physics_frame
	if Roamers.tick(listener,.25,source+Vector3.FORWARD,nav,25.)!="investigate":return fail("chased through wall")
	if listener.get_meta("heard",Vector3.INF)!=source:return fail("tracked hidden player")
	blocker.queue_free()
	if not Roamers.hear(other,source,Roamers.SHOTGUN_RANGE):return fail("shotgun range")
	Roamers.forget(other)
	if Roamers.hear(other,other.position+Vector3.UP*12,65.):return fail("heard through another floor")
	if not Roamers.hear(other,other.position+Vector3.RIGHT*11,Roamers.SPRINT_RANGE):return fail("sprint unheard")
	print("PASS park spawn safety, dry fire, gunshot, investigation, escape, stealth and pursuit")
	quit()
