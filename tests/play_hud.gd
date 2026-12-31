extends SceneTree
# Checks the play screen in a real game: nothing overlaps or leaves the screen at any
# size, every tap target is big enough, and every button does what its picture says.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --fixed-fps 60 --path . --script res://tests/play_hud.gd
const SIZES := [[1280,720,false],[1920,1080,false],[1024,768,false],[844,390,true],[667,375,true],[932,430,true],[390,844,true],[360,640,true],[430,932,true],[1180,820,true],[820,1180,true]]
var game:Node
var hud:PlayHud
var bad:=0

func _initialize() -> void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	check.call_deferred()

func expect(ok:bool,what:String) -> void:
	if not ok:
		bad+=1
		printerr("FAIL ",what)

func check() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	hud=game.ui.play_hud
	var story=game.get_node("ForestStory")
	StoryState.give_watch(game.run)
	story._close_dialogue()
	game.run.lift_open=true
	game.run.below=false
	game.run.forest_story={"step":"campaign","chapter":4,"count":0,"jones_departed":true,"tutorial_stage":7}
	game._show_region(false)
	game.player.position=game._free_forest_point(ForestStory.GEN)
	for i in 20: await process_frame
	# From here the test sets the numbers itself.
	game.set_process(false)
	game.set_physics_process(false)
	story.set_process(false)
	var base:Dictionary=hud.d.duplicate(true)
	var fit:=root.get_node("PhoneScale")
	if root.size_changed.is_connected(fit._apply): root.size_changed.disconnect(fit._apply)
	for row in SIZES:
		for armed in [false,true]:
			for prompt in ["","Enter food truck gun shop"]:
				for left in [false,true]:
					for more in [false,true]:
						if not row[2] and (left or more): continue
						await _shape(row,armed,prompt,left,more,base)
	_parsing()
	await _buttons(base)
	print("PASS play screen" if bad==0 else "%d problems" % bad)
	quit(1 if bad else 0)

func _shape(row:Array,armed:bool,prompt:String,left:bool,more:bool,base:Dictionary) -> void:
	var sz:=Vector2i(row[0],row[1])
	root.size=sz
	root.content_scale_size=sz
	game.profile.settings.input_mode="touch" if row[2] else "kbm"
	game.profile.settings.left_handed=left
	game.ui.show_screen("play")
	game.ui.apply_options(game.profile.settings)
	game.ui.more_open=more
	var d:=base.duplicate(true)
	d.merge({"pistol_owned":armed,"weapon":"pistol" if armed else "melee","clip":12,"reserve":188,"food":12,"medicine":3,"grenades":2 if armed else 0,"molotovs":1 if armed else 0,"smoke_bombs":1 if armed else 0},true)
	hud.set_prompt(prompt)
	hud.set_data(d)
	await process_frame
	await process_frame
	var name:="%dx%d %s%s%s%s" % [row[0],row[1],"gun" if armed else "bat"," prompt" if prompt else ""," left" if left else ""," more" if more else ""]
	var screen:=Rect2(Vector2.ZERO,sz)
	var parts:={"map":game.ui.minimap,"gear":game.ui.settings_btn,"clock":hud.clock,"vitals":hud.vitals,"objective":hud.objective,"weapon":hud.weapon,"prompt":hud.prompt}
	for k in hud.pads: parts["pad "+k]=hud.pads[k]
	for k in hud.items: parts["item "+k]=hud.items[k][0]
	if hud.tray.visible: parts={"tray":hud.tray,"vitals":hud.vitals,"objective":hud.objective,"map":game.ui.minimap,"fire":hud.pads.fire,"more":hud.items.more[0]}
	var rects:={}
	for k in parts:
		if parts[k].is_visible_in_tree(): rects[k]=parts[k].get_global_rect()
	rects["top strip"]=hud.top_strip().grow_individual(0,0,0,30)
	if row[2]: rects["stick"]=game.ui.joystick.stick_global_rect()
	for k in rects:
		expect(screen.encloses(rects[k]),"%s: %s leaves the screen %s" % [name,k,rects[k]])
		if row[2] and (k.begins_with("pad") or k.begins_with("item")):
			expect(rects[k].size.x>=44 and rects[k].size.y>=44,"%s: %s is too small to tap" % [name,k])
	var keys:=rects.keys()
	for i in keys.size():
		for j in range(i+1,keys.size()):
			var a:Rect2=rects[keys[i]]
			var b:Rect2=rects[keys[j]]
			var hit:=a.grow(-1).intersects(b.grow(-1))
			if hit and _round(keys[i]) and _round(keys[j]):
				hit=a.get_center().distance_to(b.get_center())<(a.size.x+b.size.x)*.5-1
			expect(not hit,"%s: %s covers %s" % [name,keys[i],keys[j]])

func _round(k:String) -> bool:
	return k=="stick" or k=="map" or (k.begins_with("pad") and k!="pad interact")

