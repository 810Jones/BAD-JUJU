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
	game.set_physics_process(false)
	game.set_process(false)
	# The headless display defaults to 64x64. Exercise the HUD at phone size.
	game.ui.root.size=Vector2(640,360)
	var crates:={}
	var target:LootMarker
	for m:LootMarker in get_nodes_in_group("loot"):
		if m.cache_name=="":continue
		var key:=LootTable.key(m.position)
		if crates.has(key):quit(3);return
		crates[key]=m.cache_name
		if m.tier=="rare" and m.cache_name=="The Broken Walls":target=m
	print("PARK ",crates.size()," distinct caches")
	for site in ["Wreck supplies","Supply convoy","Evacuation kit","Field hospital","Mirror Lake"]:
		if not crates.values().has(site):quit(12);return
	if target==null or crates.size()<15:quit(4);return
	var flow:LootFlow=game.loot
	flow._close_loot()
	game.player.position=target.position
	flow._update_loot()
	if game.ui.loot_note.text!=LootTable.CACHE_NOTES[target.cache_name]:quit(13);return
	if flow.open_loot!=target or target.contents[0].amount!=100:quit(5);return
	await process_frame
	await process_frame
	print("PANEL ",game.ui.loot_panel.get_global_rect()," root ",game.ui.root.size)
	if not game.ui.root.get_global_rect().encloses(game.ui.loot_panel.get_global_rect()):quit(6);return
	var balance:int=game.profile.coins
	flow._take_loot(0)
	if game.profile.coins!=balance+100:quit(7);return
	var rest:=target.contents.duplicate(true)
	if rest.back().item!="ring":quit(14);return
	game.ui.loot_close.emit()
	flow._update_loot()
	if flow.open_loot!=null:quit(8);return
	game._save_run()
	game.run.park_caches.clear()
	if not game._load_run():quit(15);return
	game.player.position=target.position
	flow._restore_loot_state()
	if target.contents!=rest:quit(9);return
	flow._update_loot()
	flow._take_all_loot()
	flow._restore_loot_state()
	if not target.contents.is_empty() or target.glow.visible:quit(10);return
	game.run.day+=LootMarker.REFILL_DAYS
	flow.loot_rng.seed=310
	var expected:=RandomNumberGenerator.new()
	expected.seed=310
	var refill:=LootTable.roll(target.search_tier,expected,{"pistol":game.run.pistol_owned,"melee":game.run.melee_owned},"forest",int(game.run.day))
	LootTable.provision_cache(refill,target.cache_name,false,true)
	flow._update_loot()
	if target.contents!=refill:quit(11);return
	# Two free units. The rare medicine wins over common food, cash is
	# weightless, and exactly two of five doses should fit.
	game.run.food=0
	game.run.medicine=0
	game.run.items={}
	game.run.ammo={}
	game.run.ammo_reserve=0
	game.run.guns=[]
	game.run.melee_owned=[]
	game.run.pistol_owned=false
	game.run.worn={}
	game.run.items.nails=Carry.LIMIT-Carry.weight(game.run)-2
	target.contents=[LootTable.find("food",1,"common"),LootTable.find("medicine",5,"rare"),LootTable.find("cash",17,"common")]
	var coins:int=game.profile.coins
	game.ui.loot_fit.emit()
	if game.profile.coins!=coins+17 or game.run.medicine!=2 or game.run.food!=0:quit(16);return
	if Carry.weight(game.run)!=Carry.LIMIT or target.contents.size()!=2 or target.contents.back().amount!=3:quit(17);return
	game.ui.loot_fit.emit()
	if game.profile.coins!=coins+17 or Carry.weight(game.run)!=Carry.LIMIT:quit(18);return
	print("PASS park loot discovery, saved partial collection, leave, refill and weight limits")
	quit()
