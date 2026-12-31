class_name ForestStory
extends Node




const LINES_PATH: = "res://data/forest_story.json"
const SOLO_REPAIR: = 18.0
const REPAIR_RANGE: = 4.2
const PART_RANGE: = 1.7
var lab:=preload("res://way/jones_lab.gd").new()
var drain := SchoolDrain.new()
const Ravine = preload("res://way/farangi.gd")
# Story spots stand at named places on the player map. Heights come from the ground.
const MAP: = Vector3(PineForestBase.MAP_OFFSET.x, 0, PineForestBase.MAP_OFFSET.z)
const CAMP: = MAP + Vector3(275, 0, 301)      # Fylakas, the ranger station
const TOWER: = MAP + Vector3(286, 86, 37)      # Pyrgos, the radio tower
const REPAIR_AT: = MAP + Vector3(281, 86, 41)
const PARTS: Array[Vector3] = [
	MAP + Vector3(262, 0, 352), MAP + Vector3(182, 0, 340), MAP + Vector3(242, 0, 388), 
	MAP + Vector3(160, 0, 105), MAP + Vector3(380, 0, 306), 
]


var game: Node
var lines: Dictionary = {}
var jones: Player
var fade: ColorRect
var card: PanelContainer
var speaker_label: Label
var line_label: Label
var choice_box: GridContainer
const GUIDE_SIZE:=9
var tutorial_card: PanelContainer
var tutorial_label: Label
var tutorial_next: Button
var tutorial_origin: Vector3 = Vector3.INF
var bar_wrap: Control
var bar: ProgressBar
var bar_label: Label
var lights: Array[OmniLight3D] = []
var part_nodes: Array[Node3D] = []
var _hp: = -1.0
var _hold: = false
var _cut_t: = 0.0
var _dialogue_kind: = ""


static func attach(game: Node) -> void :
	if game == null or game.get("run") == null or game.run.is_empty():
		return
	if game.get_node_or_null("ForestStory") != null:
		var existing = game.get_node("ForestStory")
		if existing.dialogue_light: existing.dialogue_light.visible=false
		existing._clear_guide_route()
		existing.tutorial_origin=Vector3.INF
		existing.announced = -1
		existing._spawn_jones()
		existing._clear_choices()
		existing.route_refresh = 0
		existing.cooldown = 0
		existing.actor.visible = false
		existing.beacon.visible = int(ensure(game.run).chapter) >= 6
		existing.card.visible = false
		existing.choice_box.visible = false
		existing.hazards.clear()
		existing._cut_t = 0
		existing._dialogue_kind = ""
		existing.fade.visible=false
		game.remove_meta("forest_lock")
		game.remove_meta("forest_cam")
		# A loaded game always starts outdoors.
		game.remove_meta("jones_lab")
		game.remove_meta("school_drain")
		existing.lab.visible=false
		existing.drain.visible=false
		if StoryState.has_watch(game.run): existing._begin_after_opening()
		return
	ensure(game.run)
	if str(ensure(game.run).step) == "done":
		return
	var node: = ForestStory.new()
	node.name = "ForestStory"
	node.game = game
	game.add_child(node)


static func begin_after_opening(game: Node) -> void :
	var node: = _node(game)
	if node == null:
		return
	node._begin_after_opening()


static func objective(game: Node) -> String:
	if game == null or game.get("run") == null or game.run.is_empty():
		return ""
	var st: Dictionary = ensure(game.run)
	if st.step in ["campaign","complete"]: return ""
	var lines: = _read_lines()
	match str(st.step):
		"generator":
			return str(lines.get("generator", "Start the generator"))
		"radio":
			return "%s %d/5" % [str(lines.get("parts", "Radio parts")), int(st.parts)]
		"repair":
			return str(lines.get("repair_prompt", "Hold to repair the tower"))
		"signal":
			return str(lines.get("signal", "Follow the signal"))
		_:
			return ""


static func prompt(game: Node) -> String:
	var node: = _node(game)
	if node == null:
		return ""
	return node._prompt()


static func interact(game: Node) -> bool:
	var node: = _node(game)
	if node == null:
		return false
	return node._interact()


static func ensure(run: Dictionary) -> Dictionary:
	var raw: Variant = run.get("forest_story", null)
	var st: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var fresh: = raw == null
	if fresh and StoryState.has_watch(run):
		st["step"] = "campaign"
	st["step"] = str(st.get("step", "pending"))
	st.chapter = clampi(int(st.get("chapter",0)),0,10)
	st.count = maxi(0,int(st.get("count",0)))
	if st.step in ["generator","radio","repair","signal","done"]:
		st.chapter = {"generator":5,"radio":7,"repair":9,"signal":10,"done":0}[st.step]
		st.count = 0
		st.step = "campaign"
	if st.step == "complete" or (st.chapter == 10 and st.step != "cutscene"):
		st.step = "complete"
		st.chapter = 10
	if st.chapter >= 5:
		st.lusth_rescued = true
		st.food_truck_known = true
	if st.chapter >= 6:
		st.generator_unlocked = true
	if st.chapter >= 7:
		st.radio_heard = true
		st.radio_unlocked = true
	if st.chapter >= 8:
		st.school_known = true
	if st.chapter >= 4:
		st.jones_departed = true
	if st.step == "campaign":
		st.count = mini(st.count, GOALS[st.chapter]-1)
		if st.chapter == 9:
			st.wave_kills = clampi(int(st.get("wave_kills",0)),0,3+st.count)
	st["pistol"] = bool(st.get("pistol", false))
	st["fists"] = bool(st.get("fists", false))
	st["parts"] = clampi(int(st.get("parts", 0)), 0, 5)
	var got: Array = []
	var prev: Variant = st.get("got", [])
	for i in 5:
		var on: = false
		if typeof(prev) == TYPE_ARRAY and i < prev.size():
			on = bool(prev[i])
		got.append(on)
	st["got"] = got
	st["repair"] = clampf(float(st.get("repair", 0.0)), 0.0, 1.0)
	# Keep the old seven-step guide at the same lesson after inserting
	# two scavenging lessons. Completed and skipped guides stay closed.
	var lesson:=int(st.get("tutorial_stage",0))
	if not st.get("supply_guide",false):
		if lesson>=2:lesson+=2
		st.supply_guide=true
	st.tutorial_stage=clampi(lesson,0,GUIDE_SIZE)
	run["forest_story"] = st
	return st


static func self_check() -> bool:
	var lines: = _read_lines()
	if lines.is_empty() or not lines.has("choices") or lines.has("wake"):
		return false
	var run: = {"day": 1}
	var st: = ensure(run)
	if str(st.step) != "pending":
		return false
	st.step = "radio"
	st.parts = 5
	if objective_from(st, lines) != "Radio parts 5/5":
		return false
	var old: = {"day": 3, "look_chosen": true}
	# A save from before the watch handoff meets Jones first. One with the watch carries on.
	if str(ensure(old).step) != "pending":
		return false
	var met: = {"day": 3, "story": {"watch": true}}
	if str(ensure(met).step) != "campaign":
		return false
	return true


static func objective_from(st: Dictionary, lines: Dictionary) -> String:
	if str(st.step) != "radio":
		return ""
	return "%s %d/5" % [str(lines.get("parts", "Radio parts")), int(st.parts)]


static func _read_lines() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _node(game: Node) -> ForestStory:
	if game == null:
		return null
	return game.get_node_or_null("ForestStory") as ForestStory


func _ready() -> void :
	lab.game=game
	game.add_child(lab)
	drain.game=game
	game.add_child(drain)
	var cage:Node3D=Ravine.LIFT.instantiate()
	cage.name="MineLift"
	lab.add_child(cage)
	cage.position=Vector3(-6,9.02,0)*lab.SCALE
	cage.rotation.y=PI/2
	Ravine.finish_cage(cage)
	lines = _read_lines()
	ensure(game.run)
	_build_ui()
	_place_world()
	_spawn_jones()
	if jones:
		jones.visible = false
	var char_shot: = OS.get_environment("BJ_CHAR_SHOT")
	if char_shot != "":
		_char_shot(char_shot)
		return
	var frame: = OS.get_environment("BJ_FOREST_FRAME")
	if frame != "":
		if jones:
			jones.visible = true
		_present_frame(frame)
	elif StoryState.has_watch(game.run):
		_begin_after_opening()


