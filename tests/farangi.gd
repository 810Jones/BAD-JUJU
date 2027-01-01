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
	if not game.has_meta("jones_lab"):quit(10);return
	story.lab.arrive(story.lab.WORKBENCH)
	game.run.hp=61
	game.run.items.scrap=2
	var before=game.run.medicine
	game._interact()
	if story._dialogue_kind!="workbench":quit(15);return
	story._craft()
	if game.run.medicine!=before+1 or game.run.items.scrap!=0:quit(16);return
	game._interact()
	story._rest()
	if game.run.hp!=game._max_hp() or game.cycle.running:quit(17);return
	for site in [Vector3(-1.15,.12,7.52),story.lab.SPECIMENS,story.lab.ARCHIVE]:
		story.lab.arrive(site)
		game._interact()
		if story._dialogue_kind.is_empty():quit(20);return
		story.choice_box.get_child(0).pressed.emit()
	if game.run.get("army_file",false):quit(21);return
	story.choice_box.get_child(0).pressed.emit()
	story.choice_box.get_child(1).pressed.emit()
	if not game.run.get("army_file",false):quit(22);return
	story._close_dialogue()
	story.lab.arrive(story.lab.ENTRY)
	game._interact()
	if game.has_meta("jones_lab"):quit(11);return
	game.player.position=game.world.on_terrain(R.EVAC)
	for wave in 4:
		await create_timer(3.2).timeout
		for z in game.zombies.duplicate():
			if not z.dead and z.get_meta("forest_wave",-1)==1:game._damage_zombie(z,999,z.position)
		if game.run.forest_story.chapter==2:break
	for site in [R.SUPPLY,R.MEDICAL,R.LAIR]:
		var previous_capacity:=Carry.capacity(game.run)
		if site!=R.LAIR:
			var room:=previous_capacity-Carry.weight(game.run)
			if room<0:quit(23);return
			Carry.add_item(game.run,"nails",room)
		game.player.position=game.world.on_terrain(site)
		print("CHECK action ",story._prompt()," ",game.run.forest_story.chapter)
		game._interact()
		await process_frame
		if site!=R.LAIR:
			var expected:=previous_capacity+(6 if site==R.SUPPLY else 4)
			if Carry.capacity(game.run)!=expected or Carry.weight(game.run)>expected:quit(24);return
			if Carry.capacity(Profile.read_with_backup(game.run_path).run)!=expected:quit(25);return
			print("PASS full pack at ",site," now ",Carry.weight(game.run),"/",expected)
	if story._dialogue_kind!="jones_departure":quit(2);return
	if game.run.forest_story.get("lift_parts",0)!=2: quit(6);return
	story._finish_jones_departure()
	if story.jones.visible or not game.run.forest_story.jones_departed:quit(26);return
	for i in 2:
		if i==0:
			if not game.has_meta("jones_lab"):quit(12);return
			story.lab.arrive(story.lab.LANDINGS[0])
			game._interact()
			if story._dialogue_kind!="decks":quit(13);return
			story._change_deck(2)
			game._interact()
			story._board()
		else:
			print("CHECK prompt ",story._prompt())
			game._interact()
		await create_timer(5).timeout
		if game.run.below != (i==1) or game.has_meta("forest_lock"):quit(7);return
		if i==0:
			var map_pos=game.player.position-PineForestBase.MAP_OFFSET
			if absf(map_pos.y-70)>1:quit(18);return
			for z in range(90,198,2):
				var path_sample=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(296,70,z))
				if PineForestBase.fallout(path_sample)>0:quit(23);return
			var scar=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(376,70,157))
			if PineForestBase.fallout(scar)<.99:quit(24);return
			var trail=PineForestBase.route(game.get_world_3d().navigation_map,game.player.position,game.world.get_spawn_point())
			if trail.is_empty() or trail[-1].distance_to(game.world.get_spawn_point())>2:quit(19);return
			# A route can reach the park on paper but cross under the plateau.
			var gap:=Land.place("Foggy Pass")
			var boards=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(182,13,340))
			for pair in [[game.player.position,boards],[boards,game.player.position]]:
				var path=PineForestBase.route(game.get_world_3d().navigation_map,pair[0],pair[1])
				var via_pass:=false
				for k in range(1,path.size()):
					if Geometry3D.get_closest_point_to_segment(gap,path[k-1],path[k]).distance_to(gap)<9.:via_pass=true
				if not via_pass or path[-1].distance_to(pair[1])>2.:
					push_error("The way off the heights should be Foggy Pass")
					quit(25)
					return
		print("CHECK lift ",game.run.below," ",game.player.position," ",game.has_meta("forest_lock"))
	if not game.has_meta("jones_lab"):quit(14);return
	story._change_deck(0)
	story.lab.arrive(story.lab.ENTRY)
	game._interact()
	game._save_run()
	if not game._load_run() or not game.run.get("lift_open",false) or not game.run.below:quit(8);return
	if not game.run.get("army_file",false) or game.player.position.distance_to(R.LAIR)>2:quit(9);return
	await process_frame
	if game.get_node("ForestStory").jones.visible:quit(27);return
	print("PASS Farangi missions, return trip and saved unlock")
	quit()