func _parsing() -> void:
	var sd=game.get_node("StoryDirector")
	for row in [
		["05/10  Someone's Still Out There\nKill infected within 22 m  0/3  •  144 m W  •  Trail SW","CHAPTER 5 OF 10","Someone's Still Out There","Kill infected within 22 m  0/3",144],
		["MIKLAT   /   REFUGE\nLeft • workbench     Right • stairs","","MIKLAT   /   REFUGE","Left  ·  workbench     Right  ·  stairs",-1],
		["Enter the lair • Take the lookout lift","","","Enter the lair  ·  Take the lookout lift",-1],
	]:
		sd._tracker.text=row[0]
		sd._tracker.visible=true
		hud._read_objective()
		expect(hud.objective.kicker==row[1] and hud.objective.title==row[2] and hud.objective.task==row[3] and hud.objective.distance==row[4],"objective '%s' read as %s" % [row[0],[hud.objective.kicker,hud.objective.title,hud.objective.task,hud.objective.distance]])

func _buttons(base:Dictionary) -> void:
	await _shape([844,390,true],true,"Search",false,false,base)
	await _stick()
	var d:=hud.d.duplicate(true)
	var heard:=[]
	for s in ["jump","crouch","sprint","reload","interact","medicine","eat","bag","fire"]:
		game.ui.connect(s+"_pressed",func(): heard.append(s))
	game.ui.throw_pressed.connect(func(k): heard.append(k))
	game.ui.weapon_pressed.connect(func(k): heard.append("to "+k))
	for row in [["pads","jump","jump"],["pads","crouch","crouch"],["pads","sprint","sprint"],["pads","reload","reload"],["pads","swap","to melee"],["pads","interact","interact"],["pads","fire","fire"],["items","heal","medicine"],["items","eat","eat"],["items","bag","bag"],["items","molotov","molotov"]]:
		var pad:Button=hud.pads[row[1]] if row[0]=="pads" else hud.items[row[1]][0]
		# Real handlers ran on the last tap. Put the screen back as it was.
		game.loot._close_loot()
		hud.set_prompt("Search")
		hud.set_data(d)
		await process_frame
		heard.clear()
		for down in [true,false]:
			var tap:=InputEventMouseButton.new()
			tap.button_index=MOUSE_BUTTON_LEFT
			tap.position=pad.get_global_rect().get_center()
			tap.global_position=tap.position
			tap.pressed=down
			root.push_input(tap,true)
			await process_frame
		expect(row[2] in heard,"tapping %s gave %s" % [row[1],heard])
	game.ui.more_open=false
	hud.items.more[0].pressed.emit()
	expect(hud.tray.visible and hud.tray.get_node("MoreCraft").visible,"the grid button opens the extra actions")
	hud.tray.get_node("MoreEmote").pressed.emit()
	expect(not hud.tray.visible and game.ui.emote_wheel.visible,"Emote opens the wheel and closes the extras")

func _stick()->void:
	var stick:Joystick=game.ui.joystick
	var driver:=AnimHooks.driver(game)
	var down:=InputEventScreenTouch.new()
	down.index=2
	down.pressed=true
	down.position=stick.rest_pos()
	stick._gui_input(down)
	var drag:=InputEventScreenDrag.new()
	drag.index=2
	for sample in [[.84,false],[.98,true],[.86,true],[.72,false],[1.,true]]:
		drag.position=down.position+Vector2.UP*stick.radius()*sample[0]
		stick._gui_input(drag)
		expect(driver.sprint_held()==sample[1],"forward sprint at %s"%sample[0])
		hud.refresh()
		expect(hud.pads.sprint.lit==sample[1],"sprint indicator at %s"%sample[0])
	var other:=InputEventScreenTouch.new()
	other.index=3
	other.pressed=true
	stick._gui_input(other)
	other.pressed=false
	stick._gui_input(other)
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	stick._gui_input(mouse)
	mouse.pressed=false
	stick._gui_input(mouse)
	expect(driver.sprint_held() and stick.value.y<-.95,"second finger or emulated mouse stole movement")
	stick.hide()
	stick.show()
	stick._gui_input(drag)
	expect(not driver.sprint_held() and stick.value==Vector2.ZERO,"hidden stick kept moving")
	stick._gui_input(down)
	stick._gui_input(drag)
	stick.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not stick.is_active() and not driver.sprint_held() and stick.value==Vector2.ZERO,"movement survived focus loss")

	stick._gui_input(down)
	stick._gui_input(drag)
	other.canceled=true
	stick._gui_input(other)
	expect(stick.is_active(),"other finger cancellation stopped movement")
	down.canceled=true
	stick._gui_input(down)
	stick._gui_input(down)
	hud.refresh()
	expect(not stick.is_active() and stick.value==Vector2.ZERO and not hud.pads.sprint.lit,"cancellation retained or restarted sprint")
	var shift:=InputEventKey.new()
	shift.keycode=KEY_SHIFT
	shift.physical_keycode=KEY_SHIFT
	for held in [true,false]:
		shift.pressed=held
		Input.parse_input_event(shift)
		await process_frame
		expect(driver.sprint_held()==held,"Shift sprint press/release")
	print("Checked forward stick, steering, extra touches, lost focus and Shift")
