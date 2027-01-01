class_name MarshStory
extends Node

# What follows the school. Progress lives in run.marsh so the ten forest chapters
# keep their own state. Dialogue, the tracker and trail markers are shared with ForestStory.
const WAVE := 20
const TITLES := ["The Flooded Road","Stilt Village","Mara's Camp","The Seventh Drum","The Drowned End","Hold the Seal","Still Water"]
const VILLAGE_KILLS := 6
const WAVES := [3,4,5]
const LURK := [Vector2(-58,346),Vector2(-34,346),Vector2(-57,326),Vector2(-35,325),Vector2(-46,351),Vector2(-60,341)]
const PAY := 400
const MARA_LOOK := {"body":1,"tone":2,"hair":0,"hair_color":1,"eyes":0,"shirt_color":3,"pants_color":2}

var game:Node
var story:ForestStory
var marsh:Marsh
var mara:Player
var cooldown := 1.5
var wading := 0.0
var talk := ""

static func attach(host:Node) -> void:
	var node:MarshStory = host.get_node_or_null("MarshStory")
	var ready:bool = host.run.get("school_passed",false) and host.has_node("ForestStory")
	if not ready:
		if node: node.queue_free()
		return
	if node: node.free()
	node=MarshStory.new()
	node.name="MarshStory"
	node.game=host
	host.add_child(node)

static func ensure(run:Dictionary) -> Dictionary:
	var raw:Variant = run.get("marsh")
	var st:Dictionary = raw if typeof(raw)==TYPE_DICTIONARY else {}
	st.step=clampi(int(st.get("step",0)),0,TITLES.size())
	st.count=maxi(0,int(st.get("count",0)))
	st.wave=clampi(int(st.get("wave",0)),0,WAVES.size()-1)
	run.marsh=st
	return st

func _ready() -> void:
	story=game.get_node("ForestStory")
	marsh=game.world.get_node("WayThrough/Marsh")
	mara=Player.new()
	mara.name="Mara"
	mara.collision_layer=0
	mara.collision_mask=0
	add_child(mara)
	mara.setup()
	mara.apply_look(MARA_LOOK)
	var tag := Label3D.new()
	tag.text="MARA"
	tag.position.y=2.1
	tag.pixel_size=.0035
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.visibility_range_end=18
	mara.add_child(tag)
	var lamp := OmniLight3D.new()
	lamp.position=Vector3(.5,1.9,1.2)
	lamp.omni_range=3.5
	lamp.light_energy=1.6
	lamp.light_color=Color("ffdfba")
	mara.add_child(lamp)
	_sync()

func _sync() -> void:
	var step:int = ensure(game.run).step
	marsh.drum.visible=step<=3
	_glow([.12,.12,.12,.12,.12,.5,1.,.35][step])
	mara.position=game.world.on_terrain(Marsh.spot(Marsh.END+Vector2(1.6,-1)))
	mara.rotation.y=PI

func _glow(amount:float) -> void:
	marsh.seal.material_override.set_shader_parameter("glow",amount)

func goal() -> Vector3:
	var st := ensure(game.run)
	var at:Vector2 = [Marsh.TRUCK+Vector2(3.2,-1.6),Marsh.HUB,Marsh.MARA_HUT,Marsh.DRUM+Vector2(1.2,0),Marsh.END+Vector2(-2,-3.5),Marsh.END+Vector2(-2,-3.5),Marsh.END+Vector2(1.6,-2.4),Marsh.END][st.step]
	return game.world.on_terrain(Marsh.spot(at))

func done() -> bool:
	return ensure(game.run).step>=TITLES.size()

func _active() -> bool:
	return game.mode=="play" and not game.run.is_empty() and not game.indoors() and game.run.get("school_passed",false) and str(ForestStory.ensure(game.run).step)=="complete"