func _process(delta:float) -> void:
	var trading:bool=game.mode=="shop" and not game.shop_interior
	route_label.get_parent().visible = game.mode == "play" or trading
	if trading:food_truck.visible=true
	if shop_sign:shop_sign.visible=not trading
	if game.mode=="menu" and game.has_meta("jones_lab"):
		game.remove_meta("jones_lab")
		lab.visible=false
		game.player.floor_constant_speed=false
		game.ui.minimap.visible=true
	if game.mode=="menu" and (drain.visible or game.has_meta("school_drain")):
		game.remove_meta("school_drain")
		drain.visible=false
		game.ui.minimap.visible=true
	if game.mode != "play" or game.run.is_empty() or game.ui.loading_hold:
		if basement and game.mode == "menu":
			_leave_school()
		if route_label:
			route_label.visible = false
		if tutorial_card:
			_hide_guide()
		announced = -1
		return
	if game.has_meta("jones_lab") and not game.has_meta("riding_lift"):
		route_label.visible=false
		_hide_guide()
		game.ui.minimap.visible=false
		var display:=StoryDirector.of(game)._tracker
		display.visible=_dialogue_kind=="" and game.profile.settings.get("show_objective",true)
		display.text=["MIKLAT   /   REFUGE\nLeft • workbench     Right • stairs","MIKLAT   /   LABORATORY\nUse the east landing to change levels","MIKLAT   /   LOOKOUT\nWest landing • mine lift"][lab.floor_index()]
		return
	if game.has_meta("school_drain"):
		route_label.visible=false
		_hide_guide()
		game.ui.minimap.visible=false
		var sign_ := StoryDirector.of(game)._tracker
		sign_.visible=game.profile.settings.get("show_objective",true)
		sign_.text="STORM DRAIN\nWade through to the daylight"
		return
	if game.has_meta("riding_lift"):
		StoryDirector.of(game)._tracker.visible=false
		_hide_guide()
		return
	var st := ensure(game.run)
	if st.step == "pending" and _dialogue_kind == "":
		_open_dialogue("jones_intro")
	_tutorial_tick(st)
	if generator_model:
		generator_model.visible = _generator_shown(st)
	if jones:
		jones.visible = not bool(st.get("jones_departed", false)) and st.chapter <= 3 and st.step != "complete"
	if _dialogue_kind != "" or st.step != "campaign":
		route_label.visible = false
	if _dialogue_kind != "":
		StoryDirector.of(game)._tracker.visible = false
		return
	if st.step == "campaign" and (st.get("rendezvous",false) or (Ravine.active(game.run) and game.run.get("lift_open",false))):
		_mark_route(Ravine.LAIR, "Jones’s lair" if game.run.get("lift_open",false) else "Agent Jones")
		var status := StoryDirector.of(game)._tracker
		status.text = ("Enter the lair • Take the lookout lift" if game.run.get("lift_open",false) else "01/10  Wake the Dead\nReport to Jones at the lair") + trail_hint
		status.visible = game.profile.settings.get("show_objective",true)
		return
	if st.step == "campaign" and st.chapter == 3 and not bool(st.get("jones_departed", false)):
		_mark_route(_jones_site(), "Agent Jones")
		var tracker := StoryDirector.of(game)._tracker
		tracker.text = "03/10  Supplies Secured\nReturn to camp • Speak to Agent Jones" + trail_hint
		tracker.visible = game.profile.settings.get("show_objective",true)
		return
	if st.step == "complete":
		beacon.visible = true
		actor.visible=false
		food_truck.visible = not Ravine.active(game.run)
		lusth.visible = bool(st.get("lusth_rescued", false))
		var final_tracker := StoryDirector.of(game)._tracker
		var needs_school := not bool(game.run.get("school_passed", false))
		final_tracker.visible = needs_school and game.profile.settings.get("show_objective", true)
		if needs_school:
			_mark_route(SCHOOL, "Abandoned school")
			final_tracker.text = "Deep Forest secured\nFind the school • Open the flood valve" + trail_hint
	if st.step == "campaign" and not game.run.get("downed",false):
		_campaign(delta,st)
	elif st.step == "cutscene":
		_tick_cutscene(delta)

func _begin_after_opening() -> void :
	if jones:
		var st: Dictionary = ensure(game.run)
		jones.visible = not bool(st.get("jones_departed", false)) and st.chapter <= 3
	var step: = str(ensure(game.run).step)
	if step == "pending":
		_set_step("talk")
		_open_talk()
	else:
		_show_step(step)


func _open_talk() -> void :
	_look_at_camp()
	game.set_meta("forest_lock", true)
	# The opening conversation already covers the rescue. Resume directly into play.
	_clear_choices()
	choice_box.visible = false

	call_deferred("_finish_talk")


func _finish_talk() -> void :
	if game == null or typeof(game.get("run")) != TYPE_DICTIONARY:
		return
	if str(ensure(game.run).step) != "talk":
		return
	await _release_to_play()




func _release_to_play() -> void :
	var t0: = Time.get_ticks_msec()
	if fade:
		fade.visible = true
		fade.color = Color(0, 0, 0, 0)
		var tw: = create_tween()
		tw.tween_property(fade, "color:a", 1.0, 0.2)
		await tw.finished
	card.visible = false
	_jones_quiet()
	game.remove_meta("forest_cam")
	if game.has_method("_frame_camera"):
		game._frame_camera("play")
	if game.get("camera") and game.get("cam_pos") != null:
		game.camera.position = game.cam_pos
		game.cam_look = game.cam_target
		game.camera.look_at(game.cam_look)
	if game.has_method("_warm_play_forest"):
		await game._warm_play_forest()
	for _i in 4:
		await get_tree().process_frame
	print("forest_story: release_to_play %d ms" % (Time.get_ticks_msec() - t0))
	if fade:
		var tw2: = create_tween()
		tw2.tween_property(fade, "color:a", 0.0, 0.3)
		await tw2.finished
		fade.visible = false
	game.remove_meta("forest_lock")
	_set_step("campaign")
	_save()


func _show_step(step: String) -> void :
	match step:
		"talk":
			_open_talk()
		"campaign":
			card.visible = false
			_jones_quiet()
			game.remove_meta("forest_lock")
			game.remove_meta("forest_cam")
		"cutscene":
			_start_cutscene()
		"done":
			card.visible = false
			_jones_quiet()


const SCHOOL := MAP + Vector3(65.08, -9.8, 404.9)      # the door; the building is in way/park_sites.gd
var basement: Node3D
var school_floor := 0

func _school_room(level: int) -> void:
	if basement:
		basement.queue_free()
	basement = Node3D.new()
	basement.name = "SchoolBasement"
	game.add_child(basement)
	school_floor = level
	drain.visible = level == 3
	game.ui.visible = false
	if level == 3:
		var open := bool(game.run.get("school_passed",false))
		drain.set_level(SchoolDrain.DRAINED if open else SchoolDrain.FULL)
		_drain_shot(open)
	else:
		var origin := SCHOOL - Vector3.UP * (24 + level * 4)
		basement.position = origin
		var shot:=stage_school_floor(basement,level)
		_hold_shot(origin+shot[0],origin+shot[1])
	_open_dialogue("school")

static func stage_school_floor(room:Node3D,level:int)->Array[Vector3]:
	var archive:=level==2
	var scene:=preload("res://way/frontier/cold-war-bunker-control-room.glb") if archive else preload("res://assets/env/models/tevy/classroom.glb")
	room.add_child(scene.instantiate())
	if not archive:SetPiece.weather(room,Color(.38,.4,.37))
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(0,2.4,0)
	lamp.omni_range=6 if archive else 10
	lamp.light_energy=.85 if archive else .68
	lamp.light_color=Color("bcced5") if archive else Color("ffd69a")
	room.add_child(lamp)
	if archive:return [Vector3(1.1,1.65,1.55),Vector3(-.45,1.15,-1.7)]
	return [Vector3(-2.6,2.5,3.4),Vector3(-1.5,.3,-2.6)]

func _hold_shot(eye:Vector3, focus:Vector3) -> void:
	game.set_meta("forest_cam", [eye, focus])
	game.camera.position = eye
	game.cam_look = focus
	game.camera.look_at(focus)

# The valve above the floodwater, or the drain that the falling water uncovers.
func _drain_shot(open:bool) -> void:
	if open: _hold_shot(SchoolDrain.ORIGIN+Vector3(.9,2.5,-2.2),SchoolDrain.ORIGIN+Vector3(0,1.3,7))
	else: _hold_shot(SchoolDrain.ORIGIN+Vector3(3.6,3.45,2.6),SchoolDrain.ORIGIN+Vector3(-2,2.7,-1.9))

func _wade_in() -> void:
	_leave_school()
	drain.enter()

func _through_dark(move:Callable) -> void:
	if game.has_meta("forest_lock"): return
	game.set_meta("forest_lock",true)
	fade.visible=true
	fade.color=Color.TRANSPARENT
	var dim := create_tween()
	dim.tween_property(fade,"color:a",1.0,.35)
	await dim.finished
	game.remove_meta("forest_lock")
	move.call()
	_save()
	var lift := create_tween()
	lift.tween_property(fade,"color:a",0.0,.5)
	await lift.finished
	fade.visible=false

func _leave_school() -> void:
	if basement:
		basement.queue_free()
		basement = null
	drain.visible = game.has_meta("school_drain")
	game.remove_meta("forest_cam")
	game.ui.visible = true
	game._frame_camera("play")
	game.camera.position = game.cam_pos
	game.cam_look = game.cam_target
	_close_dialogue()

func _open_demo_end() -> void:
	ensure(game.run).demo_end_seen = true
	_save()
	var title := Label.new()
	title.name = "DemoTitle"
	title.text = "BAD JUJU"
	title.add_theme_font_override("font",speaker_label.get_theme_font("font"))
	title.add_theme_font_size_override("font_size",56 if get_viewport().get_visible_rect().size.x < 500 else 96)
	title.add_theme_color_override("font_color",OmjIntro.C_GLOW)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.anchor_bottom = .6
	fade.add_child(title)
	fade.color = Color(0,0,0,.88)
	fade.visible = true
	_open_dialogue("demo_end")

func _close_demo_end(to_menu:bool) -> void:
	fade.visible = false
	fade.get_node("DemoTitle").queue_free()
	_close_dialogue()
	if to_menu: game._quit_to_menu()

func _inspect_school() -> void:
	var st := ensure(game.run)
	st.school_searched = maxi(int(st.get("school_searched",0)), school_floor)
	if school_floor == 3:
		game.on_school_passed()
		game._update_markers()
		_drain_shot(true)
		drain.lower()
	_save()
	_show_dialogue_root()

func _generator_shown(st:Dictionary) -> bool:
	return int(st.chapter) >= 5 and not Ravine.active(game.run)

func _can_wait(st:Dictionary) -> bool:
	if st.step != "campaign" or st.chapter != 6 or not st.get("radio_heard",false): return false
	if game.cycle.phase != "day" or game.player.position.distance_to(game.world.on_terrain(CAMP)) > 6: return false
	return _near(6,0) and _wait_threats()==0

func _wait_threats()->int:
	var threats:=0
	for z in game.zombies:
		if not z.dead and z.position.distance_squared_to(game.player.position)<256.0:
			threats+=1
	return threats

