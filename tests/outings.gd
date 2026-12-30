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
	game.run.items.scrap=2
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
		for i in [idx,0,confirm]:game.ui.loot_rows.get_child(i).pressed.emit()
		if confirm==0 and Carry.count(game.run,"scrap")!=2:quit(25);return
	if not game.run.outings.get("index",false) or Carry.count(game.run,"scrap")!=0:quit(16);return
	if flow.Outing.install(game.run,game.profile,"index",true):quit(17);return
	game.profile.coins=180
	if flow.Outing.install(game.run,game.profile,"scanner",true):quit(18);return
	game.run.forest_story.radio_unlocked=true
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
	quit()
