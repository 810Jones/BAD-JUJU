extends SceneTree

func _initialize() -> void:
	var scene: PackedScene = load("res://assets/anim/mixamo/running_lusth.fbx")
	var actor: Node = scene.instantiate()
	var players: Array[Node] = actor.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("Mixamo run has no AnimationPlayer")
		quit(1)
		return
	var source: Animation = (players[0] as AnimationPlayer).get_animation("mixamo_com")
	if source == null or source.get_track_count() < 30:
		push_error("Mixamo run is missing expected bone tracks")
		quit(1)
		return
	var lib: AnimationLibrary = load("res://assets/anim/player.res")
	for role in ["run", "sprint"]:
		if lib.has_animation(role):
			lib.remove_animation(role)
		var clip: Animation = source.duplicate(true)
		clip.loop_mode = Animation.LOOP_LINEAR
		clip.set_meta("in_place", true)
		clip.set_meta("authored_speed", 3.6 if role == "run" else 5.6)
		clip.set_meta("speed_source", "foot")
		lib.add_animation(role, clip)
	var err: Error = ResourceSaver.save(lib, "res://assets/anim/player.res", ResourceSaver.FLAG_COMPRESS)
	print("MIXAMO_RUN_INSTALL ", error_string(err), " tracks=", source.get_track_count())
	quit(0 if err == OK else 1)