func _camp_day_hint()->String:
	if not _near(6,0) or game.player.position.distance_to(game.world.on_terrain(CAMP))>6:
		return "Reach camp to wait for nightfall"
	var threats:=_wait_threats()
	if threats>0:return "Clear %d infected within 16 m to wait"%threats
	return "Wait here or explore until nightfall"

func _wait_for_night() -> void:
	game.set_meta("forest_lock",true)
	fade.visible=true
	fade.color=Color.TRANSPARENT
	var dim:=create_tween()
	dim.tween_property(fade,"color:a",1.0,.6)
	await dim.finished
	game.cycle.t=game.cycle.length()-1.0
	await get_tree().create_timer(1.2).timeout
	var lift:=create_tween()
	lift.tween_property(fade,"color:a",0.0,.8)
	await lift.finished
	fade.visible=false
	game.remove_meta("forest_lock")
	_save()

func _jones_site() -> Vector3:
	if not Ravine.active(game.run): return CAMP
	var st := ensure(game.run)
	return Ravine.WRECK if st.chapter == 0 and not st.get("rendezvous",false) else Ravine.LAIR

func _prompt() -> String:
	var st := ensure(game.run)
	if _dialogue_kind != "":
		return ""
	if game.has_meta("jones_lab"):return lab.prompt()
	if game.has_meta("school_drain"):return drain.prompt()
	if game.run.get("school_passed",false) and st.step=="complete" and Land.plan(game.player.position).distance_to(Marsh.OUTFALL)<3.2:
		return "Enter the storm drain"
	if Ravine.active(game.run) and game.player.position.distance_to(Ravine.LAIR)<5.0:
		if st.get("rendezvous",false):return "Report to Jones"
		if st.chapter==3 and not st.get("jones_departed",false):return "Bring the parts to Jones"
		if st.chapter>=1:return "Enter Jones’s lair"
	if game.run.get("lift_open",false) and not Ravine.active(game.run):
		var landing := Ravine.LAIR if Ravine.active(game.run) else Ravine.TOP
		if game.player.position.distance_to(game.world.on_terrain(landing)) < 5:
			return "Ride mine lift"
	if st.get("rendezvous",false) and game.player.position.distance_to(Ravine.LAIR)<5:
		return "Report to Jones"
	if st.get("school_known",false) and game.player.position.distance_to(SCHOOL) <= 3.2 and game.player.position.z >= SCHOOL.z-2.8:
		return "Enter abandoned school"
	if st.step == "campaign" and st.chapter == 3 and not bool(st.get("jones_departed", false)) :
		return "Speak to Agent Jones" if game.player.position.distance_to(_jones_site()) < 6.0 else ""
	if bool(st.get("lusth_rescued", false)) and game.player.position.distance_to(FOOD_TRUCK + Vector3(2.5, 0, 2.0)) < 3.0:
		return "Talk to Lusth"
	if bool(st.get("food_truck_known", false)) and game.player.position.distance_to(FOOD_TRUCK) < 5.0:
		return "Enter food truck gun shop"
	if st.step == "campaign" and _near(st.chapter,st.count):
		if _can_wait(st): return "Wait for nightfall"
		return _action(st.chapter,st.count)
	return ""

func _interact() -> bool:
	if _dialogue_kind != "":
		return true
	if game.has_meta("jones_lab"):
		match lab.prompt():
			"Leave Jones’s lair":
				lab.leave()
				_spawn_jones()
				if ensure(game.run).get("jones_departed",false): jones.visible=false
				_save()
			"Inspect specimens":_open_dialogue("specimens")
			"Examine clock":_open_dialogue("clock")
			"Army archive":_open_dialogue("archive")
			"Talk to Jones":_open_dialogue("jones_social")
			"Rest • Save • Craft":_open_dialogue("workbench")
			"Use catwalk access","Lift controls":_open_dialogue("decks")
		return true
	if game.has_meta("school_drain"):
		if _prompt()!="": _through_dark(drain.leave.bind(_prompt()=="Wade out to the swamp"))
		return true
	if _prompt()=="Enter the storm drain":
		_through_dark(drain.enter.bind(true))
		return true
	if _prompt() in ["Enter Jones’s lair","Report to Jones","Bring the parts to Jones"]:
		var entry:=_prompt()
		lab.enter()
		jones.position=lab.ORIGIN+lab.JONES*lab.SCALE
		jones.face(game.player.position)
		if entry=="Report to Jones":_open_dialogue("jones_evac")
		elif entry=="Bring the parts to Jones":_open_dialogue("jones_departure")
		return true
	if _prompt() == "Ride mine lift":
		_ride_lift()
		return true
	if _prompt() == "Report to Jones":
		_open_dialogue("jones_evac")
		return true
	if _prompt() == "Enter abandoned school":
		_school_room(1)
		return true
	if _prompt() == "Speak to Agent Jones":
		_open_dialogue("jones_departure")
		return true
	if _prompt() == "Wait for nightfall":
		_wait_for_night()
		return true
	if _prompt() == "Talk to Lusth":
		_open_dialogue("lusth_social")
		return true
	if _prompt() == "Enter food truck gun shop":
		game._shop_return = {"pos": game.player.position, "rot": game.player.rotation}
		game._enter_shop()
		return true
	var st := ensure(game.run)
	if st.chapter == 3 and not st.get("jones_departed",false):
		return false
	return _search()

func _start_cutscene() -> void :
	_cut_t = 0.0
	_set_step("cutscene")
	game.set_meta("forest_lock", true)
	var eye: = REPAIR_AT + Vector3(8, 3.2, 7)
	game.set_meta("forest_cam", [eye, TOWER + Vector3(0, 5, 0)])
	for lamp in lights:
		lamp.light_energy = 0.2
	speaker_label.text = "RADIO • LAST TRANSMISSION"
	line_label.text = Case.CALL[0]
	card.visible = true
	game.audio.play("radio_static",TOWER,-6,0.0)
	choice_box.visible = false


func _tick_cutscene(delta: float) -> void :
	_cut_t += delta
	var on: = _cut_t < 4.2
	var flicker: = 1.4 + sin(_cut_t * 28.0) * 0.6 if on else 0.0
	for i in lights.size():
		lights[i].light_energy = flicker if on and (i == 0 or sin(_cut_t * 40.0 + float(i)) > 0.0) else 0.0
	var beat := mini(6,int(_cut_t / 3.2))
	line_label.text = Case.CALL[beat]
	if beat >= 4:
		var rise := minf(1.0,(_cut_t-12.8)/7.0)
		game.set_meta("forest_cam",[REPAIR_AT+Vector3(8,3.2+rise*24,7+12*rise),TOWER+Vector3(0,5,-rise*16)])
		if _cut_t-delta < 12.8: game.audio.play("siren",null,-9,0.0)
	if _cut_t >= 22.4 and ensure(game.run).step == "cutscene":
		for lamp in lights:
			lamp.light_energy = 0.0
		card.visible = false
		_jones_quiet()
		game.remove_meta("forest_lock")
		game.remove_meta("forest_cam")
		_set_step("complete")
		game.ui.flash_banner("Deep Forest secured")
		game.ui.toast("Free roam • Deep Forest remains open. New evidence in your journal.")
		_save()
		if game.audio and game.audio.has_method("play"):
			game.audio.play("radio_static", TOWER, -4, 0.0)


func _char_shot(which: String) -> void :
	fade.visible = false
	card.visible = false
	if jones:
		jones.visible = which == "jones"
	if which == "female" and game.player:
		game.player.apply_look({"body": 1, "tone": 1, "hair": 0, "hair_color": 1, "eyes": 0, "shirt_color": 0, "pants_color": 0})
	if which == "pistol" and game.player:
		game.run.weapon = "pistol"
		game.run.pistol_owned = true
		game.run.gun = "pistol"
		game.run.guns = ["pistol"]
		if game.player.avatar:
			game.player.avatar.hold("gun", "pistol", false, "")
	if which == "jones" and jones and jones.avatar:
		jones.avatar.set_talk("talk")
	var focus: Vector3 = CAMP + Vector3(0, 1.1, 0)
	var cam_from: = focus + Vector3(2.4, 0.6, 3.2)
	if which == "jones" and jones:
		focus = jones.position + Vector3(0, 1.25, 0)

		var fwd: = jones.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() < 0.01:
			fwd = Vector3(0, 0, 1)
		cam_from = focus + fwd.normalized() * 2.8 + Vector3(0, 0.35, 0)
	elif game.player:
		focus = game.player.position + Vector3(0, 1.1, 0)
		cam_from = focus + Vector3(2.4, 0.6, 3.2)
	game.set_meta("forest_cam", [cam_from, focus])
	game.set_meta("forest_lock", true)
	if str(game.get("shot_path")) != "":
		get_tree().create_timer(0.8).timeout.connect( func():
			if game.has_method("_take_shot"):
				game._take_shot(str(game.shot_path), true)
		)


func _present_frame(frame: String) -> void :
	fade.visible = false
	match frame:
		"talk":
			_set_step("talk")
			_open_talk()
		"parts":
			_set_step("radio")
			card.visible = false
			if game.player:
				game.player.position = PARTS[0] + Vector3(3.5, 0, 3.5)
			game.set_meta("forest_cam", [PARTS[0] + Vector3(7, 2.2, 6), PARTS[0] + Vector3(0, 0.6, 0)])
		"repair":
			_set_step("repair")
			ensure(game.run).repair = 0.45
			ensure(game.run).parts = 5
			bar_wrap.visible = true
			bar.value = 45
			bar_label.text = str(lines.get("repairing", ""))
			card.visible = false
			if game.player:
				game.player.position = REPAIR_AT
			game.set_meta("forest_cam", [REPAIR_AT + Vector3(5, 2.0, 4), TOWER + Vector3(0, 3, 0)])
		"cutscene":
			_set_step("cutscene")
			_cut_t = 1.2
			var eye: = REPAIR_AT + Vector3(9, 4, 8)
			game.set_meta("forest_cam", [eye, TOWER + Vector3(0, 6, 0)])
			game.set_meta("forest_lock", true)
			for lamp in lights:
				lamp.light_energy = 2.2
			line_label.text = str(lines.get("pilot", ""))
			card.visible = true
	if str(game.get("shot_path")) != "":
		get_tree().create_timer(0.8).timeout.connect( func():
			if game.has_method("_take_shot"):
				game._take_shot(str(game.shot_path), true)
		)


