extends SceneTree
# Isolated campaign. Use tools/check.sh or run in a temporary bj-ravine directory.
func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func fail(reason:String)->void:
	print("FAIL ",reason)
	quit(1)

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
	story.choice_box.get_child(1).pressed.emit()
	await create_timer(2).timeout
	game._clear_zombies()
	game.run.lift_open=true
	game.run.below=false
	game._show_region(false)
	game.player.position=game.world.on_terrain(ForestStory.FOOD_TRUCK+Vector3(-2,0,2))
	var start:Vector3=game.player.position
	game._enter_shop()
	if game.mode!="play":return fail("truck unlocked before rescue")
	game.run.forest_story={"step":"campaign","chapter":4,"count":3,"tutorial_stage":7}
	ForestStory.ensure(game.run)
	await process_frame
	# process_frame fires before the scene processes the changed chapter.
	await process_frame
	if story.jones.visible:return fail("Agent Jones visible during rescue")
	story._open_dialogue("lusth")
	story.choice_box.get_child(1).pressed.emit()
	if game.run.forest_story.get("food_truck_known",false):return fail("directions unlocked shop before rescue")
	story.choice_box.get_child(0).pressed.emit()
	if game.run.forest_story.chapter!=5 or game.ui.minimap.supply_target.distance_to(start)>.5:return fail("rescue pin missing")
	if Profile.read_with_backup(game.run_path).run.get("supply_pin","")!=LootFlow.TRUCK_PIN:return fail("rescue pin not saved")
	game.loot._clear_pin()
	print("PASS Lusth directions pin the shop on rescue")
	game.run.items={"nails":6,"bandages":3,"ring":2,"phone":1,"scrap":7}
	game.run.day=1
	if ShopStock.trade_hint(game.run,"ring",2)!="Sell $90":return fail("wrong stack value")
	if ShopStock.trade_hint(game.run,"bandages",3)!="Order ready":return fail("missing order")
	if ShopStock.trade_hint(game.run,"cash",50)!="":return fail("cash shown for sale")
	await process_frame
	if story._prompt()!="Enter food truck gun shop":return fail("no truck prompt")
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	if not game.loot.journal_truck or not game.loot._truck_row(start).text.contains("$215"):return fail("missing truck orders")
	game.ui.loot_rows.get_child(0).pressed.emit()
	if game.ui.minimap.supply_target.distance_to(start)>0.5:return fail("wrong truck route")
	game._interact()
	var shop:ShopUI=game.shop_ui
	if game.mode!="shop" or game.shop_interior or not shop.panel.visible:return fail("counter did not open")
	if shop.category!="Orders" or shop.selected!="order:clinic":return fail("no daily offers")
	await create_timer(.65).timeout
	if not story.food_truck.is_visible_in_tree():return fail("truck hidden while trading")
	if render:
		print("VIEWS ",OS.get_user_data_dir())
		print("CAM ",game.camera.position," goal ",game.cam_target," truck ",story.food_truck.global_position," visible ",story.food_truck.is_visible_in_tree()," player ",game.player.position)
		RenderingServer.render_loop_enabled=true
		for frame in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://orders.png")
		RenderingServer.render_loop_enabled=false
	var coins:int=game.profile.coins
	shop.buy_btn.pressed.emit()
	if game.profile.coins!=coins+90 or game.run.items.has("bandages"):return fail("delivery payout")
	if ShopStock.trade_hint(game.run,"bandages",1)!="":return fail("completed order advertised")
	game.run.items.bandages=3
	game.run.items.water=3
	game._on_buy("order:clinic")
	game._on_buy("order:water")
	if game.profile.coins!=coins+90:return fail("duplicate or expired order paid")
	game.run.items.erase("water")
	game.run.items.erase("bandages")
	shop._select_item("order:repair")
	shop.buy_btn.pressed.emit()
	if game.run.items.nails!=1 or game.profile.coins!=coins+215:return fail("wrong stack used")
	shop._select_category("Sell")
	if ShopStock.valuables_total(game.run)!=102:return fail("bulk quote")
	shop.buy_btn.pressed.emit()
	game._on_buy("sell:all")
	if game.profile.coins!=coins+317 or game.run.items!={"nails":1,"scrap":7}:return fail("incorrect bulk sale")
	if ShopStock.guest_may_buy("order:clinic") or ShopStock.guest_may_buy("sell:all"):return fail("guest trade")
	var saved:Dictionary=Profile.read_with_backup(game.run_path)
	if saved.run.items.has("ring") or saved.run.deliveries.size()!=2:return fail("trade missing from save")
	for size in [Vector2(640,360),Vector2(390,844),Vector2(960,540)]:
		game.ui.root.size=size
		shop.fit_safe(size,Rect2(Vector2.ZERO,size))
		for tab in ShopStock.categories():
			shop._select_category(tab)
			for frame in 4:await process_frame
			if not Rect2(Vector2.ZERO,size).encloses(shop.panel.get_global_rect()):
				print("PANEL ",shop.panel.get_global_rect())
				return fail("overflow %s on %s"%[tab,size])
	shop.leave_btn.pressed.emit()
	if game.mode!="play" or game.player.position.distance_to(start)>.2:return fail("store moved player")
	if not game.loot._truck_row(start).sub.contains("All delivered"):return fail("stale order count")
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	game.ui.loot_rows.get_child(0).pressed.emit()
	if game.ui.minimap.supply_target!=Vector3.INF:return fail("truck pin stuck")
	shop.open(game.profile,game.run)
	shop._select_category("Orders")
	if shop.category=="Orders":return fail("orders available outside truck")
	shop.close()
	game.run.day=2
	if ShopStock.trade_hint(game.run,"circuit_board",1)!="Need 1 for order":return fail("daily order clue")
	if ShopStock.available_orders(game.run).has("order:clinic"):return fail("orders did not rotate")
	game.run.forest_story.chapter=6
	story._open_dialogue("radio")
	story.choice_box.get_child(1).pressed.emit()
	if story.choice_box.get_child_count()!=2:return fail("archive leaked early")
	story.choice_box.get_child(0).pressed.emit()
	if not story.line_label.text.contains("boiler"):return fail("missing school clue")
	story.choice_box.get_child(0).pressed.emit()
	game.run.army_file=true
	story.choice_box.get_child(1).pressed.emit()
	if story.choice_box.get_child_count()!=3:return fail("archive branch missing")
	story.choice_box.get_child(1).pressed.emit()
	if not story.line_label.text.contains("reeds"):return fail("missing drum clue")
	story.choice_box.get_child(0).pressed.emit()
	story.choice_box.get_child(3).pressed.emit()
	if not game.run.forest_story.radio_heard or game.has_meta("forest_lock") or story.jones.visible:return fail("radio exit")
	print("PASS Old Man Jones radio branches reflect archive progress and release controls")
	print("PASS truck rescue gate, orders, bulk sale, duplicate protection, save, layout and return")
	quit()
