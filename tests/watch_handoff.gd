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
	st.count=1
	story._tutorial_tick(st)
	if st.tutorial_stage!=2:return fail("first hit not credited")
	st.rendezvous=true
	story._tutorial_tick(st)
	if st.tutorial_stage!=3:return fail("combat lesson stuck")
	print("PASS watch handoff, opening camera and combat tutorial")
	quit()