func _process(delta:float) -> void:
	if not _active(): return
	var st := ensure(game.run)
	mara.visible=int(st.step)>=6
	if game.game_paused_for_story() or game.run.get("downed",false): return
	if done(): return
	var at := goal()
	var near:float = Marsh.plan(game.player.position).distance_to(Marsh.plan(at))
	story._mark_route(at,TITLES[st.step])
	var label := StoryDirector.of(game)._tracker
	label.text="AFTER THE SCHOOL  %d/%d   %s\n%s%s" % [st.step+1,TITLES.size(),TITLES[st.step],_task(st),story.trail_hint]
	label.visible=game.profile.settings.get("show_objective",true)
	label.add_theme_font_size_override("font_size",14)
	cooldown-=delta
	match int(st.step):
		1:
			if near<26: _press(st,at,VILLAGE_KILLS-int(st.count),3)
		5:
			if near<26: _press(st,at,int(WAVES[st.wave])-int(st.count),4)
	if st.step>0: _stir(delta)

func _task(st:Dictionary) -> String:
	match int(st.step):
		0: return "Follow the lamps south-west • Search the survey truck"
		1: return "Wade north to the stilt village • Clear it  %d/%d" % [st.count,VILLAGE_KILLS]
		2: return "Search the west hut for Mara"
		3: return "Wade to the north-west island • Open the seventh drum"
		4: return "Go south to the Drowned End • Set the stone on the rings"
		5: return "Stay by the rings • Wave %d/%d   %d/%d" % [int(st.wave)+1,WAVES.size(),st.count,WAVES[st.wave]]
	return "Speak to Mara"

func _alive() -> int:
	return game.zombies.filter(func(z): return not z.dead and z.get_meta("forest_wave",-1)==WAVE and not z.has_meta("stirred")).size()

func _press(st:Dictionary,at:Vector3,left:int,together:int) -> void:
	if cooldown>0: return
	cooldown=2.5
	var alive := _alive()
	for k in range(alive,mini(left,together)):
		var out := Vector3(14,0,0).rotated(Vector3.UP,TAU*k/together+st.count*.9)
		var kind := "runner" if k==1 else "walker"
		if st.step==5 and st.wave==2 and st.count==0 and k==0: kind="brute"
		var from := at+out
		if st.step==1:
			from=Marsh.spot(LURK[(int(st.count)+k)%LURK.size()])
			if from.distance_to(game.player.position)<6: from=Marsh.spot(LURK[(int(st.count)+k+3)%LURK.size()])
		_rise(kind,from)

func _rise(kind:String,at:Vector3) -> Zombie:
	if at.distance_to(game.player.position)<5: at+=(at-game.player.position).normalized()*6
	var z := story._spawn(kind,at,WAVE)
	z.body.set_tint(Color("8fa08a"))
	return z

# Wading draws whatever is under the water. It stops once the seal is closed.
func _stir(delta:float) -> void:
	if not Marsh.contains(game.player.position) or game.player.motion.water_depth<.3:
		wading=maxf(0,wading-delta*2)
		return
	wading+=delta
	if wading<8: return
	wading=-6
	if game.zombies.filter(func(z): return not z.dead and z.has_meta("stirred")).size()>=3: return
	var z := _rise("walker",game.player.position+Vector3(8,0,0).rotated(Vector3.UP,randf()*TAU))
	z.make_crawler()
	z.set_meta("stirred",true)
	game.audio.play("swim",z.position,-3)
	if not game.run.marsh.get("warned",false):
		game.run.marsh.warned=true
		game.ui.toast("Something moved under the water. Keep to the islands and boards")

func credited(z:Node) -> void:
	if not _active() or z.get_meta("forest_wave",-1)!=WAVE or z.has_meta("stirred"): return
	var st := ensure(game.run)
	if st.step not in [1,5]: return
	st.count+=1
	if st.step==1 and st.count>=VILLAGE_KILLS: _advance()
	elif st.step==5 and st.count>=WAVES[st.wave]:
		st.count=0
		cooldown=4
		if st.wave+1<WAVES.size():
			st.wave+=1
			_glow(.5+.15*st.wave)
			story._whistle(mara.position)
			game.ui.toast("The rings hold • Wave %d of %d" % [st.wave+1,WAVES.size()])
			game._save_run()
		else: _advance()