func _place_world() -> void :
	var root: = Node3D.new()
	root.name = "ForestStoryProps"
	route_label = Label3D.new()
	route_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	route_label.font_size = 42
	route_label.pixel_size = 0.0045
	route_label.modulate = Color("ffcf83")
	route_label.no_depth_test = true
	route_label.visible = false
	root.add_child(route_label)
	game.add_child(root)
	generator_model = _mesh(root, "factory/machine", "StoryGenerator", CAMP + Vector3(6.2, 0, -3.4), 0.4, 0.75)
	generator_model.visible = _generator_shown(ensure(game.run))
	if generator_model.mesh:
		var casing := Cc0Surfaces.copy("rusty_metal")
		casing.albedo_color = Color("6d7462")
		generator_model.material_override = casing
	beacon = OmniLight3D.new()
	beacon.position = GEN + Vector3.UP * 2
	beacon.light_color = Color("ffb45e")
	beacon.omni_range = 9
	root.add_child(beacon)
	beacon.visible = false
	actor = preload("res://assets/cc0/models/wooden_crate_01/wooden_crate_01_1k.gltf").instantiate()
	actor.name = "Evidence"
	actor.position = PACK
	root.add_child(actor)
	actor.visible = false
	lusth = Player.new()
	lusth.name = "Lusth"
	lusth.collision_layer = 0
	lusth.collision_mask = 0
	root.add_child(lusth)
	lusth.setup()
	lusth.apply_look({"body": 0, "tone": 3, "hair": 1, "shirt_color": 2, "pants_color": 1})
	lusth.position = PACK + Vector3(1.2, 0, 0)
	var lusth_name: = Label3D.new()
	lusth_name.text = "LUSTH"
	lusth_name.position = Vector3(0, 2.15, 0)
	lusth.add_child(lusth_name)
	lusth.visible = false
	food_truck = Node3D.new()
	food_truck.name = "HotMealsGunShop"
	food_truck.position = Vector3(FOOD_TRUCK.x,0,FOOD_TRUCK.z)
	food_truck.add_to_group("map_safe_ground")
	food_truck.set_meta("radius", 9.0)
	root.add_child(food_truck)
	var trailer:=_mesh(food_truck, "quaternius/sushi-truck", "FoodTruck", Vector3.ZERO, PI * 0.5, 0.7)
	if trailer.mesh:
		for i in trailer.mesh.get_surface_count():
			var mat:=trailer.get_active_material(i) as StandardMaterial3D
			if mat:
				var enamel:StandardMaterial3D=mat.duplicate()
				enamel.albedo_color *= Color(.39,.32,.29)
				trailer.set_surface_override_material(i,enamel)
		trailer.create_trimesh_collision()
	shop_sign = Label3D.new()
	shop_sign.text = "LUSTH’S   /   GUNS + AMMO"
	shop_sign.position = Vector3(0, 3.5, 0)
	shop_sign.visibility_range_end=38
	shop_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shop_sign.font_size = 38
	food_truck.add_child(shop_sign)
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("ffc58a")
	lamp.position=Vector3(0,2.7,1.8)
	lamp.light_energy=3
	lamp.omni_range=7
	food_truck.add_child(lamp)
	food_truck.visible = false
	_mesh(root,"survival/signpost","Quarantine",NEST+Vector3(4,0,-3),0.3,1.4)
	var warning := Label3D.new()
	warning.text = "ARMY SURVEY  /  06\nWATER UNSAFE"
	warning.position = NEST+Vector3(4,1.7,-2.9)
	warning.rotation.y=0.3
	warning.font_size=22
	warning.modulate = Color("e9bd75")
	warning.visibility_range_end = 9
	root.add_child(warning)
	for prop in root.get_children():
		if prop != route_label:
			var offset:float = prop.position.y
			prop.position = game.world.on_terrain(prop.position) + Vector3.UP * offset

func _mesh(parent: Node3D, key: String, node_name: String, at: Vector3, yaw: float, scale: float) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = EnvAssets.mesh(key)
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * scale
	parent.add_child(mi)
	return mi


func _jones_say(text: String) -> void :
	line_label.text = text
	card.visible = true
	if jones and jones.visible:
		jones.set_talk("talk")


func _jones_quiet() -> void :
	if jones:
		jones.set_talk("")


func _spawn_jones() -> void :
	jones = StoryDirector.of(game).omj
	if jones == null:
		return

	jones.position = game._free_forest_point(_jones_site() + Vector3(-3, 0, 0.2))
	jones.face(game.player.position)
	jones.visible = true


func _look_at_camp() -> void :
	var eye: = CAMP + Vector3(5.2, 1.7, 4.6)
	game.set_meta("forest_cam", [eye, CAMP + Vector3(0.6, 1.0, 0.2)])


func _build_ui() -> void :
	var layer: = CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.visible = false
	layer.add_child(fade)
	card = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var half_width: float = PortraitFit.story_width(vp) * 0.5
	card.offset_left = -half_width
	card.offset_right = half_width
	card.offset_bottom = -12.0 if vp.x < 500 else -28.0
	card.offset_top = card.offset_bottom
	card.add_theme_stylebox_override("panel", _story_box(OmjIntro.C_BG, OmjIntro.C_EDGE, 12))
	card.visible = false
	layer.add_child(card)
	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	speaker_label = Label.new()
	var font: Font = load(OmjIntro.FONT_PATH) if ResourceLoader.exists(OmjIntro.FONT_PATH) else null
	if font:
		speaker_label.add_theme_font_override("font", font)
	speaker_label.add_theme_font_size_override("font_size", 18)
	speaker_label.add_theme_color_override("font_color", OmjIntro.C_GLOW)
	box.add_child(speaker_label)
	line_label = Label.new()
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.custom_minimum_size = Vector2(half_width*2-40, 0)
	line_label.add_theme_font_size_override("font_size", 17 if vp.x < 500 else 22)
	line_label.add_theme_color_override("font_color", OmjIntro.C_TEXT)
	box.add_child(line_label)
	choice_box = GridContainer.new()
	choice_box.columns = 1 if vp.x < 500 else 2
	choice_box.add_theme_constant_override("h_separation", 8)
	choice_box.add_theme_constant_override("v_separation", 8)
	choice_box.visible = false
	box.add_child(choice_box)
	get_viewport().size_changed.connect(_fit_dialogue_card)
	tutorial_card = PanelContainer.new()
	tutorial_card.add_theme_stylebox_override("panel", _story_box(OmjIntro.C_BG, OmjIntro.C_EDGE, 10))
	tutorial_card.visible = false
	layer.add_child(tutorial_card)
	var tutorial_box := VBoxContainer.new()
	tutorial_box.add_theme_constant_override("separation", 6)
	tutorial_card.add_child(tutorial_box)
	tutorial_label = Label.new()
	tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_label.add_theme_color_override("font_color", OmjIntro.C_TEXT)
	tutorial_label.add_theme_font_size_override("font_size", 16)
	tutorial_box.add_child(tutorial_label)
	var tutorial_actions := HBoxContainer.new()
	tutorial_box.add_child(tutorial_actions)
	tutorial_next = Button.new()
	tutorial_next.text = "Next"
	tutorial_next.pressed.connect(_tutorial_advance)
	tutorial_actions.add_child(tutorial_next)
	var tutorial_skip := Button.new()
	tutorial_skip.text = "Skip tutorial"
	tutorial_skip.pressed.connect(_tutorial_skip)
	tutorial_actions.add_child(tutorial_skip)
	bar_wrap = VBoxContainer.new()
	bar_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar_wrap.offset_left = -160
	bar_wrap.offset_right = 160
	bar_wrap.offset_top = -120
	bar_wrap.offset_bottom = -64
	bar_wrap.visible = false
	layer.add_child(bar_wrap)
	_fit_dialogue_card()
	bar_label = Label.new()
	bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_wrap.add_child(bar_label)
	bar = ProgressBar.new()
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(300, 16)
	bar_wrap.add_child(bar)
	if game.ui and game.ui.interact_btn:
		game.ui.interact_btn.button_down.connect( func(): _hold = true)
		game.ui.interact_btn.button_up.connect( func(): _hold = false)


