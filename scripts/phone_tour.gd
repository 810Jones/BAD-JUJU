class_name PhoneTour
extends Node
# Measures speed on a real phone. Walks the camera round the main places and prints one line for each
# to the browser console. Starts only with the --phone-tour argument, which the web page passes when it
# is opened as http://localhost:PORT/?tour (see tools/web/PHONE-TEST.md).
const PLACES := ["Telos","Fylakas","Agam","Livadi","Horvot","Dendro","Naos","Kfar","Vythos","Mapal","Oplo"]
const SECONDS := 8.0
var game:Node

static func wanted() -> bool:
	return "--phone-tour" in OS.get_cmdline_user_args()

func _ready() -> void:
	game=get_parent()
	while not game._town_ready: await get_tree().process_frame
	print("TOUR start size=%s quality=%s" % [get_viewport().get_visible_rect().size,game.profile.settings.quality])
	game.profile.settings.input_mode="touch"
	game.profile.settings.input_prompt_done=true   # the question would cover the places
	await _measure("menu")
	game._push_into_forest()
	await get_tree().create_timer(3.0).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	# Let Jones start talking first, or he interrupts the tour later.
	await get_tree().create_timer(2.0).timeout
	var story=game.get_node("ForestStory")
	StoryState.give_watch(game.run)
	game.run.forest_story={"step":"campaign","chapter":0,"count":0,"tutorial_stage":7}
	story._close_dialogue()
	await _measure("ravine start")
	story.lab.enter()
	await _measure("bunker")
	story.lab.leave()
	game.run.lift_open=true
	game.run.below=false
	game.run.school_passed=true   # opens the swamp
	game.run.forest_story={"step":"campaign","chapter":6,"count":0,"jones_departed":true,"radio_heard":true,"tutorial_stage":7}
	game._show_region(false)
	for place in PLACES:
		game.player.position=game._free_forest_point(Land.place(place))
		await _measure(place)
	game.player.position=game._free_forest_point(ForestStory.SCHOOL)
	await _measure("school")
	game.player.position=game._free_forest_point(Land.place("Fylakas"))
	game.cycle.start_night()
	for i in 14: game._spawn_at("walker",game.player.position+Vector3(9+i%3*2,0,0).rotated(Vector3.UP,TAU*i/14.0))
	await _measure("night with 14 infected")
	print("TOUR done")

func _measure(label:String) -> void:
	await get_tree().create_timer(1.5).timeout
	var times:Array[float]=[]
	var draws:=0
	var triangles:=0
	var began:=Time.get_ticks_usec()
	var last:=began
	while last-began<SECONDS*1e6:
		await get_tree().process_frame
		var now:=Time.get_ticks_usec()
		times.append((now-last)/1000.0)
		last=now
		draws=maxi(draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		triangles=maxi(triangles,int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		if not game.run.is_empty():
			game.run.hp=100
			game.cam_yaw+=TAU*times[-1]/1000.0/SECONDS
	times.sort()
	if game.has_meta("forest_cam"): push_warning("TOUR %s was measured with a story camera, not the player's" % label)
	print("TOUR %s: fps=%.0f slowest1%%=%.0fms worst=%.0fms draws=%d triangles=%dk textures=%dMB" % [label,times.size()*1e6/(last-began),times[int(times.size()*.99)],times[-1],draws,triangles/1000,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1000000])