func _advance() -> void:
	var st := ensure(game.run)
	var finished:String = TITLES[st.step]
	# Commit each supply grant with its story step, never on opening a note.
	var before:=Carry.capacity(game.run)
	if st.step==0:
		game.run.food+=2
		game.run.ammo_reserve+=24
	elif st.step==2:
		game.run.medicine+=2
	st.step+=1
	st.count=0
	st.wave=0
	cooldown=1.5
	game.audio.play("mission_done",null,-8,0.0)
	var gain:=Carry.capacity(game.run)-before
	game.ui.toast(finished+" complete"+(" · Pack +%d"%gain if gain>0 else ""))
	if st.step==6:
		for z in game.zombies:
			if not z.dead and z.get_meta("forest_wave",-1)==WAVE: z.kill()
		game.ui.flash_banner("The water goes still")
	_sync()
	game._update_markers()
	game._save_run()

func prompt() -> String:
	if not _active() or talk!="": return ""
	var st := ensure(game.run)
	if done():
		return "Talk to Mara" if game.player.position.distance_to(mara.position)<3 else ""
	if game.player.position.distance_to(goal())>3.6: return ""
	return ["Search survey truck","","Search Mara's camp","Open the seventh drum","Set the seal stone","","Speak to Mara"][st.step]

func interact() -> bool:
	if talk!="": return true
	var action := prompt()
	if action=="": return false
	match action:
		"Search survey truck":
			_page("ARMY SURVEY  /  07","Six drums went up to the bunker. The seventh stays out here. It hums, and the men who guard it have started walking into the water.",[["Take the supplies",_next]])
		"Search Mara's camp":
			_page("MARA'S NOTE","They cut a piece out of the seal and shut it in the seventh drum. It is on the island north-west of here, across the deep water. Bring it to the big rock in the south, at the Drowned End. I will be there.",[["Take the note",_next]])
		"Open the seventh drum":
			_page("THE SEVENTH DRUM","No chemicals. A wedge of black stone, cut clean on two sides and still wet. Part of a ring is carved across it.",[["Take the seal stone",_next]])
		"Set the seal stone":
			_page("SEVEN RINGS","The missing wedge lies at the centre. Once the stone goes in, everything in the marsh will hear it.",[["Set the stone",_next],["Not yet",_close]])
		"Speak to Mara": _mara_root()
		"Talk to Mara": _page("MARA","Still quiet. I keep waiting for it not to be.",[["Keep watch.",_close]])
	return true

func _mara_root() -> void:
	_page("MARA","You heard the call. I stopped believing anyone would.",[
		["What was under there?",_mara_reply.bind("Something old enough that somebody carved seven locks for it. The Army drilled through all of them in one night.")],
		["What about the evacuation?",_mara_reply.bind("There was never a second convoy. Jones filed for one anyway. That is why he went looking for you.")],
		["Is it over?",_mara_reply.bind("The water is. What already walked out of it is still out there. I can watch this place. Somebody has to tell the others.")],
		["Stay safe, Mara.",_finish]])

func _mara_reply(line:String) -> void:
	_page("MARA",line,[["Ask something else",_mara_root]])

func _finish() -> void:
	if ensure(game.run).step!=TITLES.size()-1:return
	game.profile.coins+=PAY
	if game.bot:game.bot.record("missions",PAY)
	_next()
	game.ui.flash_banner("The marsh is sealed · +$%d"%PAY)
	story._open_demo_end()

func _next() -> void:
	_close()
	_advance()

func _page(speaker:String,line:String,choices:Array) -> void:
	talk=speaker
	story._open_dialogue("marsh")
	if speaker=="MARA":
		mara.face(game.player.position)
		var toward:Vector3 = (game.player.position-mara.position)*Vector3(1,0,1)
		toward=toward.normalized() if toward.length()>.1 else Vector3.FORWARD
		var focus := mara.position+Vector3.UP*1.45
		game.player.visible=false
		game.set_meta("forest_cam",[focus+toward.rotated(Vector3.UP,.5)*2.0+Vector3.UP*.1,focus-Vector3.UP*.12])
	story.speaker_label.text=speaker
	story.line_label.text=line
	for row in choices: story._dialogue_choice(row[0],row[1])

func _close() -> void:
	talk=""
	game.player.visible=true
	game.remove_meta("forest_cam")
	story._close_dialogue()