func _story_box(bg: Color, edge: Color, pad: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(OmjIntro.C_GLOW, 0.25)
	s.shadow_size = 6
	return s


func _fit_dialogue_card() -> void:
	if card == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var w: float = PortraitFit.story_width(vp)
	card.offset_left = -w * 0.5
	card.offset_right = w * 0.5
	card.offset_bottom = -12.0 if vp.x < 500 else -28.0
	card.offset_top = card.offset_bottom
	line_label.custom_minimum_size.x = maxf(140.0, w - 40.0)
	choice_box.columns = 1 if vp.x < 500 else 2


var guide_cache:LootMarker

func _clear_guide_route() -> void:
	if is_instance_valid(guide_cache) and not game.run.has("supply_pin") and game.ui.minimap.supply_target==guide_cache.position:
		game.ui.minimap.supply_target=Vector3.INF
	guide_cache=null

func _guide_to_cache() -> void:
	# Loose drops and unnamed containers do not create journal entries.
	if not is_instance_valid(guide_cache) or not game.loot._same_region(guide_cache):
		_clear_guide_route()
		var nearest:=INF
		for marker:LootMarker in game.loot._loot_markers():
			if marker.cache_name.is_empty():continue
			if marker.searched_day>=0 and not marker.contents.any(func(f):return not f.get("stored",false)):continue
			if not game.loot._same_region(marker):continue
			var distance:float=game.player.position.distance_squared_to(marker.position)
			if distance<nearest:
				nearest=distance
				guide_cache=marker
	if not is_instance_valid(guide_cache):return
	if guide_cache.searched_day>=0 and not guide_cache.contents.any(func(f):return not f.get("stored",false)):
		_clear_guide_route()
		return
	if not game.run.has("supply_pin") and game.ui.minimap.supply_target!=guide_cache.position:
		game.ui.minimap.supply_target=guide_cache.position


func _hide_guide() -> void:
	tutorial_card.visible=false
	game.ui.play_hud.guide_up=false

func _tutorial_tick(st: Dictionary) -> void:
	if tutorial_card == null:
		return
	var stage: int = int(st.tutorial_stage)
	tutorial_card.visible = stage < GUIDE_SIZE and not game.ui.play_hud.urgent_notice() and not game.ui.loot_panel.visible and st.step == "campaign" and _dialogue_kind == "" and game.mode == "play" and not game.ui.loading_hold and not game.ui.more_open
	game.ui.play_hud.guide_up = tutorial_card.visible
	if not tutorial_card.visible:
		return
	var strip: Rect2 = game.ui.play_hud.top_strip()
	tutorial_card.position = strip.position
	tutorial_card.size = Vector2(strip.size.x, 0)
	var touch: bool = game.ui.touch_controls
	var hints: Array[String] = [
		"Push the stick to move along the trail." if touch else "Move along the trail with W A S D.",
		"Push the stick fully forward to sprint. Tap crouch to sneak past roamers." if touch else "Hold Shift to sprint. Press C to sneak past roamers.",
		"Walk up to a glowing crate. Choose “Take what fits” to avoid overloading your pack.",
		"Bag → Supplies → Routes. Pick a trip, then take fresh loot at the cyan ring." if touch else "I → Supplies → Routes. Pick a trip, then take fresh loot at the cyan ring.",
		"Face an infected up close. Hold the bat button to land a swing." if touch else "Face an infected up close. Hold left click or Space to land a swing.",
		"Defeat the nearby infected. The count is in the objective at the top left.",
		("Tap the button that appears" if touch else "Press E when a prompt appears") + " to use things. The arrow by the objective points the way.",
		"Orange marks your objective. Yellow rings show infected investigating noise. Break sight and move quietly.",
		"If you fall, recover your marked gear bag. Tap the gear icon to pause." if touch else "If you fall, recover your marked gear bag. Escape pauses the game."
	]
	# Keep existing saves on their original lesson order.
	var lesson:int=[0,4,5,1,2,3,6,7,8][stage] if st.get("combat_first",false) else stage
	tutorial_label.text = "FIELD GUIDE %d/%d  •  %s" % [stage + 1, GUIDE_SIZE, hints[lesson]]
	tutorial_next.text = "Got it" if stage >= 6 else "Next"
	if tutorial_origin == Vector3.INF:
		tutorial_origin = game.player.position
	var done: bool = false
	match lesson:
		0: done = game.player.position.distance_to(tutorial_origin) >= 3.0
		1: done = game.player.motion.sprinting
		2:
			done = st.get("collected_cache",false) or game.run.get("outings",{}).get("completed",0)>0
			if not done and not game.run.has("supply_pin"):_guide_to_cache()
			if not done and not game.run.has("supply_pin") and is_instance_valid(guide_cache):
				var metres:=roundi(game.player.position.distance_to(guide_cache.position))
				tutorial_label.text="FIELD GUIDE %d/%d  •  %s · %d m\nFollow the cyan ring. Choose “Take what fits”."%[stage+1,GUIDE_SIZE,guide_cache.cache_name,metres]
		3:
			var trips:Dictionary=game.run.get("outings",{})
			done=int(trips.get("completed",0))>0
			if not done and trips.has("active"):
				tutorial_label.text="FIELD GUIDE %d/%d  •  %s\nTake fresh loot there to unlock watch upgrades."%[stage+1,GUIDE_SIZE,trips.active.site]
		4: done = st.chapter>0 or st.count>0 or st.get("landed_melee",false)
		5: done = st.chapter >= 1 or st.get("rendezvous",false)
	if done:
		_tutorial_advance()


func _tutorial_advance() -> void:
	_clear_guide_route()
	if game == null or game.run.is_empty():
		return
	var st: Dictionary = ensure(game.run)
	st.tutorial_stage = mini(GUIDE_SIZE, int(st.tutorial_stage) + 1)
	if tutorial_card:
		_hide_guide()
	_save()


func _tutorial_skip() -> void:
	_clear_guide_route()
	if game == null or game.run.is_empty():
		return
	ensure(game.run).tutorial_stage = GUIDE_SIZE
	_hide_guide()
	_save()


func _clear_choices() -> void :
	for c in choice_box.get_children():
		choice_box.remove_child(c)
		c.queue_free()


func _near_part(p: Vector3) -> int:
	var got: Array = ensure(game.run).got
	for i in PARTS.size():
		if i < got.size() and bool(got[i]):
			continue
		if p.distance_to(PARTS[i]) <= PART_RANGE:
			return i
	return -1


func _near_repair(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(Vector2(REPAIR_AT.x, REPAIR_AT.z)) <= REPAIR_RANGE


func _set_step(step: String) -> void :
	ensure(game.run).step = step


func _save() -> void :
	if game.has_method("_save_run"):
		game._save_run()

const Case = preload("res://scripts/story/case_file.gd")
const TITLES = Case.TITLES
const BRIEF = Case.BRIEF
const TRUCK = MAP + Vector3(380,0,306)       # Telos, the parking lot at Road's End
const TRUCK2 = MAP + Vector3(262,0,353)      # the campsite south of the ranger station
const HELI = MAP + Vector3(160,0,106)        # Ptosi, the Fallen Bird
const GATE = CAMP + Vector3(0,0,-7)
const PACK = MAP + Vector3(182,0,340)        # Horvot, the Broken Walls
const FOOD_TRUCK = PineForestBase.MAP_OFFSET + Vector3(296,70,146)
const GEN = CAMP + Vector3(6,0,-3)
const NEST = MAP + Vector3(332,0,424)        # above Bolan, the Swallowing Hole
const GOALS = [2,5,2,2,4,2,1,5,7,3]
const CHAPTER_PAY = [100,150,200,250,350,450,550,700,950,1300]
var cooldown := 0.0
var beacon: OmniLight3D
var actor: Node3D
var lusth: Player
var food_truck: Node3D
var shop_sign: Label3D
var generator_model: Node3D
var announced := -1
var route_label: Label3D
var route_goal := Vector3.INF
var route_refresh := 0
var trail_hint := ""
var next_turn := Vector3.INF

func _target(i:int,n:int) -> Vector3:
	if Ravine.active(game.run):
		match i:
			0: return Ravine.WRECK
			1: return Ravine.EVAC
			2: return Ravine.SUPPLY if n == 0 else Ravine.MEDICAL
	match i:
		2: return TRUCK if n == 0 else TRUCK2
		3: return TRUCK2 if n == 0 else GATE
		4: return PACK
		5: return TRUCK if n == 0 else GEN
		7: return HELI+Vector3(-2.5,0,1) if n==4 else HELI
		8: return NEST
		9: return REPAIR_AT
	return CAMP

func _action(i:int,n:int) -> String:
	match i:
		2: return "Search supply truck" if n == 0 else "Search medical truck"
		3:
			if n==0: return "Salvage boards"
			var pieces:Array=game.run.get("defenses",[])
			for piece in pieces:
				if Vector2(piece.x-GATE.x,piece.z-GATE.z).length()<3: return "Reinforce existing barricade"
			return "Move nearest stakes to gate" if pieces.size()>=game.defenses.MAX_COUNT else "Build barricade"
		4: return "Rescue Lusth" if n == 3 else ""
		5: return "Siphon fuel" if n == 0 else "Refuel generator"
		7: return "Take black box + modules" if n == 4 else ""
	return ""

func _near(i:int,n:int) -> bool:
	var d:Vector3 = game.player.position - _target(i,n)
	if i==7 and n==4:return Vector2(d.x,d.z).length()<=2.65
	return Vector2(d.x,d.z).length() <= (7.0 if i == 7 else 4.5)

func _advance(st:Dictionary) -> void:
	var i := int(st.chapter)
	if i==0 and Ravine.active(game.run) and st.count==1 and not st.get("rendezvous",false):
		st.rendezvous=true
		_spawn_jones()
		_save()
		return
	st.erase("rendezvous")
	st.count += 1
	if st.count >= GOALS[i]:
		st.chapter += 1
		var payout: int = CHAPTER_PAY[i]
		game.profile.coins += payout
		if game.bot:
			game.bot.record("missions", payout)
		game.ui.toast("%s complete • +$%d" % [TITLES[i], payout] + (" · Medic pouch +4" if i==2 else ""))
		game._update_hud()
		if i == 5:
			st.generator_unlocked = true
			if generator_model:
				generator_model.visible = true
			game.ui.toast("Generator unlocked at camp")
		if i == 7:
			st.school_known = true
			game.ui.toast("School location added to map")
			game._update_markers()
		game.audio.play("mission_done",null,-8,0.0)
		st.wave_kills = 0
		st.count = 0
		cooldown = 0.0
		if st.chapter == 10:
			for z in game.zombies:
				if not z.dead and z.has_meta("escort"): z.kill()
			_start_cutscene()
	_save()

func _search() -> bool:
	var st := ensure(game.run)
	var i := int(st.chapter)
	var n := int(st.count)
	if st.step != "campaign" or _action(i,n).is_empty() or not _near(i,n):
		return false
	if i == 4 and n == 3:
		_open_dialogue("lusth")
		return true
	match i:
		2:
			if Ravine.active(game.run):
				st.lift_parts = n+1
				game.ui.toast("Lift relay · Ration pouch +6 capacity" if n==0 else "Lift fuse · Medic pouch +4 capacity")
			if n == 0: game.run.food += 3
			else:
				game.run.medicine += 2
				game.run.ammo_reserve += 24
		3:
			st.boards = n == 0
			if n == 1:
				var pieces:Array = game.run.get("defenses",[])
				var existing := false
				for piece in pieces:
					if Vector2(piece.x-GATE.x,piece.z-GATE.z).length() < 3:
						piece.hp = maxf(120,piece.hp)
						existing = true
						break
				if not existing:
					if pieces.size() >= game.defenses.MAX_COUNT:
						var nearest:Dictionary = pieces[0]
						for piece in pieces:
							if Vector2(piece.x-GATE.x,piece.z-GATE.z).length()<Vector2(nearest.x-GATE.x,nearest.z-GATE.z).length(): nearest=piece
						nearest.x=GATE.x
						nearest.z=GATE.z
						nearest.hp=maxf(120,nearest.hp)
					else:
						pieces.append({"x":GATE.x,"z":GATE.z,"hp":120.0})
				game.run.defenses = pieces
				game.defenses.rebuild()
		5: st.fuel_can = n == 0
		7:
			st.parts = 5
			st.black_box = true
	_advance(st)
	return true


func _dialogue_choice(label: String, callback: Callable) -> void:
	var button: = Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16 if get_viewport().get_visible_rect().size.x < 500 else 20)
	button.add_theme_color_override("font_color", OmjIntro.C_TEXT)
	button.add_theme_color_override("font_hover_color", OmjIntro.C_GLOW)
	button.add_theme_stylebox_override("normal", _story_box(Color(0.03, 0.07, 0.04, 0.95), Color(OmjIntro.C_EDGE, 0.55), 10))
	button.add_theme_stylebox_override("hover", _story_box(Color(0.05, 0.12, 0.06, 0.95), OmjIntro.C_EDGE, 10))
	button.add_theme_stylebox_override("pressed", _story_box(Color(0.08, 0.2, 0.1, 0.95), OmjIntro.C_GLOW, 10))
	button.pressed.connect(callback)
	choice_box.add_child(button)
	choice_box.visible = true


var dialogue_light:OmniLight3D

func _open_dialogue(kind: String) -> void:
	game.ui.visible = false
	_dialogue_kind = kind
	if game.has_meta("jones_lab"):lab.inspect(kind)
	game.set_meta("forest_lock", true)
	var subject: Node3D = null
	if kind in ["lusth", "lusth_social"]:
		subject = lusth
	elif kind in ["jones_intro","jones_departure","jones_evac","jones_social"]:
		subject = jones
	if is_instance_valid(subject) and is_instance_valid(game.player):
		if subject is Player: subject.face(game.player.global_position)
		var toward_player: Vector3 = game.player.global_position - subject.global_position
		toward_player.y = 0
		if toward_player.length_squared() < 0.01:
			toward_player = Vector3(0, 0, 1)
		toward_player = toward_player.normalized()
		var focus: Vector3 = subject.global_position + Vector3.UP * 1.45
		var side := toward_player.cross(Vector3.UP)
		var eye := focus + toward_player * 2.25 + Vector3.UP * .12
		if kind == "jones_intro":
			eye += side*.37
			focus += side*.34 - Vector3.UP*.13
		game.set_meta("forest_cam", [eye, focus])
		if not dialogue_light:
			dialogue_light=OmniLight3D.new()
			game.add_child(dialogue_light)
			dialogue_light.omni_range=4.0
			dialogue_light.light_color=Color("ffdfba")
			dialogue_light.light_energy=4.2
		dialogue_light.position=focus+toward_player*1.1-side*.55+Vector3.UP*.42
		dialogue_light.visible=true
	_show_dialogue_root()


func _show_dialogue_root() -> void:
	_clear_choices()
	card.visible = true
	match _dialogue_kind:
		"clock":
			speaker_label.text="MIKLAT   /   WALL CLOCK"
			line_label.text="The second hand ticks backwards. Scratched into the rim are four words. “Read the samples backwards.”"
			_dialogue_choice("Remember the instruction",_remember.bind("clock_seen"))
		"specimens":
			speaker_label.text="LAB NOTES   /   SWAMP WATER"
			line_label.text="Three jars from the Army convoy. Someone underlined the last digit of each tag.  07   12   14"
			_dialogue_choice("Record the tags",_remember.bind("samples_seen"))
		"archive":
			speaker_label.text="ARMY ARCHIVE   /   SEALED"
			if game.run.get("army_file",false):
				speaker_label.text="FIELD REPORT   /   DAY ZERO"
				line_label.text="Evacuation denied. Recover the seventh drum from the marsh. The men outside still answer to their names. Do not open the gate."
			elif game.run.get("clock_seen",false) and game.run.get("samples_seen",false):
				line_label.text="Three tumblers. The tag digits were 7, 2 and 4. Which combination?"
				_dialogue_choice("7 • 2 • 4",_dialogue_reply.bind("The latch holds. Think about the direction of the clock."))
				_dialogue_choice("4 • 2 • 7",_open_archive)
			else:
				line_label.text="A note covers the dial. “Check the specimen labels across the gallery. The clock by the exit tells you what to do.”"
			_dialogue_choice("Step away",_close_dialogue)
		"jones_social":
			speaker_label.text="AGENT JONES"
			line_label.text="Listen. Every time the coil hums, the water in those sample jars ripples. Even with the power off."
			_dialogue_choice("Where’s the water from?",_dialogue_reply.bind("The swamp. The Army brought up seven sealed drums. One came back empty."))
			_dialogue_choice("Back to the ravine.",_close_dialogue)
		"workbench":
			speaker_label.text="MIKLAT   /   FIELD STATION"
			line_label.text="Safe inside. Rest here or turn two pieces of scrap into a medical kit."
			_dialogue_choice("Rest and save",_rest)
			if game.run.items.get("scrap",0)>=2:_dialogue_choice("Craft medical kit",_craft)
			_dialogue_choice("Step away",_close_dialogue)
		"decks":
			speaker_label.text="MIKLAT   /   ACCESS"
			line_label.text="The relay is online." if game.run.get("lift_open",false) else "The mine lift needs a relay and a fuse."
			for i in 3:
				if i!=lab.floor_index():_dialogue_choice(["Refuge","Laboratory","Lookout"][i],_change_deck.bind(i))
			if lab.floor_index()==2 and game.run.get("lift_open",false):_dialogue_choice("Ride to Burned Heights",_board)
			_dialogue_choice("Stay here",_close_dialogue)
		"jones_evac":
			speaker_label.text = "AGENT JONES"
			line_label.text = "The lift has no power. We need parts from the trucks, but the evac team turned. Clear the camp first."
			_dialogue_choice("Which way?", _dialogue_reply.bind("Follow the ravine back north. Stop at the supply crates."))
			_dialogue_choice("I'll clear the camp.", _accept_evac)
		"jones_intro":
			speaker_label.text = "AGENT JONES"
			line_label.text = "Take my watch. Two infected by the wreck. Deal with them, then follow the ravine south. I'll be at the bunker."
			_dialogue_choice("What happened here?", _dialogue_reply.bind("Our evacuation truck went off the road. The rest of my team came back infected."))
			_dialogue_choice("Take the watch", _take_watch)
		"school":
			var st := ensure(game.run)
			var searched := int(st.get("school_searched",0)) >= school_floor
			speaker_label.text = "ABANDONED SCHOOL • B%d" % school_floor
			var descriptions := ["A class roster lies on the teacher’s desk.", "A survey ledger lies beside the flood controls.", "The lower level is flooded to the pipes. One red valve is still above the water."]
			var clues := ["The last class was sent downstairs. Someone circled the survey room on B2.", "The engineers stored the marsh survey here. The ledger lists a flood valve on B3.", "The water drops to your waist. Behind it, an old storm drain runs out toward the swamp."]
			line_label.text = clues[school_floor-1] if searched else descriptions[school_floor-1]
			if not searched:
				_dialogue_choice(["Read roster", "Read ledger", "Open flood valve"][school_floor-1], _inspect_school)
			elif school_floor < 3:
				_dialogue_choice("Descend to B%d" % (school_floor+1), _school_room.bind(school_floor+1))
			elif searched:
				_dialogue_choice("Wade into the drain", _wade_in)
			if school_floor > 1:
				_dialogue_choice("Go up one floor", _school_room.bind(school_floor-1))
			_dialogue_choice("Return outside", _leave_school)
		"demo_end":
			speaker_label.text = "THE MARSH IS SEALED"
			line_label.text = "Seven rings, seven locks, and somebody to watch them. That is the end of the story for now. Thanks for playing."
			_dialogue_choice("Keep exploring", _close_demo_end.bind(false))
			_dialogue_choice("Main menu", _close_demo_end.bind(true))
		"lusth":
			speaker_label.text = "LUSTH"
			line_label.text = "Easy with that bat. I’m still breathing. Name’s Lusth. See that food truck up on Burned Heights? That’s my gun shop."
			_dialogue_choice("Are you hurt?", _dialogue_reply.bind("Shaken, but I can walk. We should move before more of them find us."))
			_dialogue_choice("Where’s the truck?", _truck_directions)
			_dialogue_choice("What about the radiation?", _dialogue_reply.bind("Keep an eye on your watch. The radiation keeps moving, and these trails won't stay safe forever."))
			_dialogue_choice("Let's get you back.", _finish_lusth)
		"lusth_social":
			speaker_label.text = "LUSTH"
			line_label.text = "Good to see you again. The trailer is still standing, and so am I."
			_dialogue_choice("Is the trail safe?", _dialogue_reply.bind("Safe enough to walk. Keep the dead trees to your left, then follow the broken boards."))
			_dialogue_choice("Know anything about the school?", _dialogue_reply.bind("Only that the ground under it sounds hollow. Three floors, someone said."))
			_dialogue_choice("See you later.", _close_dialogue)
		"radio":
			speaker_label.text = "OLD MAN JONES • RADIO"
			line_label.text = "Agent? You left the radio on again. Hang on. I’ve got the batteries right here in my hand. Who’s talking?"
			_dialogue_choice("Who is this?", _dialogue_reply.bind("Jones. Old Man Jones, they called me. Is that you, Agent? No... your voice is different."))
			_dialogue_choice("Where are you?", _radio_bell)
			_dialogue_choice("How do I survive tonight?", _dialogue_reply.bind("Stay near the fire. Twenty-two metres, no farther. Give the watch a full minute in the dark, then hold on till dawn."))
			_dialogue_choice("Stay on this frequency.", _finish_radio)
		"jones_departure":
			speaker_label.text = "AGENT JONES"
			line_label.text = "That relay fits. The lift is running again. Take it up and look for survivors."
			_dialogue_choice("Where will you go?", _dialogue_reply.bind("I have another lead to follow. Keep moving, and watch the radiation. I'll find you again."))
			_dialogue_choice("What if I need help?", _dialogue_reply.bind("Use the radio. If I can't answer, someone else might. Don't count on a safe place staying safe forever."))
			_dialogue_choice("I can take it from here.", _finish_jones_departure)


func _truck_directions() -> void:
	_clear_choices()
	line_label.text="Up by the lookout lift. Bring me what you find out here. I pay for supplies, and there’s fresh work every morning."
	var label:="Replace my watch pin" if game.run.has("supply_pin") else "Mark the truck on my watch"
	_dialogue_choice(label,_finish_lusth.bind(true))
	_dialogue_choice("Ask something else",_show_dialogue_root)

func _radio_bell() -> void:
	_clear_choices()
	line_label.text="By the school bell. They’re calling the children in. Wait… there aren’t any children here. Why’s the bell coming from below me?"
	_dialogue_choice("What’s below the school?",_dialogue_reply.bind("Three flights down. A boiler, a wheel painted red… I told Mara to close it. Did I tell her?"))
	if game.run.get("army_file",false):
		_dialogue_choice("I read about the seventh drum.",_dialogue_reply.bind("Don’t say that number on the radio. Six came up. The last one’s still humming out there in the reeds."))
	_dialogue_choice("Ask something else",_show_dialogue_root)

func _dialogue_reply(reply: String) -> void:
	_clear_choices()
	line_label.text = reply
	_dialogue_choice("Ask something else", _show_dialogue_root)


func _close_dialogue() -> void:
	if game.has_meta("jones_lab"):
		game.player.visible=true
		game.remove_meta("forest_cam")
	if dialogue_light: dialogue_light.visible=false
	game.ui.visible = true
	if _dialogue_kind in ["lusth", "lusth_social", "jones_departure", "jones_intro", "jones_evac", "jones_social"]:
		game.remove_meta("forest_cam")
	_dialogue_kind = ""
	_clear_choices()
	choice_box.visible = false
	card.visible = false
	game.remove_meta("forest_lock")


func _take_watch() -> void:
	StoryState.give_watch(game.run)
	var st:=ensure(game.run)
	st.step = "campaign"
	_close_dialogue()
	if Ravine.active(game.run) and st.chapter==0:
		st.combat_first=true
		# Face south along the ravine, accounting for the shoulder camera offset.
		game.player.rotation.y=0.0
		var view:Vector3=Vector3(.35,1.22,-.5)-game.cam_offset
		game.cam_yaw=-atan2(view.x,view.z)
		game.cam_pitch=0.16
	game.player.play("idle")
	_save()

func _finish_lusth(pin_truck:=false) -> void:
	var st: Dictionary = ensure(game.run)
	if st.get("lusth_rescued",false):return
	st.lusth_rescued = true
	st.food_truck_known = true
	if pin_truck:
		game.run.supply_pin=LootFlow.TRUCK_PIN
		game.ui.minimap.supply_target=game.loot._truck_counter()
	_close_dialogue()
	_advance(st)
	game._update_markers()
	game.ui.toast("Truck pinned on your watch" if pin_truck else "Gun shop unlocked · Supply journal")


func _finish_radio() -> void:
	var st: Dictionary = ensure(game.run)
	st.radio_unlocked = true
	st.radio_heard = true
	game.ui.toast("Radio unlocked • A voice came through")
	_close_dialogue()
	_save()


func _accept_evac() -> void:
	_close_dialogue()
	_advance(ensure(game.run))

func _remember(key:String) -> void:
	game.run[key]=true
	_save()
	_close_dialogue()

func _open_archive() -> void:
	game.run.army_file=true
	game.audio.play("store_door",game.player.position,-7.)
	_save()
	_show_dialogue_root()

func _rest() -> void:
	game.run.hp=game._max_hp()
	_close_dialogue()
	_save()
	game.ui.toast("Rested • Health restored")

func _craft() -> void:
	if game.run.items.get("scrap",0)<2:return
	game.run.items.scrap-=2
	game.run.medicine+=1
	_close_dialogue()
	_save()
	game.ui.toast("Medical kit packed")

func _change_deck(i:int) -> void:
	_close_dialogue()
	lab.arrive(lab.LANDINGS[i])
	game.audio.play("creak",game.player.position,-5.0)

func _board() -> void:
	_close_dialogue()
	_ride_lift()

func _ride_lift() -> void:
	if not game.run.get("lift_open",false) or game.has_meta("forest_lock"): return
	game.set_meta("forest_lock",true)
	game.ui.visible=false
	route_label.visible=false
	var below:bool = not Ravine.active(game.run)
	var lower:Node3D=lab.get_node("MineLift")
	var upper:Node3D=game.world.get_node("WayThrough/MineLift")
	var origin:=upper if below else lower
	var destination:=lower if below else upper
	game.audio.play("creak",origin.global_position,0.0)
	game.set_meta("riding_lift",true)
	game.player.avatar.hold("","",false)
	_ride_car(origin,0)
	_lift_camera(origin)
	fade.visible=true
	fade.color=Color.TRANSPARENT
	var depart:=create_tween().set_parallel()
	depart.tween_method(func(t:float): _ride_car(origin,t),0.,1.,1.35).set_trans(Tween.TRANS_SINE)
	depart.tween_property(fade,"color",Color.BLACK,.65).set_delay(.8)
	await depart.finished
	Ravine.move_cage(origin,0)
	game.run.below=below
	game._clear_zombies()
	if game.has_meta("jones_lab"):lab.leave()
	game._show_region(below)
	if below:lab.enter(true)
	var exit_pos:Vector3=game.world.on_terrain(Ravine.LAIR if below else Ravine.TOP)
	game.player.velocity=Vector3.ZERO
	game.player.fall_speed=0
	_lift_camera(destination)
	_ride_car(destination,1)
	game.audio.play("creak",destination.global_position,-2.0)
	await get_tree().create_timer(1.25).timeout
	var arrive:=create_tween().set_parallel()
	arrive.tween_method(func(t:float): _ride_car(destination,t),1.,0.,1.55).set_trans(Tween.TRANS_SINE)
	arrive.tween_property(fade,"color:a",0.0,.55 if below else .28)
	await arrive.finished
	game.player.position=lab.ORIGIN+lab.LANDINGS[2]*lab.SCALE if below else exit_pos
	game.remove_meta("riding_lift")
	if not below: game._spawn_roamers()
	_save()
	fade.visible=false
	game.player.visible=true
	game.ui.visible=true
	game.remove_meta("forest_cam")
	game.remove_meta("forest_lock")

func _ride_car(frame:Node3D, height:float) -> void:
	Ravine.move_cage(frame,height)
	game.player.position=frame.to_global(Vector3(0,height+.18,0))
	game.player.rotation.y=frame.rotation.y

func _lift_camera(frame:Node3D) -> void:
	var focus:=frame.global_position+Vector3.UP*1.85
	game.set_meta("forest_cam",[frame.to_global(Vector3(.6,2.45,3.2) if game.has_meta("jones_lab") else Vector3(2.5,1.45,5.4)),focus])

func _finish_jones_departure() -> void:
	var st: Dictionary = ensure(game.run)
	st.jones_departed = true
	if Ravine.active(game.run): game.run.lift_open=true
	_close_dialogue()
	if jones:
		jones.visible = false
	game.ui.toast("Mine lift online • Use the east stairs to reach the lookout")
	_save()

var hazards:Array = []
var gas_tick := 0.0

func credited(z:Node) -> void:
	if game.run.is_empty(): return
	var st := ensure(game.run)
	if st.step != "campaign" or st.get("rendezvous",false): return
	var i:int = st.chapter
	var tagged:bool = z.get_meta("forest_wave",-1) == i
	if z.has_meta("bloater"):
		var gas := OmniLight3D.new()
		gas.light_color = Color("b0cd49")
		gas.omni_range = 5
		gas.position = z.position+Vector3.UP
		add_child(gas)
		hazards.append(gas)
		get_tree().create_timer(6,false).timeout.connect(gas.queue_free)
	if i == 9 and tagged:
		st.wave_kills += 1
		if z.has_meta("ranger"):
			st.ranger_dead = true
			for prop in z.get_children():
				if prop.name=="RangerHat": prop.visible=false
		_save()
	elif i in [0,1,4,7,8] and _action(i,st.count).is_empty() and not z.t.get("pest",false):
		if tagged or z.position.distance_to(_target(i,st.count)) <= 22:
			_advance(st)

func _spawn(kind:String,at:Vector3,i:int) -> Zombie:
	var nav:RID = game.get_world_3d().navigation_map
	var snap := NavigationServer3D.map_get_closest_point(nav,at)
	if snap != Vector3.ZERO and snap.distance_to(at)<5: at = snap
	at.y=0
	at=game._free_forest_point(at)
	var enemy:Zombie = game._spawn_at(kind,at)
	enemy.set_meta("forest_wave",i)
	enemy.set_meta("cr_roll",true)
	return enemy

func _ranger(z:Zombie,st:Dictionary,delta:float) -> void:
	var delay:float = z.get_meta("whistle",5.0)-delta
	var enraged:bool = z.hp <= z.max_hp/2
	if delay <= 0:
		delay = 9.0 if enraged else 14.0
		_whistle(z.position)
		z.warn_attack(3.5,0.8)
		var adds := 0
		for other in game.zombies:
			if not other.dead and other.has_meta("escort"): adds+=1
		if adds < 3:
			var add := _spawn("runner",REPAIR_AT+Vector3(-9,0,6),11)
			add.set_meta("escort",true)
		z.set_meta("charge",2.8)
	z.set_meta("whistle",delay)
	var remaining:float = z.get_meta("charge",0.0)-delta
	z.set_meta("charge",remaining)
	z.t.speed = (5.2 if enraged else 4.1) if remaining>0 and remaining<2 else (1.7 if enraged else 0.9)
	if remaining>0:
		for piece in game.run.get("defenses",[]):
			if Vector2(piece.x-z.position.x,piece.z-z.position.z).length()<2: piece.hp=0
	st.ranger_hp = z.hp

static func _trail_metres(path:PackedVector3Array,start:Vector3,goal:Vector3)->float:
	if path.size()<2 or path[0].distance_to(start)>4.0 or path[-1].distance_to(goal)>3.0:
		return -1.0
	var length:=path[0].distance_to(start)+path[-1].distance_to(goal)
	for i in range(1,path.size()):
		length+=path[i-1].distance_to(path[i])
	return length


func _mark_route(at: Vector3, title: String) -> void:
	var start: Vector3 = game.player.position
	var distance := start.distance_to(at)
	var show := bool(game.profile.settings.get("show_objective",true))
	route_label.visible = distance > 7 and show
	if route_goal != at:
		route_goal = at
		route_refresh = 0
		game._update_markers()
	if Time.get_ticks_msec() >= route_refresh:
		route_refresh = Time.get_ticks_msec() + 500
		next_turn = at
		trail_hint = ""
		if distance > 12:
			var nav: RID = game.get_world_3d().navigation_map
			var path := PineForestBase.route(nav, start, at)
			var metres:=_trail_metres(path,start,at)
			if metres<0:
				path=PackedVector3Array()
				metres=distance
			var remaining := 7.0
			for idx in range(1, path.size()):
				var segment := path[idx] - path[idx-1]
				if segment.length() >= remaining:
					next_turn = path[idx-1] + segment.normalized() * remaining
					break
				remaining -= segment.length()
			var offset := next_turn - start
			var direction: String = ["E","SE","S","SW","W","NW","N","NE"][posmod(roundi(atan2(offset.z,offset.x)*4/PI),8)]
			trail_hint = "  •  %d m %s"%[roundi(metres),direction]
	route_label.position = next_turn + Vector3.UP * (1.3 if distance > 12 else 3.3)
	route_label.text = "◆ " + ("Trail" if distance > 12 else title)

func _campaign(delta:float,st:Dictionary) -> void:
	var i:int = st.chapter
	var n:int = st.count
	var at:Vector3 = game.world.on_terrain(_target(i,n))
	var diff:Vector3 = at-game.player.position
	var distance := Vector2(diff.x,diff.z).length()
	if announced != i:
		if jones and not bool(st.get("jones_departed", false)):
			jones.position = game._free_forest_point(_jones_site() + Vector3(-3, 0, 0.2))
		announced = i
		cooldown = 0.8
	beacon.visible = i >= 6
	actor.visible = i==4 or (i==5 and n==0)
	actor.position = at
	lusth.visible = (i == 4 and n == 3 and not bool(st.get("lusth_rescued", false))) or bool(st.get("lusth_rescued", false))
	lusth.position = game.world.on_terrain(FOOD_TRUCK + Vector3(2.5, 0, 2.0) if bool(st.get("lusth_rescued", false)) else PACK + Vector3(1.2, 0, 0))
	food_truck.visible = not Ravine.active(game.run)
	gas_tick -= delta
	if gas_tick <= 0:
		gas_tick = 1
		for gas in hazards:
			if is_instance_valid(gas) and game.player.position.distance_to(gas.position)<3: game._hurt(4)
	var task := _action(i,n)
	_mark_route(at, task if task != "" else TITLES[i])
	if i==6 and n==0 and not st.get("heard_signal",false) and game.cycle.phase=="night":
		_whistle(CAMP+Vector3(-6,0,-6))
		st.heard_signal=true
	if i==7 and n==4: actor.visible=true
	var limit:int = GOALS[i] - (1 if i in [4,7] else 0)
	if task == "": task = "Kill infected within 22 m  %d/%d" % [n,limit]
	var alive := 0
	var boss:Zombie
	for z in game.zombies:
		if z.dead or z.get_meta("forest_wave",-1)!=i: continue
		alive+=1
		if distance<18 and z.position.distance_to(at)>35:
			var reentry:Vector3=at+(z.position-at).normalized()*23
			var snap:=NavigationServer3D.map_get_closest_point(game.get_world_3d().navigation_map,reentry)
			if snap.distance_to(reentry)<5:
				z.position=snap
				z.path_timer=0
		if z.has_meta("ranger"):
			boss=z
			_ranger(z,st,delta)
	if i==9:
		task = "Wave %d/3   •   %d/%d" % [n+1,st.wave_kills,3+n]
		if boss: task += "   •   Vale %d HP" % boss.hp
	if i==6:
		if not bool(st.get("radio_heard", false)):
			_open_dialogue("radio")
			return
		var watch:float = st.get("watch",0.0)
		if distance>22: watch=0
		if game.cycle.phase=="night":
			if distance<=22: watch=minf(60,watch+delta)
			task = "Hold camp  %d/60 s  •  Stay within 22 m" % int(watch)
			if watch>=60: task="Stay within 22 m until dawn"
		elif watch>=60 and distance<=22:
			_advance(st)
			return
		else:
			watch=0
			task=_camp_day_hint()
		st.watch=watch
	var heading := ""
	if distance > 4 and trail_hint.is_empty():
		heading = "  •  %d m %s" % [roundi(distance), ["E","SE","S","SW","W","NW","N","NE"][posmod(roundi(atan2(diff.z,diff.x)*4/PI),8)]]
	var label := StoryDirector.of(game)._tracker
	label.text = "%02d/10  %s\n%s%s" % [i+1,TITLES[i],task,heading + trail_hint]
	label.visible = game.profile.settings.get("show_objective",true)
	if i==6 and (game.cycle.phase!="night" or st.get("brute_sent",false)): return
	if i==2 and not st.get("crawler_sent",false) and distance<=14:
		_spawn("walker",_target(2,0)+Vector3(1,0,1),2).make_crawler()
		st.crawler_sent=true
	if i in [2,3,5] or n>=limit or distance>22: return
	cooldown-=delta
	if cooldown>0: return
	if i==9 and st.wave_kills>=3+n:
		_advance(st)
		cooldown=2
		return
	var total:int = 3+n-int(st.wave_kills) if i==9 else mini(2 if i <= 1 else 4,limit-n)
	for k in range(alive,total):
		var p := at+Vector3(10,0,0).rotated(Vector3.UP,TAU*k/total+i)
		if i==0 and Ravine.active(game.run) and st.get("combat_first",false):
			p=at+(Vector3(2,0,9) if k==0 else Vector3(-1,0,12))
		if game.player.position.distance_to(p)<4: p=at-(p-at)
		var kind := "runner" if (i>=2 and k==0) else "walker"
		var ranger:bool = i==9 and n==2 and not st.get("ranger_dead",false) and boss==null and k==alive
		if ranger: kind="boss"
		elif i==6:
			kind="brute"
			st.brute_sent=true
		elif i==8 and n==0 and k==0: kind="spitter"
		elif i==4 and k==0: kind="walker"
		var enemy := _spawn(kind,p,i)
		if i>=4: enemy.body.set_tint(Color("b0aa87"))
		if i==4 and k==0:
			enemy.make_screamer()
			game.audio.play("zombie_groan",p,0,0.05)
		if i==8 and kind=="spitter": enemy.set_meta("bloater",true)
		if ranger:
			enemy.set_meta("ranger",true)
			enemy.t=enemy.t.duplicate()
			enemy.max_hp=enemy.hp
			enemy.hp=maxi(1,int(st.get("ranger_hp",enemy.hp)))
	cooldown=3

var signal_audio:AudioStreamWAV

func _whistle(at:Vector3) -> void:
	if signal_audio==null:
		signal_audio=AudioStreamWAV.new()
		signal_audio.mix_rate=22050
		signal_audio.format=AudioStreamWAV.FORMAT_16_BITS
		var data:=PackedByteArray()
		data.resize(44100)
		var phase:=0.0
		for k in 22050:
			var t:=k/22050.0
			var beat:=mini(2,int(t*3))
			var local:=fmod(t,1.0/3)
			var hz:float=[1030,1310,960][beat]
			phase+=TAU*(hz+25*sin(44*t)-local*80)/22050
			var amp:=clampf(minf(local*48,(0.29-local)*18),0,1)
			data.encode_s16(k*2,int(amp*10000*(sin(phase)+0.2*sin(phase*2.01))))
		signal_audio.data=data
	var cue:=AudioStreamPlayer3D.new()
	cue.stream=signal_audio
	cue.bus="SFX"
	cue.unit_size=14
	cue.position=at
	add_child(cue)
	cue.finished.connect(cue.queue_free)
	cue.play()
