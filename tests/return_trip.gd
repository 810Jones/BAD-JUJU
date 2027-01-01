extends SceneTree
# Exercise the real campaign entry and return controls without touching player data.
func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func fail(reason:String)->void:
	printerr("FAIL ",reason)
	quit(1)

func check()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	var ui:GameUI=game.ui
	var closest:=INF
	var approach:=false
	var departure:=false
	for frame in 1800:
		await process_frame
		if game.menu_runner_state in ["sprint","leave"] and is_instance_valid(game.menu_runner):
			if game.menu_runner_state=="sprint":approach=true
			else:departure=true
			for other in game.zombies:
				if is_instance_valid(other) and other!=game.menu_runner:
					closest=minf(closest,other.position.distance_to(game.menu_runner.position))
		if departure and game.menu_runner_state=="wait":break
	print("Menu approach ",approach," departure ",departure," hits ",game.menu_glass_hits," closest walker ",closest)
	if not approach or not departure or not is_finite(closest) or closest<.95:return fail("runner lane")
	if not ui.menu_backdrop.has_crack():return fail("impact vanished after departure")
	if not ui.play_btn.is_visible_in_tree():return fail("new game unavailable")
	ui.play_btn.pressed.emit()
	await create_timer(1.2).timeout
	if ui.current!="difficulty" or not game.menu_deep or ui.menu_backdrop.has_crack():return fail("difficulty transition")
	ui.difficulty_next_btn.pressed.emit()
	await process_frame
	if not ui.create_panel.is_visible_in_tree() or not ui.look_save.is_visible_in_tree():return fail("survivor editor")
	ui.name_edit.text="Trail Tester"
	ui.look_save.pressed.emit()
	if not ui.loading_hold:return fail("no loading screen")
	await create_timer(3.).timeout
	if game.mode!="play" or ui.loading_hold:return fail("campaign loading")
	var story=game.get_node("ForestStory")
	if story._dialogue_kind!="jones_intro":return fail("missing first meeting")
	story._take_watch()
	print("PASS kick, persistent impact, new game, difficulty, character, loading and introduction")
	game.loot._close_loot()
	ui.bag_pressed.emit()
	ui.cache_toggle_btn.pressed.emit()
	ui.storage_btn.pressed.emit()
	if game.loot.route_actions.is_empty():return fail("no starting trip")
	var destination:LootMarker=game.loot.route_actions[0].marker
	var pos:=destination.position
	ui.loot_rows.get_child(0).pressed.emit()
	var key:=LootTable.key(pos)
	if game.run.get("supply_pin","")!=key:return fail("no saved target")
	game._quit_to_menu()
	await create_timer(1.2).timeout
	if not ui.resume_btn.is_visible_in_tree():return fail("continue unavailable")
	ui.resume_btn.pressed.emit()
	await create_timer(3.).timeout
	if game.mode!="play" or ui.loading_hold or game.profile.player_name!="Trail Tester":return fail("resume")
	if game.run.get("outings",{}).get("active",{}).get("key","")!=key:return fail("lost trip")
	if ui.minimap.supply_target.distance_to(pos)>.1:return fail("lost watch pin")
	if story._dialogue_kind=="jones_intro":return fail("watch repeated")
	print("PASS Continue restores the survivor, active supply trip and watch pin")
	quit()
