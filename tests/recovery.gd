extends SceneTree
# Isolated campaign. Run through tools/check.sh.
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
	game.set_physics_process(false)
	game.set_process(false)
	game.debug_god=false
	game._clear_zombies()
	var home:Vector3=game.world.on_terrain(story.Ravine.WRECK)
	var wave:Zombie=game._spawn_at("walker",home)
	wave.set_meta("forest_wave",0)
	wave.hp=9
	wave.warn_attack(2.,.1)
	var stray:Zombie=game._spawn_at("runner",home)
	game.player.position=game.world.on_terrain(story.Ravine.SUPPLY)
	game.run.items.nails=7
	game.player.fall_speed=30.
	game.player.velocity=Vector3.DOWN*30.
	game.run.hp=0
	game._die("infected")
	if game.mode!="respawning":return fail("death sequence did not start")
	await create_timer(1.7).timeout
	if game.mode!="play" or game.run.hp<=0:return fail("death sequence did not finish")
	if game.ui.play_hud.vitals.recovery_seconds!=12:return fail("protection countdown absent")
	if game.player.position.distance_to(home)>1 or game.player.fall_speed!=0 or game.player.velocity!=Vector3.ZERO:return fail("unsafe landing")
	if game.zombies.has(stray) or not game.zombies.has(wave) or wave.hp!=9 or wave.windup_t>0 or wave.attack_ring.visible:return fail("wave state")
	if wave.position.distance_to(home)<10:return fail("crowded checkpoint")
	var bag:Vector3=game.bag_node.position
	var health:float=game.run.hp
	var fresh:Zombie=game._spawn_at("runner",home+Vector3.RIGHT*3)
	fresh.set_meta("forest_wave",0)
	fresh.warn_attack(2.,.1)
	for i in 60:
		game._update_zombies(1./60.)
		game._update_run_props(1./60.)
	if fresh.windup_t>0 or fresh.position.distance_to(home)<2.5:return fail("fresh wave blocked recovery")
	game._damage_zombie(wave,999,wave.position)
	if int(game.run.forest_story.count)!=1:return fail("relocated enemy did not count for the mission")
	game._hurt(40)
	game._spit_land()
	game.player.position=PineForestBase.MAP_OFFSET+Vector3(376,80,157)
	if PineForestBase.fallout(game.player.position)<.9:return fail("radiation fixture")
	game._update_survival(1.)
	if game.run.hp<health:return fail("damage during recovery")
	game.player.position=home
	game._save_run()
	game.respawn_grace=0.
	if not game._load_run() or absf(game.respawn_grace-11.)>.1:return fail("grace lost on reload")
	game._respawn("infected")
	if game.bag_node.position.distance_to(bag)>.1:return fail("empty death moved old gear")
	game.player.position=bag
	game._update_run_props(.1)
	if not game.run.bag.is_empty() or game.run.items.get("nails",0)!=7:return fail("gear not recovered")
	game._update_run_props(13.)
	game._update_hud()
	if game.protected_from_damage() or game.ui.play_hud.vitals.recovery_seconds!=0:return fail("stale recovery protection")
	health=game.run.hp
	game._hurt(5)
	if game.run.hp>=health:return fail("grace never expired")
	game.player.position=PineForestBase.MAP_OFFSET+Vector3(376,80,157)
	health=game.run.hp
	game._update_survival(1.)
	if game.run.hp>=health:return fail("radiation never resumed")
	game.player.position=home
	DeathBag.pack(game.run)
	game._respawn("infected")
	if not game.run.bag.is_empty() or is_instance_valid(game.bag_node):return fail("empty gear marker")
	print("PASS safe checkpoint, mission actors, recovery window, radiation, save and gear")
	quit()
