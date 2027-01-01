extends SceneTree
# Converts Quaternius' Universal Animation Library 1 and 2 (CC0) to the Mixamo
# skeleton and saves the clips the game uses to assets/anim/universal.res.
# godot --headless --path . --script res://tools/import_universal_anims.gd -- <library 1 .glb> <library 2 .glb>
const OUT: = "res://assets/anim/universal.res"
# clip name in the source: loops
const CLIPS: = [
	{"Crouch_Idle_Loop": true, "Crouch_Fwd_Loop": true, "Swim_Fwd_Loop": true, "Swim_Idle_Loop": true, "Dance_Loop": true,
		"Death01": false, "Hit_Chest": false, "Hit_Head": false, "Fixing_Kneeling": true, "Interact": false, "PickUp_Table": false,
		"Pistol_Reload": false, "Pistol_Shoot": false},
	{"Farm_Watering": false, "Hit_Knockback": false, "LayToIdle": false, "OverhandThrow": false, "Walk_Carry_Loop": true,
		"ClimbUp_1m_RM": false},
]
# The clip ends where the character then stands, so it starts below the floor.
const ENDS_IN_PLACE: = ["ClimbUp_1m_RM"]
# Upper-body clips play over another clip's legs and hips. These are the clips
# they play over; the spine is turned so the chest still faces the right way.
const PLAYS_OVER: = {
	"Pistol_Reload": "aim_pistol", "Pistol_Shoot": "aim_pistol",
	"Hit_Chest": "idle", "Hit_Head": "idle", "OverhandThrow": "idle", "Walk_Carry_Loop": "idle",
}
const IN_WATER: = ["Swim_Fwd_Loop", "Swim_Idle_Loop"]
# Closest each joint may come to the floor, in metres, on the 1.8 m survivor.
const CLEARANCE: = {
	"Hips": 0.11, "Spine": 0.11, "Chest": 0.11, "UpperChest": 0.11, "Head": 0.06, "LeftLowerLeg": 0.06, "RightLowerLeg": 0.06,
	"LeftHand": 0.03, "RightHand": 0.03, "LeftLowerArm": 0.05, "RightLowerArm": 0.05, "LeftFoot": 0.05, "RightFoot": 0.05,
	"LeftToes": 0.0, "RightToes": 0.0,
}
const BODY: = {
	"hips": "Hips", "pelvis": "Hips", "spine.001": "Spine", "spine_01": "Spine", "spine.002": "Chest", "spine_02": "Chest",
	"spine.003": "UpperChest", "spine_03": "UpperChest", "neck": "Neck", "neck_01": "Neck", "head": "Head",
}
const LIMBS: = {
	"shoulder": "Shoulder", "clavicle": "Shoulder", "upper_arm": "UpperArm", "upperarm": "UpperArm", "forearm": "LowerArm", "lowerarm": "LowerArm",
	"hand": "Hand", "thigh": "UpperLeg", "shin": "LowerLeg", "calf": "LowerLeg", "foot": "Foot", "toe": "Toes", "ball": "Toes",
}
const FINGERS: = {"index": "Index", "middle": "Middle", "ring": "Ring", "pinky": "Little", "thumb": "Thumb"}


func _initialize() -> void :
	var args: = OS.get_cmdline_user_args()
	var lib: = AnimationLibrary.new()
	var moves: AnimationLibrary = load("res://assets/anim/player.res")
	var hero: Node = load("res://assets/chars/survivor/survivor_m.glb").instantiate()
	var dst: Skeleton3D = hero.find_child("Skeleton3D", true, false)
	var raw: = {}
	for i in dst.get_bone_count():
		var old: = dst.get_bone_name(i)
		var known: = Retarget.profile_name(old)
		if known != "":
			raw[known] = old
			dst.set_bone_name(i, known)
	for n in 2:
		var doc: = GLTFDocument.new()
		var state: = GLTFState.new()
		var err: = doc.append_from_file(args[n], state)
		assert (err == OK, args[n])
		var scene: = doc.generate_scene(state)
		var src: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		_rest_from(src, _find(player, "A_TPose"))
		for clip in CLIPS[n]:
			var a: = _find(player, clip)
			var loops: bool = CLIPS[n][clip]
			var out: = Retarget.retarget(src, _with_bones(a), dst, loops, loops)
			if PLAYS_OVER.has(clip):
				_turn_spine(out, moves.get_animation(PLAYS_OVER[clip]))
			if not clip in IN_WATER:
				_keep_above_floor(out, dst)
			if clip in ENDS_IN_PLACE:
				_end_at_rest(out, dst)
			_finish(out, raw)
			lib.add_animation("ual_" + clip.to_lower(), out)
			print("%-20s %.2f s, %d tracks, %.2f m/s from %s" % [clip, out.length, out.get_track_count(), out.get_meta("authored_speed"), out.get_meta("speed_source")])
		scene.free()
	hero.free()
	var saved: = ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("saved ", error_string(saved))
	quit(saved)


func _finish(a: Animation, raw: Dictionary) -> void :
	for ti in a.get_track_count():
		var bone: = String(a.track_get_path(ti).get_concatenated_subnames())
		a.track_set_path(ti, NodePath("Skeleton3D:" + raw[bone]))
	for m in ["hip_height", "hip_rest", "root_speed"]:
		if a.has_meta(m):
			a.remove_meta(m)


