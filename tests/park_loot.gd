extends SceneTree

func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check()->void:
	var render:=OS.get_cmdline_user_args().has("views")
	if render:RenderingServer.render_loop_enabled=false
	var loaded:={"food":0,"medicine":0,"ammo_reserve":20,"items":{"nails":29},"melee_owned":[],"pistol_owned":false}
	for level in [2,4,6]:
		if Carry.weight(loaded)!=Carry.capacity(loaded):quit(72);return
		if LevelRewards.grant(loaded,level).is_empty():quit(73);return
		if Carry.weight(loaded)!=Carry.capacity(loaded):quit(74);return
		var prior:=loaded.duplicate(true)
		if not LevelRewards.grant(loaded,level+1).is_empty() or loaded!=prior:quit(75);return
		if LevelRewards.payload(level+1,{}).rewards.size()!=1:quit(76);return
	print("PASS level rewards fit a full pack once per band")
	var pack:={}
	if Carry.capacity(pack)!=30 or Carry.discover(pack,""):quit(37);return
	for i in range(1,17):
		if Carry.discover(pack,str(i))!=(i in [1,3,6,10,15]):quit(38);return
		if Carry.discover(pack,str(i)):quit(39);return
	if Carry.capacity(pack)!=60 or Carry.speed_factor(60,Carry.capacity(pack))!=1.0 or Carry.speed_factor(61,Carry.capacity(pack))>=1.0:quit(40);return
	for old in [0,1,2,6,7]:
		var saved:={"forest_story":{"tutorial_stage":old}}
		var expected_stage:int=old if old<2 else old+2
		for repeat in 2:
			if ForestStory.ensure(saved).tutorial_stage!=expected_stage:quit(27);return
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
	if not game.ui.visible or story.card.visible:quit(81);return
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
	var markers:=get_nodes_in_group("loot")
	for source in LootTable.CACHE_LEADS:
		var origins:=markers.filter(func(m):return m.cache_name==source)
		if origins.is_empty():print("Missing origin ",source);quit(69);return
		var origin:LootMarker=origins[0]
		var before:=origin.searched_day
		origin.searched_day=1
		var matches:=flow._cache_leads(markers)
		origin.searched_day=before
		if matches.size()!=1 or matches[0].cache_name!=LootTable.CACHE_LEADS[source]:
			print("Missing destination ",source," -> ",LootTable.CACHE_LEADS[source]," actual ",crates.values())
			quit(70);return
	print("PASS all ",LootTable.CACHE_LEADS.size()," supply clues resolve on the loaded map")
	flow._close_loot()
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	if not flow.journal_open or not flow.journal_entries.is_empty():quit(19);return
	game.ui.cache_toggle_btn.pressed.emit()
	if not flow.bag_open or flow.journal_open:quit(20);return
	game.ui.loot_close.emit()
	game._show_region(false)
	game.player.position=target.position
	flow._update_loot()
	var key:=LootTable.key(target.position)
	var discovered:Dictionary=Profile.read_with_backup(game.run_path)
	if Carry.capacity(discovered.run)!=36:quit(41);return
	var first_roll:=target.contents.duplicate(true)
	target.restore_cache(discovered.get("run",{}))
	if target.contents!=first_roll:quit(28);return
	if game.ui.loot_note.text!=LootTable.CACHE_NOTES[target.cache_name]:quit(13);return
	if flow.open_loot!=target or target.contents[0].amount!=600:quit(5);return
	await process_frame
	await process_frame
	print("PANEL ",game.ui.loot_panel.get_global_rect()," root ",game.ui.root.size)
	if not game.ui.root.get_global_rect().encloses(game.ui.loot_panel.get_global_rect()):quit(6);return
	var balance:int=game.profile.coins
	flow._take_loot(0)
	if game.profile.coins!=balance+600:quit(7);return
	var rest:=target.contents.duplicate(true)
	var partial:Dictionary=Profile.read_with_backup(game.run_path)
	target.restore_cache(partial.run)
	if target.contents!=rest or int(Profile.read_with_backup(game.profile.path).coins)!=balance+600:quit(29);return
	if rest.back().item!="ring":quit(14);return
	game.ui.loot_close.emit()
	flow._update_loot()
	if flow.open_loot!=null:quit(8);return
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	await process_frame
	await process_frame
	if flow.journal_entries.size()!=2 or flow.journal_entries[0]!=target:quit(21);return
	var lead:LootMarker=flow.journal_entries[1]
	if lead.cache_name!="Temple of Seven Rings" or lead.searched_day>=0:quit(66);return
	game.ui.loot_rows.get_child(1).pressed.emit()
	if game.ui.minimap.supply_target!=lead.position or not game._load_run():quit(67);return
	flow._restore_loot_state()
	if game.ui.minimap.supply_target!=lead.position or game.run.supply_sites.has(lead.cache_name):quit(68);return
	var second:=LootMarker.new()
	second.cache_name=lead.cache_name
	second.position=target.position+Vector3.RIGHT
	second.searched_day=game.run.day
	var with_second:=markers.duplicate()
	with_second.append(second)
	var kept:=flow._cache_leads(with_second)
	second.free()
	if not kept.has(lead):quit(71);return
	# The test starts with a ravine save but exercises upper park controls.
	game._show_region(false)
	game.player.position=target.position
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	await process_frame
	print("PASS clue leads to temple and survives reload without discovery credit")
	if not game.ui.root.get_global_rect().encloses(game.ui.loot_panel.get_global_rect()):quit(22);return
	game.ui.loot_rows.get_child(0).pressed.emit()
	if game.ui.minimap.supply_target!=target.position or flow.bag_open:quit(23);return
	var watch:Minimap=game.ui.minimap
	watch.player_pos=game.world.on_terrain(Land.place("Rope Bridge"))
	var nav:RID=game.get_world_3d().navigation_map
	watch.update_supply_route(nav)
	if watch.supply_route.size()<2 or watch.supply_route[-1].distance_to(target.position)>2.5:quit(26);return
	print("ROUTE ",watch.supply_route.size()," points from the bridge to the ruins")
	watch.queue_redraw()
	await process_frame
	game.ui.minimap.supply_target=Vector3.INF
	game.run.erase("supply_pin")
	game.run.park_caches.clear()
	if not game._load_run():quit(15);return
	game.player.position=target.position
	flow._restore_loot_state()
	if game.ui.minimap.supply_target!=target.position:quit(24);return
	if target.contents!=rest:quit(9);return
	game.run.erase("supply_sites")
	flow._restore_loot_state()
	if Carry.capacity(game.run)!=36:quit(42);return
	flow._update_loot()
	flow._take_all_loot()
	var empty:Dictionary=Profile.read_with_backup(game.run_path)
	if empty.run.park_caches.has(key) or empty.run.has("supply_pin"):quit(30);return
	if game.ui.minimap.supply_target!=Vector3.INF or game.run.has("supply_pin"):quit(25);return
	flow._restore_loot_state()
	if not target.contents.is_empty() or target.glow.visible:quit(10);return
	game.ui.bag_pressed.emit()
	if not game.ui.storage_btn.visible or not game.ui.cache_toggle_btn.visible:quit(57);return
	game.ui.storage_btn.pressed.emit()
	if flow.open_loot!=target or not flow.storage_open:quit(58);return
	game.ui.loot_close.emit()
	flow._restore_loot_state()
	game.run.day+=LootMarker.REFILL_DAYS
	flow.loot_rng.seed=310
	var expected:=RandomNumberGenerator.new()
	expected.seed=310
	var refill:=LootTable.roll(target.search_tier,expected,{"pistol":game.run.pistol_owned,"melee":game.run.melee_owned},"forest",int(game.run.day))
	LootTable.provision_cache(refill,target.cache_name,false,true)
	flow._update_loot()
	if target.contents!=refill:quit(11);return
	if Carry.capacity(game.run)!=36:quit(43);return
	print("PASS pack milestones, save migration, repeat searches and refill")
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
	game.run.items.nails=Carry.capacity(game.run)-Carry.weight(game.run)-2
	target.contents=[LootTable.find("food",1,"common"),LootTable.find("medicine",5,"rare"),LootTable.find("cash",17,"common")]
	var coins:int=game.profile.coins
	var inventory:Dictionary=game.run.duplicate(true)
	flow._show_loot()
	if inventory!=game.run or game.profile.coins!=coins:quit(77);return
	var fit_hint:=game.ui.loot_fit_btn.get_meta("sub") as Label
	if fit_hint.text!="Pack 36/36 · +$17" or not game.ui.loot_weight.text.contains("slows"):quit(78);return
	await process_frame
	await process_frame
	if not game.ui.root.get_global_rect().encloses(game.ui.loot_panel.get_global_rect()):quit(79);return
	if render:
		RenderingServer.render_loop_enabled=true
		for frame in 4:await RenderingServer.frame_post_draw
		if not game.ui.loot_fit_btn.is_visible_in_tree() or story.card.visible:quit(82);return
		var toast:Label=game.ui.play_hud.toast
		if toast.visible and toast.get_global_rect().intersects(game.ui.loot_panel.get_global_rect()):quit(83);return
		print("VIEWS ",OS.get_user_data_dir())
		root.get_texture().get_image().save_png("user://pickup.png")
		RenderingServer.render_loop_enabled=false
	game.ui.loot_fit.emit()
	if not game.ui.loot_fit_btn.disabled or not fit_hint.text.contains("Store"):quit(80);return
	print("PASS pickup forecast, overload warning and full pack guidance")
	if game.profile.coins!=coins+17 or game.run.medicine!=2 or game.run.food!=0:quit(16);return
	if Carry.weight(game.run)!=Carry.capacity(game.run) or target.contents.size()!=2 or target.contents.back().amount!=3:quit(17);return
	game.ui.loot_fit.emit()
	if game.profile.coins!=coins+17 or Carry.weight(game.run)!=Carry.capacity(game.run):quit(18);return
	if not game._load_run():quit(31);return
	flow._restore_loot_state()
	if game.run.medicine!=2 or target.contents.size()!=2 or target.contents.back().amount!=3:quit(32);return
	# Closing a nearby drop must not reactivate a partially looted crate.
	game.player.position=target.position
	flow._update_loot()
	if flow.open_loot!=target:quit(33);return
	var pile:=LootMarker.new()
	pile.tier="pile"
	pile.position=target.position+Vector3.RIGHT*0.3
	pile.contents=[LootTable.find("food",1,"common")]
	game.add_child(pile)
	game.ui.loot_leave_btn.pressed.emit()
	flow._update_loot()
	if flow.open_loot!=pile:quit(34);return
	game.ui.loot_leave_btn.pressed.emit()
	for i in 10:
		flow._update_loot()
		if flow.open_loot!=null:quit(35);return
	pile.queue_free()
	await process_frame
	game.player.position=target.position+Vector3.RIGHT*3.
	flow._update_loot()
	game.player.position=target.position
	flow._update_loot()
	if flow.open_loot!=null or flow._nearby_cache()!=target:quit(61);return
	game.ui.bag_pressed.emit()
	if not game.ui.storage_btn.visible:quit(63);return
	game.ui.storage_btn.pressed.emit()
	if flow.open_loot!=target or not flow.storage_open:quit(64);return
	game.ui.storage_btn.pressed.emit()
	if flow.open_loot!=target or flow.storage_open:quit(65);return
	game.ui.loot_close.emit()
	# Making room and returning lets the player resume immediately.
	game.run.items.nails-=1
	game.player.position=target.position+Vector3.RIGHT*3.
	flow._update_loot()
	game.player.position=target.position
	flow._update_loot()
	if flow.open_loot!=target:quit(36);return
	game.run.items.nails+=1
	game.ui.loot_leave_btn.pressed.emit()
	game.player.position=target.position+Vector3.RIGHT*9.
	flow._update_loot()
	game.player.position=target.position
	flow._update_loot()
	if flow.open_loot!=target:quit(62);return
	print("PASS full-pack cache waits for room or a new visit and stays accessible from Bag")
	game.run.items.ring=2
	game.ui.storage_btn.pressed.emit()
	if not flow.storage_open or game.ui.loot_all_btn.visible or game.ui.cache_toggle_btn.visible:quit(44);return
	await process_frame
	await process_frame
	if not game.ui.root.get_global_rect().encloses(game.ui.loot_panel.get_global_rect()):quit(45);return
	for i in 2:
		var row:=flow.storage_keys.find("ring")
		if row<0:quit(46);return
		game.ui.loot_rows.get_child(row).pressed.emit()
	if game.run.items.has("ring") or target.contents.back().amount!=2:quit(47);return
	game.ui.storage_btn.pressed.emit()
	game.ui.loot_all_btn.pressed.emit()
	if target.contents.size()!=1 or game.run.items.has("ring"):quit(48);return
	if not game._load_run():quit(49);return
	game.run.day+=LootMarker.REFILL_DAYS
	game.player.position=target.position
	flow._restore_loot_state()
	flow._update_loot()
	if target.contents.size()<2 or not target.contents.back().get("stored",false):quit(50);return
	var rings:=Carry.count(game.run,"ring")
	game.run.items.nails+=Carry.capacity(game.run)-Carry.weight(game.run)-1
	game.ui.loot_rows.get_child(target.contents.size()-1).pressed.emit()
	if Carry.count(game.run,"ring")!=rings+1 or target.contents.back().amount!=1:quit(55);return
	game.ui.loot_rows.get_child(target.contents.size()-1).pressed.emit()
	if Carry.count(game.run,"ring")!=rings+1:quit(56);return
	game.run.items.nails-=1
	game.ui.loot_rows.get_child(target.contents.size()-1).pressed.emit()
	if Carry.count(game.run,"ring")!=rings+2:quit(51);return
	if not game._load_run():quit(52);return
	flow._restore_loot_state()
	for stack in target.contents:
		if stack.get("stored",false):quit(53);return
	if Carry.count(game.run,"ring")!=rings+2:quit(54);return
	print("PASS storage, bulk protection, refill and reload")
	# Replay a full campaign pack. A changed count invalidates the preview.
	game.run.food=7
	game.run.medicine=9
	game.run.items={"water":4,"bandages":5,"ring":1,"circuit_board":1}
	game.player.position=target.position
	flow._update_loot()
	if flow.open_loot!=target:quit(90);return
	game.ui.storage_btn.pressed.emit()
	if flow.storage_keys[0]!=LootFlow.STORE_EXTRAS:quit(91);return
	game.run.food-=1
	game.ui.loot_rows.get_child(0).pressed.emit()
	if not flow.storage_open or game.run.medicine!=9 or game.run.food!=6:quit(92);return
	var before_extras:=Carry.weight(game.run)
	if render:
		RenderingServer.render_loop_enabled=true
		for frame in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://extras.png")
		RenderingServer.render_loop_enabled=false
	game.ui.loot_rows.get_child(0).pressed.emit()
	if flow.storage_open or before_extras-Carry.weight(game.run)!=18:quit(93);return
	if game.run.food!=2 or game.run.medicine!=2 or game.run.items!={"water":3,"bandages":3,"ring":1,"circuit_board":1}:quit(94);return
	if not game._load_run():quit(95);return
	flow._restore_loot_state()
	var saved_extras:={}
	for stack in target.contents:
		if stack.get("stored",false):saved_extras[stack.item]=int(stack.amount)
	if saved_extras!={"food":4,"medicine":7,"water":1,"bandages":2} or not flow._extras().is_empty():quit(96);return
	print("PASS exact surplus preview, stale inventory, protected reserve, equipment and reload")
	# An ordinary full-pack drop remains inspectable via Bag. Moving
	# away before pressing its row must not discard a carried item.
	flow._close_loot()
	game.player.position=target.position+Vector3.RIGHT*6.
	var drop:=LootMarker.new()
	drop.tier="drop"
	drop.position=game.player.position
	drop.contents=[LootTable.find("food",1,"common")]
	game.add_child(drop)
	drop.set_searched(game.run.day)
	game.run.items.nails=Carry.capacity(game.run)-Carry.weight(game.run)
	flow._update_loot()
	if is_instance_valid(flow.open_loot) or drop.contents.size()!=1:quit(97);return
	game.ui.bag_pressed.emit()
	if flow.nearby_drops.size()!=1:quit(98);return
	var untouched:Dictionary=game.run.duplicate(true)
	game.player.position+=Vector3.RIGHT*3.
	game.ui.loot_rows.get_child(0).pressed.emit()
	if not flow.nearby_drops.is_empty() or game.run!=untouched:quit(99);return
	game.ui.loot_close.emit()
	game.player.position=drop.position
	game.ui.bag_pressed.emit()
	game.ui.loot_rows.get_child(0).pressed.emit()
	if flow.open_loot!=drop or not game.ui.loot_fit_btn.disabled:quit(100);return
	game.ui.loot_close.emit()
	print("PASS ordinary full-pack drop stays in world, manual inspection and stale row protection")
	print("PASS overlapping crate and drop stay dismissed until return")
	print("PASS park loot discovery, saved partial collection, leave, refill and weight limits")
	quit()
