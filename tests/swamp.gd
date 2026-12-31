extends SceneTree
# The way into the swamp and what happens when a player stops half way. The seven steps
# themselves are played by tests/story_playthrough.gd.
#   the swamp is closed until the school's lower level has been drained
#   wade out through the drain, climb back up to the school, wade out again
#   save and load, fall and wake, and quit to the menu, inside the drain and in the swamp
var game
var story

func _initialize() -> void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	test.call_deferred()

func fail(why:String) -> void:
	print("FAIL ",why," at ",game.player.position-PineForestBase.MAP_OFFSET)
	quit(1)

func steer(yaw:float, frames:int) -> void:
	key(true)
	for i in frames:
		game.cam_yaw=yaw
		game.run.hp=game._max_hp()
		await physics_frame
	key(false)

func key(down:bool) -> void:
	var event := InputEventKey.new()
	event.keycode=KEY_W
	event.physical_keycode=KEY_W
	event.pressed=down
	Input.parse_input_event(event)

func frames(n:int) -> void:
	for i in n: await physics_frame

func map() -> Vector2: return Vector2(game.player.position.x-PineForestBase.MAP_OFFSET.x,game.player.position.z-PineForestBase.MAP_OFFSET.z)

func put(at:Vector2) -> void:
	game.player.position=game.world.on_terrain(Land.spot(at))
	await frames(5)

func press(label:String) -> bool:
	if game._interact_text()!=label:
		fail("expected '%s' but the prompt was '%s'" % [label,game._interact_text()])
		return false
	game._interact()
	await frames(150)
	return true

func test() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	while game.mode!="play" or not game.has_node("ForestStory"): await process_frame
	story=game.get_node("ForestStory")
	StoryState.give_watch(game.run)
	story._close_dialogue()
	ForestStory.ensure(game.run).merge({"chapter":10,"step":"complete","jones_departed":true,"tutorial_stage":7},true)
	game.run.lift_open=true
	game.run.below=false
	game._show_region(false)
	# Closed: from the bank beside the school, straight at the village.
	for from in [Vector2(28,398),Vector2(24,330)]:
		await put(from)
		var start := map()
		await steer(PI/2,420)
		if map().x<-12: return fail("crossed the swamp before the school was drained, from %s" % start)
	ForestStory.ensure(game.run).school_known=true
	await put(Vector2(58.85,405.5))
	if story._prompt()=="Enter abandoned school":return fail("school entry triggered at the bike racks")
	await put(Vector2(65.08,404.9))
	if story._prompt()!="Enter abandoned school":return fail("no prompt in front of the glass doors")
	print("PASS school entry at the doors and not at the bike racks")
	game.on_school_passed()
	await frames(10)
	game.player.position=game.world.on_terrain(ForestStory.SCHOOL)
	await frames(5)
	story._through_dark(story.drain.enter)
	await frames(150)
	if not game.has_meta("school_drain"): return fail("did not get into the drain")
	var depth:float=story.drain.depth_at(game.player.position)
	if depth<.8 or depth>1.2: return fail("the drain is %.2f m deep, not to the waist" % depth)
	# Push at every wall. Nobody leaves except by the two ways out.
	for turn in 8:
		await steer(turn*TAU/8,150)
		var p:Vector3=game.player.position-SchoolDrain.ORIGIN
		if absf(p.x)>5.3 or p.z<-5 or p.z>SchoolDrain.FAR+.5 or p.y<-.3: return fail("left the drain at %s" % p)
	# Saving inside must put the player back at the school, not in the void.
	game._save_run()
	if not game._load_run(): return fail("no save inside the drain")
	await frames(40)
	story=game.get_node("ForestStory")
	if game.has_meta("school_drain") or game.player.position.distance_to(ForestStory.SCHOOL)>12: return fail("loading a save made in the drain")
	story._through_dark(story.drain.enter)
	await frames(150)
	game.player.position=SchoolDrain.ORIGIN+Vector3(0,.05,SchoolDrain.FAR-1.5)
	await frames(5)
	if not await press("Wade out to the swamp"): return
	if map().distance_to(Marsh.OUTFALL)>4: return fail("did not come out at the drain's mouth")
	if game._interact_text()!="Enter the storm drain": return fail("no way back in from the swamp")
	if not await press("Enter the storm drain"): return
	game.player.position=SchoolDrain.ORIGIN+SchoolDrain.LADDER
	await frames(5)
	if not await press("Climb back up to the school"): return
	if game.has_meta("school_drain") or game.player.position.distance_to(ForestStory.SCHOOL)>12: return fail("the ladder did not lead to the school")
	# Out in the swamp: load on the boards, then fall and wake at the truck.
	await put(Marsh.OUTFALL)
	await steer(PI/2,300)
	if map().x>Marsh.OUTFALL.x-8: return fail("could not wade west from the drain")
	var marsh=game.get_node("MarshStory")
	for step in [0,2]:
		game.run.marsh.step=step
		game.player.position=marsh.goal()
		game.run.ammo_reserve=40
		game.run.ammo={}
		game.run.items={}
		game.run.items.nails=Carry.capacity(game.run)-Carry.weight(game.run)
		var before:=Carry.weight(game.run)
		if not marsh.interact():return fail("missing supply dialogue")
		marsh._close()
		if Carry.weight(game.run)!=before:return fail("opening the note granted supplies")
		if not marsh.interact():return fail("could not reopen note")
		marsh._next()
		var expected:=before+(6 if step==0 else 2)
		if Carry.weight(game.run)!=expected or Carry.capacity(game.run)!=expected:return fail("mandatory supplies overload pack")
		var saved:Dictionary=Profile.read_with_backup(game.run_path).run
		if int(saved.marsh.step)!=step+1 or Carry.capacity(saved)!=expected or Carry.weight(saved)!=expected:return fail("reward and pack not saved together")
	print("PASS swamp notes only grant supplies on acceptance and save matching capacity")
	await put(Vector2(-50,333))
	var at:Vector3=game.player.position
	if at.y<PineForestBase.MAP_OFFSET.y+.3: return fail("the village boards do not hold the player")
	game._save_run()
	if not game._load_run() or int(game.run.marsh.step)!=3: return fail("swamp progress lost on loading")
	await frames(30)
	if game.player.position.distance_to(at)>1.5: return fail("loading moved the player from the boards")
	game._respawn("night")
	await frames(20)
	if map().distance_to(Marsh.CAMP)>6: return fail("woke somewhere other than the survey truck")
	# Loading the save rebuilt the story, so the earlier reference is gone.
	marsh=game.get_node("MarshStory")
	game.run.marsh.step=MarshStory.TITLES.size()-1
	var balance:int=game.profile.coins
	var tracker:=DebugBot.new()
	game.add_child(tracker)
	game.bot=tracker
	marsh._finish()
	marsh._finish()
	game.bot=null
	if game.profile.coins!=balance+MarshStory.PAY or tracker.accounting.income.get("missions",0)!=MarshStory.PAY:return fail("final reward and accounting")
	if int(Profile.read_with_backup(game.profile.path).coins)!=game.profile.coins:return fail("final reward absent from save")
	print("PASS swamp reward saved and recorded once")
	print("PASS the swamp opens after the school, both ways through the drain work, and saves hold")
	quit()
