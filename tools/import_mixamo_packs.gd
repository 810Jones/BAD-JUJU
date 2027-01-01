extends "res://tools/import_universal_anims.gd"
# Converts the Mixamo packs to our skeleton and saves the clips the game uses to
# assets/anim/mixamo_packs.res. Unzip each pack into <folder>/<pack>/ first.
# godot --headless --path . --script res://tools/import_mixamo_packs.gd -- <folder>
const PACKS_OUT: = "res://assets/anim/mixamo_packs.res"
# pack folder: clip file name: loops
const PACKS: = {
	"shooter": {"rifle aiming idle": true, "firing rifle": false, "reloading": false},
	"axe": {
		"standing melee attack horizontal": false, "standing melee attack downward": false, "standing taunt chest thump": false,
		"standing taunt battlecry": false, "unarmed equip over shoulder": false, "unarmed run back": true,
	},
	"injured": {
		"injured idle": true, "injured walk": true, "injured run": true, "injured walk backwards": true, "injured run backwards": true,
		"injured hurting idle": true,
	},
}
const ABOVE_IDLE: = [
	"rifle aiming idle", "firing rifle", "reloading", "standing melee attack horizontal", "standing melee attack downward",
	"unarmed equip over shoulder", "injured hurting idle",
]


func _initialize() -> void :
	var folder: String = OS.get_cmdline_user_args()[0]
	var idle: Animation = (load("res://assets/anim/player.res") as AnimationLibrary).get_animation("idle")
	var lib: = AnimationLibrary.new()
	var hero: Node = load("res://assets/chars/survivor/survivor_m.glb").instantiate()
	var dst: Skeleton3D = hero.find_child("Skeleton3D", true, false)
	var raw: = {}
	for i in dst.get_bone_count():
		var old: = dst.get_bone_name(i)
		var known: = Retarget.profile_name(old)
		if known != "":
			raw[known] = old
			dst.set_bone_name(i, known)
	for pack in PACKS:
		for clip in PACKS[pack]:
			var doc: = FBXDocument.new()
			var state: = FBXState.new()
			var err: = doc.append_from_file(folder.path_join(pack).path_join(clip + ".fbx"), state)
			assert (err == OK, clip)
			var scene: = doc.generate_scene(state)
			var src: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
			var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
			var loops: bool = PACKS[pack][clip]
			var out: = Retarget.retarget(src, player.get_animation(player.get_animation_list()[0]), dst, loops, false)
			if loops:
				_level(out)
			_keep_above_floor(out, dst)
			if clip in ABOVE_IDLE:
				_turn_spine(out, idle)
			for ti in out.get_track_count():
				var bone: = String(out.track_get_path(ti).get_concatenated_subnames())
				out.track_set_path(ti, NodePath("Skeleton3D:" + raw[bone]))
			for m in ["hip_height", "hip_rest", "root_speed"]:
				out.remove_meta(m)
			var key: String = clip.replace(" ", "_")
			lib.add_animation(key, out)
			print("%-36s %.2f s, %.2f m/s from %s" % [key, out.length, out.get_meta("authored_speed"), out.get_meta("speed_source")])
			scene.free()
	hero.free()
	var saved: = ResourceSaver.save(lib, PACKS_OUT, ResourceSaver.FLAG_COMPRESS)
	print("saved ", error_string(saved))
	quit(saved)


# A loop has to end at the height it started, or the body climbs and drops back.
# Its forward travel stays: AnimLibrary takes out the average speed and keeps the lurch.
func _level(a: Animation) -> void :
	for ti in a.get_track_count():
		if a.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		var last: = a.track_get_key_count(ti) - 1
		var climb: float = a.track_get_key_value(ti, last).y - a.track_get_key_value(ti, 0).y
		for k in last + 1:
			var p: Vector3 = a.track_get_key_value(ti, k)
			p.y -= climb * a.track_get_key_time(ti, k) / a.length
			a.track_set_key_value(ti, k, p)
