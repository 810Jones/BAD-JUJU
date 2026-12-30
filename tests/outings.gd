extends SceneTree

func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check()->void:
	var render:=OS.get_cmdline_user_args().has("views")
	if render:RenderingServer.render_loop_enabled=false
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
	var flow:LootFlow=game.loot
	flow._close_loot()
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	game.ui.storage_btn.pressed.emit()
	print("Routes ",flow.route_actions.size()," below ",game.ui.minimap.below)
	if not flow.routes_open or flow.route_actions.is_empty():quit(10);return
	var target:LootMarker=flow.route_actions[0].marker
	game.ui.loot_rows.get_child(0).pressed.emit()
	var saved:Dictionary=Profile.read_with_backup(game.run_path).run
	if saved.outings.active.key!=LootTable.key(target.position):quit(11);return
	game.player.position=target.position
	flow._update_loot()
	if flow.open_loot!=target or game.run.outings.has("completed"):quit(12);return
	if flow.Outing.secure(game.run,target,{"stored":true})!="":quit(13);return
	game.ui.loot_fit.emit()
	if game.run.outings.get("completed",0)!=1 or game.run.outings.has("active"):quit(14);return
	if flow.Outing.available(game.run,target,game.ui.minimap.below):quit(15);return
	print("PASS saved route, fresh collection and duplicate protection")
	flow._close_loot()
	var earned:int=game.profile.coins
	if earned<155:quit(26);return
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	game.ui.storage_btn.pressed.emit()
	if render:
		RenderingServer.render_loop_enabled=true
		for frame in 4:await RenderingServer.frame_post_draw
		print("VIEWS ",OS.get_user_data_dir())
		root.get_texture().get_image().save_png("user://routes.png")
	for confirm in [0,1]:
		var idx:=flow.route_actions.find_custom(func(a):return a.has("kits"))
		if idx<0:quit(24);return
		for i in [idx,1,confirm]:game.ui.loot_rows.get_child(i).pressed.emit()
		if confirm==0 and game.profile.coins!=earned:quit(25);return
	if not game.run.outings.get("index",false) or game.profile.coins!=earned-90:quit(16);return
	if flow.Outing.install(game.run,game.profile,"index",true):quit(17);return
	var alt:={"items":{"scrap":2},"outings":{"completed":1}}
	if not flow.Outing.install(alt,game.profile,"index",false) or Carry.count(alt,"scrap")!=0:quit(27);return
	var supply:=flow.route_actions.find_custom(func(a):return a.has("supply") or a.get("kind","") in ["Bandages","Canned food","Medicine","Water bottle"])
	if supply<0:quit(28);return
	var next:LootMarker=flow.route_actions[supply].marker
	game.ui.loot_rows.get_child(supply).pressed.emit()
	plan(game)
	if flow.route_actions.any(func(a):return a.has("dispatch")):quit(29);return
	flow._close_loot()
	if flow.Outing.install(game.run,game.profile,"scanner",true):quit(18);return
	# Isolate the radio gate. The truck and main story have separate playthroughs.
	game.run.forest_story.radio_unlocked=true
	var sent:int=game.run.food
	if sent<1:quit(30);return
	plan(game)
	for confirm in [0,1]:
		var idx:=flow.route_actions.find_custom(func(a):return a.has("dispatch"))
		if idx<0:quit(31);return
		game.ui.loot_rows.get_child(idx).pressed.emit()
		var stack:=flow.route_actions.find_custom(func(a):return a.get("item","")=="food")
		if stack<0:quit(32);return
		game.ui.loot_rows.get_child(stack).pressed.emit()
		game.ui.loot_rows.get_child(confirm).pressed.emit()
		if confirm==0 and (game.run.food!=sent or game.profile.coins!=earned-90):quit(33);return
	if game.profile.coins!=earned-155 or game.run.food!=0:quit(34);return
	if int(Profile.read_with_backup(game.profile.path).coins)!=earned-155:quit(35);return
	flow._close_loot()
	if not game._load_run():quit(36);return
	flow._restore_loot_state()
	if not game.run.outings.index or game.run.outings.active.key!=LootTable.key(next.position):quit(37);return
	if next.contents.size()!=1 or not next.contents[0].stored or next.contents[0].amount!=sent:quit(38);return
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	if flow.journal_entries.count(next)!=1 or next.searched_day>=0:quit(43);return
	flow._close_loot()
	game.player.position=next.position
	flow._update_loot()
	if flow.open_loot!=next:quit(39);return
	var stored:=next.contents.find_custom(func(f):return f.get("stored",false))
	if stored<0:quit(40);return
	game.ui.loot_take.emit(stored)
	if game.run.food!=sent or game.run.outings.completed!=1:quit(41);return
	game.ui.loot_fit.emit()
	if game.run.outings.completed!=2:quit(42);return
	print("PASS cash earned, targeted second trip, courier cancellation, reload, retrieval and second settlement")
	game.profile.coins=180
	if not flow.Outing.install(game.run,game.profile,"scanner",true) or game.profile.coins!=0:quit(19);return
	game._save_run()
	if not Profile.read_with_backup(game.run_path).run.outings.scanner:quit(20);return
	game.run.items.coil=1
	if not "sell:coil" in ShopStock.ids_in("Sell",game.run) or ShopStock.valuables_total({"items":{"coil":1}})!=0:quit(21);return
	var seen:={}
	var rare:=false
	for row in flow.Outing.options(game.run,get_nodes_in_group("loot"),target.position,false):
		if seen.has(row.marker) or row.marker.cache_name in ["The Swamp","Gun Trailer","Abandoned School"]:quit(22);return
		seen[row.marker]=true
		if row.kind=="Rare" or row.get("rare",false):rare=true
	if not rare or seen.size()<4:quit(23);return
	print("PASS ",seen.size()," unique upper park choices including rare stock")
	print("PASS kit confirmation, scrap, radio gate, cash and persistence")
	flow._close_loot()
	game.run.day=1
	game.run.below=false
	game.run.lift_open=true
	game._show_region(false)
	game.run.forest_story.food_truck_known=true
	game.run.items={"bandages":1}
	game.player.position=Land.place("Fylakas")
	plan(game)
	var clinic_idx:=flow.route_actions.find_custom(func(a):return a.get("order","")=="order:clinic")
	if clinic_idx<0:quit(44);return
	var source:LootMarker=flow.route_actions[clinic_idx].marker
	if flow.Outing.supply_count(game.run,source,"bandages")<2:quit(45);return
	game.ui.loot_rows.get_child(clinic_idx).pressed.emit()
	if not game._load_run() or flow.Outing.focus(game.run,source)!="order:clinic":quit(46);return
	game.ui.bag_pressed.emit()
	if not game.ui.storage_btn.is_visible_in_tree() or game.ui.storage_btn.get_meta("title").text!="Routes":quit(58);return
	game.ui.storage_btn.pressed.emit()
	if not flow.routes_open or flow.route_actions.is_empty():quit(59);return
	if flow.route_actions[0].get("marker")!=source:quit(55);return
	game.ui.loot_rows.get_child(0).pressed.emit()
	if flow.Outing.focus(game.run,source)!="order:clinic":
		printerr("FAIL resuming the clinic trip lost the pickup priority")
		quit(56)
		return
	if not game._load_run() or flow.Outing.focus(game.run,source)!="order:clinic":quit(57);return
	print("PASS clinic priority after re-pinning and reloading")
	game.player.position=source.position
	flow._update_loot()
	if flow.open_loot!=source:quit(47);return
	# An order for two more bandages leaves one space for an elite ring.
	# The surplus stays behind even though it came from the same stack.
	game.run.items.nails=Carry.capacity(game.run)-Carry.weight(game.run)-3
	var deposit:=LootTable.find("bandages",8,"common")
	deposit.stored=true
	source.contents=[LootTable.find("ring",1,"elite"),deposit,LootTable.find("bandages",4,"common")]
	var before:=source.contents.duplicate(true)
	var fit:=flow._pickup_plan(game.run,source.contents,true,"order:clinic")
	if fit.picks.size()!=2 or fit.picks[0]["find"].amount!=2 or source.contents!=before:quit(48);return
	game.ui.loot_fit.emit()
	if game.run.items.get("ring",0)!=1 or game.run.items.bandages!=3 or Carry.weight(game.run)>Carry.capacity(game.run):quit(49);return
	if source.contents.size()!=2 or source.contents[1].amount!=2 or source.contents[0].amount!=8:quit(50);return
	if flow.Outing.supply_count(game.run,source,"bandages")!=2:quit(51);return
	var wallet:int=game.profile.coins
	if ShopStock.buy(game.profile,game.run,"order:clinic")!="" or game.profile.coins!=wallet+90:quit(52);return
	if flow.Outing.needed(game.run,"order:clinic")!=0:quit(53);return
	game.run.day=2
	if flow.Outing.needed(game.run,"order:clinic")!=0:quit(54);return
	print("PASS indexed stock, saved priority, exact quota, elite pickup, protected storage and one payment")
	quit()

func plan(game:Node)->void:
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	game.ui.storage_btn.pressed.emit()
