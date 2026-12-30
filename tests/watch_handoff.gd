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
	var bend:=PackedVector3Array([Vector3.ZERO,Vector3.RIGHT*40,Vector3(40,0,30)])
	if ForestStory._trail_metres(bend,bend[0],bend[-1])!=70.0:return fail("trail cut across bend")
	if ForestStory._trail_metres(bend,bend[0],Vector3(40,0,60))>=0:return fail("partial path treated as complete")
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
	var st:Dictionary=ForestStory.ensure(game.run)
	if not st.get("combat_first",false):return fail("opening order")
	var seen:=0
	for enemy in game.zombies:
		if enemy.get_meta("forest_wave",-1)!=0:continue
		if game.camera.is_position_in_frustum(enemy.position+Vector3.UP):seen+=1
		print("opening ",enemy.position," camera ",game.camera.position," player ",game.player.position)
	if render:
		print("VIEWS ",OS.get_user_data_dir())
		RenderingServer.render_loop_enabled=true
		for frame in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://watch.png")
	if seen!=2:return fail("opening infected outside view")
	st.tutorial_stage=1
	story._tutorial_tick(st)
	if not story.tutorial_label.text.contains("swing"):return fail("wrong first combat lesson")
	game.ui.play_hud.set_notice("machine","Radiation",PlayHud.DANGER)
	story._tutorial_tick(st)
	if story.tutorial_card.visible or game.ui.play_hud.guide_up:return fail("radiation warning covered")
	game.ui.play_hud.set_notice("machine","")
	story._tutorial_tick(st)
	if not story.tutorial_card.visible or st.tutorial_stage!=1:return fail("lesson lost after warning")
	game.run.fire_cd=.4
	story._tutorial_tick(st)
	if st.tutorial_stage!=1:return fail("miss credited")
	var target:Zombie=game.zombies.filter(func(z):return z.get_meta("forest_wave",-1)==0)[0]
	target.position=game.player.position+game.player.basis.z*.85
	game._melee_land(target,{"dmg":1},game.player,game._combat_melee_id())
	story._tutorial_tick(st)
	if st.tutorial_stage!=2:return fail("first hit not credited")
	st.rendezvous=true
	story._tutorial_tick(st)
	if st.tutorial_stage!=3:return fail("combat lesson stuck")
	st.tutorial_stage=4
	game.run.loot_searched["unnamed"]=1
	story._tutorial_tick(st)
	var crate:LootMarker=story.guide_cache
	if not crate or game.ui.minimap.supply_target!=crate.position or game.run.has("supply_pin"):return fail("no temporary cache marker")
	if not story.tutorial_label.text.contains(crate.cache_name):return fail("missing crate name")
	if not game.ui.play_hud.guide_up or not story.tutorial_label.text.contains("Take what fits"):return fail("missing pickup hint")
	story._tutorial_advance()
	if game.ui.play_hud.guide_up:return fail("guide still hiding notices after advance")
	if game.ui.minimap.supply_target!=Vector3.INF:return fail("stale guide route")
	st.tutorial_stage=4
	story._tutorial_tick(st)
	game.player.position=crate.position
	game.loot._update_loot()
	game.loot._close_loot()
	story._tutorial_tick(st)
	if st.tutorial_stage!=4:return fail("preview counted as pickup")
	game.player.position+=Vector3.RIGHT*5
	game.loot._update_loot()
	game.player.position=crate.position
	game.loot._update_loot()
	if game.loot.open_loot!=crate:return fail("cannot reopen")
	game.ui.loot_fit.emit()
	game.loot._close_loot()
	story._tutorial_tick(st)
	if st.tutorial_stage!=5 or game.ui.minimap.supply_target!=Vector3.INF:return fail("cache lesson incomplete")
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	game.ui.loot_rows.get_child(0).pressed.emit()
	story._tutorial_tick(st)
	if st.tutorial_stage!=5 or game.ui.minimap.supply_target!=crate.position:return fail("journal pin counted or overwritten")
	game.ui.bag_pressed.emit()
	game.ui.cache_toggle_btn.pressed.emit()
	game.ui.storage_btn.pressed.emit()
	var trip:LootMarker=game.loot.route_actions[0].marker
	game.ui.loot_rows.get_child(0).pressed.emit()
	story._tutorial_tick(st)
	if st.tutorial_stage!=5 or not story.tutorial_label.text.contains(trip.cache_name):return fail("trip cue")
	game.player.position=trip.position
	game.loot._update_loot()
	game.ui.loot_fit.emit()
	game.loot._close_loot()
	story._tutorial_tick(st)
	if st.tutorial_stage!=6:return fail("trip completion")
	story._tutorial_tick(st)
	story._tutorial_skip()
	if game.ui.play_hud.guide_up or story.tutorial_card.visible:return fail("skip left guide over notices")
	print("PASS guided search and player pin")
	print("PASS watch handoff, opening camera and combat tutorial")
	game.run.lift_open=true
	game.run.below=false
	game._show_region(false)
	game._clear_zombies()
	game.cycle.start_day()
	st.chapter=6
	st.count=0
	st.rendezvous=false
	st.radio_heard=true
	var camp:Vector3=game.world.on_terrain(ForestStory.CAMP)
	game.player.position=camp+Vector3.RIGHT*5
	if story._can_wait(st) or not story._camp_day_hint().contains("Reach"):return fail("outside camp")
	game.player.position=camp
	var blocker:Zombie=game._spawn_at("walker",camp+Vector3.RIGHT*10)
	blocker.position=camp+Vector3.RIGHT*15.9
	if story._can_wait(st) or not story._camp_day_hint().contains("1 infected"):return fail("unexplained wait lock")
	blocker.position=camp+Vector3.RIGHT*16.1
	if story._prompt()!="Wait for nightfall":return fail("wait prompt missing")
	game.cycle.start_night()
	if story._can_wait(st):return fail("night skip")
	print("PASS camp wait boundary, threat count, prompt and night lock")
	quit()