func _end_at_rest(a: Animation, sk: Skeleton3D) -> void :
	var place: = -1
	for ti in a.get_track_count():
		if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			place = ti
	var count: = a.track_get_key_count(place)
	var last: Vector3 = a.track_get_key_value(place, count - 1)
	var first: Vector3 = a.track_get_key_value(place, 0)
	# Sinking a copy far below shows how high the last pose has to stand.
	var sunk: Animation = a.duplicate(true)
	sunk.track_set_key_value(place, count - 1, last - Vector3(0, 9, 0))
	_keep_above_floor(sunk, sk)
	var drop: float = last.y - (sunk.track_get_key_value(place, count - 1) as Vector3).y
	for k in count:
		var along: = float(k) / (count - 1)
		var ahead: = first.lerp(last, along)
		a.track_set_key_value(place, k, (a.track_get_key_value(place, k) as Vector3) - Vector3(ahead.x, drop, ahead.z))


func _find(player: AnimationPlayer, clip: String) -> Animation:
	for n in player.get_animation_list():
		if n == clip or n == clip.trim_suffix("_Loop"):
			return player.get_animation(n)
	push_error("missing " + clip + " in " + str(player.get_animation_list()))
	return null


func _profile(bone: String) -> String:
	var n: = bone.trim_prefix("DEF-").trim_prefix("DEF_").to_lower().replace("spine_00", "spine.00")
	if BODY.has(n):
		return BODY[n]
	if n.length() < 3:
		return ""
	var side: String = {"l": "Left", "r": "Right"}.get(n.right(1), "")
	n = n.left(-2)
	if LIMBS.has(n):
		return side + LIMBS[n]
	for f in FINGERS:
		for j in 3:
			if n in ["f_%s.0%d" % [f, j + 1], "f_%s_0%d" % [f, j + 1], "%s.0%d" % [f, j + 1], "%s_0%d" % [f, j + 1]]:
				return side + FINGERS[f] + (["Metacarpal", "Proximal", "Distal"] if f == "thumb" else ["Proximal", "Intermediate", "Distal"])[j]
	return ""


func _rotation_track(a: Animation, bone: String) -> int:
	for ti in a.get_track_count():
		if a.track_get_type(ti) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(ti).get_concatenated_subnames()).ends_with(bone):
			return ti
	return -1


func _turn_spine(a: Animation, below: Animation) -> void :
	var hips: = _rotation_track(a, "Hips")
	var spine: = _rotation_track(a, "Spine")
	var stand: = below.rotation_track_interpolate(_rotation_track(below, "Hips"), 0.0)
	for k in a.track_get_key_count(spine):
		var t: = a.track_get_key_time(spine, k)
		var q: Quaternion = a.track_get_key_value(spine, k)
		a.track_set_key_value(spine, k, (stand.inverse() * a.rotation_track_interpolate(hips, t) * q).normalized())


# The source mannequin is slimmer, so lying and kneeling poses sink into the
# floor on our characters. Raise the hips by however much the lowest joint sinks.
func _keep_above_floor(a: Animation, sk: Skeleton3D) -> void :
	var rot: = {}
	var hips: = -1
	for ti in a.get_track_count():
		if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			hips = ti
		else:
			rot[sk.find_bone(a.track_get_path(ti).get_concatenated_subnames())] = ti
	for k in a.track_get_key_count(hips):
		var t: = a.track_get_key_time(hips, k)
		var at: Vector3 = a.track_get_key_value(hips, k)
		var pose: Array[Transform3D] = []
		var lift: = 0.0
		for i in sk.get_bone_count():
			var local: = sk.get_bone_rest(i)
			if rot.has(i):
				local.basis = Basis(a.rotation_track_interpolate(rot[i], t))
			var parent: = sk.get_bone_parent(i)
			if parent < 0:
				local.origin = at
			pose.append(local if parent < 0 else pose[parent] * local)
			lift = maxf(lift, float(CLEARANCE.get(sk.get_bone_name(i), -9.0)) - pose[i].origin.y)
		at.y += lift
		a.track_set_key_value(hips, k, at)


func _rest_from(sk: Skeleton3D, pose: Animation) -> void :
	for ti in pose.get_track_count():
		var bone: = sk.find_bone(pose.track_get_path(ti).get_concatenated_subnames())
		if bone < 0:
			continue
		var rest: = sk.get_bone_rest(bone)
		match pose.track_get_type(ti):
			Animation.TYPE_ROTATION_3D:
				rest.basis = Basis(pose.rotation_track_interpolate(ti, 0.0))
			Animation.TYPE_POSITION_3D:
				rest.origin = pose.position_track_interpolate(ti, 0.0)
		sk.set_bone_rest(bone, rest)
	var names: = {}
	for k in Retarget.MIXAMO_TO_PROFILE:
		names[Retarget.MIXAMO_TO_PROFILE[k]] = k
	for side in ["Left", "Right"]:
		for f in Retarget.FINGERS:
			for j in 3:
				names[side + Retarget.FINGERS[f] + Retarget.JOINTS[j]] = "%sHand%s%d" % [side, f, j + 1]
	for i in sk.get_bone_count():
		var known: = _profile(sk.get_bone_name(i))
		_renamed[sk.get_bone_name(i)] = names.get(known, "unused_%d" % i)
	for old in _renamed.keys():
		var i: = sk.find_bone(old)
		if i >= 0:
			sk.set_bone_name(i, _renamed[old])


var _renamed: = {}


# Retarget reads Mixamo names, so the clip's tracks need those too.
func _with_bones(a: Animation) -> Animation:
	var out: Animation = a.duplicate(true)
	for ti in out.get_track_count():
		var bone: = String(out.track_get_path(ti).get_concatenated_subnames())
		if _renamed.has(bone):
			out.track_set_path(ti, NodePath("Skeleton3D:" + _renamed[bone]))
	return out
