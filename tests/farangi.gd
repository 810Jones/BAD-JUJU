extends SceneTree
func _initialize():
	# This test starts a campaign and writes a save. Require isolated Linux storage.
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	test.call_deferred()
func test():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	await create_timer(3).timeout
	var story=game.get_node("ForestStory")
	print("CHECK ",story._dialogue_kind,game.player.position,story.jones.position,story.card.visible)
	if story._dialogue_kind!="jones_intro" or not story.card.visible: quit(3);return
	story.choice_box.get_child(1).pressed.emit()
	await create_timer(2).timeout
	if game.run.hp < 99 or game.player.in_dead_zone: quit(4);return
	if game.run.get("lift_open",false): quit(5);return
	for z in game.zombies.duplicate():
		if z.has_meta("forest_wave"): game._damage_zombie(z,999,z.position)
	var R=story.Ravine
	print("CHECK rendezvous ",game.run.forest_story.get("rendezvous")," pos ",game.player.position)
	game.player.position=game.world.on_terrain(R.LAIR)
	print("CHECK lair ",story._prompt())
	game._interact()
	if story._dialogue_kind!="jones_evac":quit(2);return
	story._accept_evac()
	game.player.position=game.world.on_terrain(R.EVAC)
	for wave in 4:
		await create_timer(3.2).timeout
		for z in game.zombies.duplicate():
			if not z.dead and z.get_meta("forest_wave",-1)==1:game._damage_zombie(z,999,z.position)
		if game.run.forest_story.chapter==2:break
	for site in [R.SUPPLY,R.MEDICAL,R.LAIR]:
		game.player.position=game.world.on_terrain(site)
		print("CHECK action ",story._prompt()," ",game.run.forest_story.chapter)
		game._interact()
		await process_frame
	if story._dialogue_kind!="jones_departure":quit(2);return
	if game.run.forest_story.get("lift_parts",0)!=2: quit(6);return
	story._finish_jones_departure()
	for i in 2:
		print("CHECK prompt ",story._prompt())
		game._interact()
		await create_timer(2).timeout
		if game.run.below != (i==1) or game.has_meta("forest_lock"):quit(7);return
		print("CHECK lift ",game.run.below," ",game.player.position," ",game.has_meta("forest_lock"))
	game._save_run()
	if not game._load_run() or not game.run.get("lift_open",false) or not game.run.below:quit(8);return
	if game.player.position.distance_to(R.LAIR)>2:quit(9);return
	print("PASS Farangi missions, return trip and saved unlock")
	quit()
