extends "res://tools/import_universal_anims.gd"
# Converts motion-captured takes from the CMU Graphics Lab library to our
# skeleton and saves them to assets/anim/cmu.res.
# Source: mocap.cs.cmu.edu ("free for use in research and commercial projects
# worldwide"), in Bruce Hahne's 2010 BVH version, whose first frame is a T-pose.
# godot --headless --path . --script res://tools/import_cmu_anims.gd -- <folder with 079/79_15.bvh and so on>
const CMU_OUT: = "res://assets/anim/cmu.res"
const BVH_BONES: = {
	"LowerBack": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Neck1": "", "LeftFingerBase": "", "RightFingerBase": "",
	"LeftHandIndex1": "", "RightHandIndex1": "", "LThumb": "", "RThumb": "", "LHipJoint": "", "RHipJoint": "",
}


# The take as a skeleton resting in its T-pose, with the wanted seconds as a clip.
static func read_bvh(path: String, from: float, to: float) -> Array:
	var sk: = Skeleton3D.new()
	var channels: = []
	var parents: = []
	var lines: = FileAccess.get_file_as_string(path).split("\n")
	var at: = 0
	var end_site: = false
	while not lines[at].begins_with("MOTION"):
		var w: = lines[at].strip_edges().split(" ", false)
		at += 1
		if w.is_empty():
			continue
		match w[0]:
			"ROOT", "JOINT":
				var n: String = w[1]
				var known: String = BVH_BONES.get(n, n)
				var b: = sk.add_bone(known if known != "" else "unused_" + n)
				if not parents.is_empty():
					sk.set_bone_parent(b, parents[-1])
				parents.append(b)
			"End":
				end_site = true
			"OFFSET":
				if not end_site:
					sk.set_bone_rest(parents[-1], Transform3D(Basis(), Vector3(float(w[1]), float(w[2]), float(w[3]))))
			"CHANNELS":
				for c in w.slice(2):
					channels.append([parents[-1], c])
			"}":
				if end_site:
					end_site = false
				else:
					parents.pop_back()
	var step: = float(lines[at + 2].split(":")[1])
	var first: = at + 3
	var count: = 0
	while first + count < lines.size() and lines[first + count].length() > 10:
		count += 1
	var a: = Animation.new()
	var turn: = []
	for b in sk.get_bone_count():
		turn.append(a.add_track(Animation.TYPE_ROTATION_3D))
		a.track_set_path(b, NodePath("Skeleton3D:" + sk.get_bone_name(b)))
	var place: = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(place, NodePath("Skeleton3D:Hips"))
	var tpose: = _frame(lines[first], channels, sk.get_bone_count())
	var begin: = clampi(roundi(from / step), 1, count - 1)
	var stop: = clampi(roundi(to / step), begin, count - 1)
	for f in range(begin, stop + 1, 4):
		var now: = _frame(lines[first + f], channels, sk.get_bone_count())
		for b in sk.get_bone_count():
			a.rotation_track_insert_key(turn[b], (f - begin) * step, now[0][b].get_rotation_quaternion())
		a.position_track_insert_key(place, (f - begin) * step, now[1])
	a.length = (stop - begin) * step
	for b in sk.get_bone_count():
		sk.set_bone_rest(b, Transform3D(tpose[0][b], sk.get_bone_rest(b).origin))
	sk.set_bone_rest(0, Transform3D(tpose[0][0], Vector3.ZERO))
	var low: = 0.0
	for n in ["LeftToeBase", "RightToeBase"]:
		low = minf(low, sk.get_bone_global_rest(sk.find_bone(n)).origin.y)
	sk.set_bone_rest(0, Transform3D(tpose[0][0], Vector3(0, -low, 0)))
	return [sk, a]


static func _frame(line: String, channels: Array, bones: int) -> Array:
	var v: = line.split_floats(" ", false)
	var turns: Array[Basis] = []
	turns.resize(bones)
	turns.fill(Basis())
	var at: = Vector3.ZERO
	for i in channels.size():
		var b: int = channels[i][0]
		match channels[i][1]:
			"Xposition": at.x = v[i]
			"Yposition": at.y = v[i]
			"Zposition": at.z = v[i]
			"Xrotation": turns[b] = turns[b] * Basis(Vector3.RIGHT, deg_to_rad(v[i]))
			"Yrotation": turns[b] = turns[b] * Basis(Vector3.UP, deg_to_rad(v[i]))
			"Zrotation": turns[b] = turns[b] * Basis(Vector3.BACK, deg_to_rad(v[i]))
	return [turns, at]


# saved name: take, first and last second to keep, and:
# loop: the end is blended into the start; over: upper-body clip played over that
# clip's legs; travel: the way the take has to go; meet: how close the wrists have
# to come, in metres; keep: only these parts come from the take, the rest of the body
# stands in the "over" clip; right, left: clip whose finger pose the hand borrows (the takes
# have no fingers).
const TAKES: = {
	"cmu_eat": {"take": "79_15", "from": 1.1, "to": 6.1, "over": "idle", "right": GRIP, "left": GRIP},
	"cmu_drink": {"take": "79_38", "from": 0.85, "to": 4.0, "over": "idle", "right": GRIP},
	"cmu_medicine": {"take": "79_33", "from": 0.85, "to": 4.3, "over": "idle", "right": GRIP, "left": GRIP},
	"cmu_wave": {"take": "143_25", "from": 0.45, "to": 3.1, "over": "idle", "keep": UPPER_BODY},
	"cmu_cheer": {"take": "143_25", "from": 3.15, "to": 4.75, "over": "idle", "keep": UPPER_BODY},
	"cmu_clap": {"take": "21_01", "from": 4.37, "to": 5.47, "loop": true, "meet": 0.18, "over": "idle", "keep": UPPER_BODY},
	# The woman's shoulders are narrower, so hers need less.
	"cmu_clap_f": {"take": "21_01", "from": 4.37, "to": 5.47, "loop": true, "meet": 0.24, "over": "idle", "keep": UPPER_BODY},
	"cmu_point": {"take": "32_12", "from": 29.9, "to": 32.8, "over": "idle", "keep": UPPER_BODY, "right": "aim_pistol"},
	"cmu_offer": {"take": "29_10", "from": 25.7, "to": 26.7, "over": "idle", "keep": RIGHT_ARM + ["Spine", "Chest", "UpperChest", "Neck", "Head"]},
	"cmu_salute": {"take": "86_09", "from": 11.2, "to": 13.7, "over": "idle", "keep": RIGHT_ARM + ["Neck", "Head"]},
	"cmu_crawl": {"take": "133_01", "from": 5.1, "to": 7.3, "loop": true, "travel": Vector3.BACK},
	"cmu_drag": {"take": "81_08", "from": 5.47, "to": 8.03, "loop": true, "travel": Vector3.FORWARD, "right": GRIP, "left": GRIP},
	"cmu_sneak_right": {"take": "139_15", "from": 1.93, "to": 3.43, "loop": true, "travel": Vector3.LEFT},
	"cmu_sneak_left": {"take": "139_15", "from": 6.7, "to": 8.23, "loop": true, "travel": Vector3.RIGHT},
}
const UPPER_BODY: = [
	"Spine", "Chest", "UpperChest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
]
const RIGHT_ARM: = ["RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
const GRIP: = "pistol_idle"
const BLEND: = 0.25


func _initialize() -> void :
	var folder: String = OS.get_cmdline_user_args()[0]
	var moves: AnimationLibrary = load("res://assets/anim/player.res")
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
	for key in TAKES:
		var out: = convert_take(folder, TAKES[key], dst, moves)
		_finish(out, raw)
		for side in ["Left", "Right"]:
			_copy_fingers(out, moves.get_animation(TAKES[key].get(side.to_lower(), "idle")), side)
		lib.add_animation(key, out)
		print("%-16s %.2f s, %.2f m/s" % [key, out.length, out.get_meta("authored_speed")])
	hero.free()
	var saved: = ResourceSaver.save(lib, CMU_OUT, ResourceSaver.FLAG_COMPRESS)
	print("saved ", error_string(saved))
	quit(saved)


func convert_take(folder: String, spec: Dictionary, dst: Skeleton3D, moves: AnimationLibrary) -> Animation:
	var take: String = spec.take
	var loops: bool = spec.get("loop", false)
	var lead: = BLEND if loops else 0.0
	var read: = read_bvh(folder.path_join("%03d/%s.bvh" % [int(take.get_slice("_", 0)), take]), spec.from - lead, spec.to)
	var out: = Retarget.retarget(read[0], read[1], dst, loops, false, true)
	read[0].free()
	_face_forward(out, dst, spec.get("travel", Vector3.ZERO))
	if loops:
		out = _close_loop(out, lead)
	_stand_on_floor(out, dst)
	if spec.has("over"):
		_turn_spine(out, moves.get_animation(spec.over))
	if spec.has("keep"):
		_stand_in(out, moves.get_animation(spec.over), spec.keep)
	if spec.has("meet"):
		_bring_hands_together(out, dst, spec.meet)
	return out


# Our characters have broader shoulders than the actor, so hands that met in the
# studio stay apart. Turn both upper arms inward until the wrists come this close.
func _bring_hands_together(a: Animation, sk: Skeleton3D, gap: float) -> void :
	var arms: = {"LeftUpperArm": - 1.0, "RightUpperArm": 1.0}
	var turned: = 0.0
	while _closest_hands(a, sk) > gap and turned < 30.0:
		for arm in arms:
			var ti: = _rotation_track(a, arm)
			for k in a.track_get_key_count(ti):
				var shoulder: = _pose_at(a, sk, a.track_get_key_time(ti, k))[sk.get_bone_parent(sk.find_bone(arm))].basis.get_rotation_quaternion()
				var inward: = Quaternion(Vector3.UP, deg_to_rad(arms[arm]))
				a.track_set_key_value(ti, k, (shoulder.inverse() * inward * shoulder * (a.track_get_key_value(ti, k) as Quaternion)).normalized())
		turned += 1.0
	print("arms turned inward by %d degrees" % roundi(turned))


func _closest_hands(a: Animation, sk: Skeleton3D) -> float:
	var closest: = 9.0
	for f in roundi(a.length * Retarget.FPS) + 1:
		var pose: = _pose_at(a, sk, f / Retarget.FPS)
		closest = minf(closest, pose[sk.find_bone("LeftHand")].origin.distance_to(pose[sk.find_bone("RightHand")].origin))
	return closest


func _pose_at(a: Animation, sk: Skeleton3D, t: float) -> Array[Transform3D]:
	var pose: Array[Transform3D] = []
	for i in sk.get_bone_count():
		var local: = sk.get_bone_rest(i)
		var ti: = _rotation_track(a, sk.get_bone_name(i))
		if ti >= 0:
			local.basis = Basis(a.rotation_track_interpolate(ti, t))
		var parent: = sk.get_bone_parent(i)
		pose.append(local if parent < 0 else pose[parent] * local)
	return pose


func _stand_in(a: Animation, pose: Animation, keep: Array) -> void :
	for ti in a.get_track_count():
		var bone: = String(a.track_get_path(ti).get_concatenated_subnames())
		if bone in keep:
			continue
		for from in pose.get_track_count():
			if pose.track_get_type(from) != a.track_get_type(ti) or Retarget.profile_name(String(pose.track_get_path(from).get_concatenated_subnames())) != bone:
				continue
			for k in a.track_get_key_count(ti):
				var t: = a.track_get_key_time(ti, k)
				if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
					a.track_set_key_value(ti, k, pose.position_track_interpolate(from, t))
				else:
					a.track_set_key_value(ti, k, pose.rotation_track_interpolate(from, t))


func _hips_place(a: Animation) -> int:
	for ti in a.get_track_count():
		if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			return ti
	return -1


# The actors face any way in the studio. Turn the take so the hips face forward
# on average, or so the take travels the way it should (+Z is ahead, +X the
# character's left), and start it over the character's own spot.
func _face_forward(a: Animation, sk: Skeleton3D, travel: Vector3) -> void :
	var turn: = _rotation_track(a, "Hips")
	var place: = _hips_place(a)
	var rest: = sk.get_bone_rest(sk.find_bone("Hips")).basis.get_rotation_quaternion()
	var ahead: = Vector3.ZERO
	for k in a.track_get_key_count(turn):
		var left: = (a.track_get_key_value(turn, k) as Quaternion) * rest.inverse() * Vector3.RIGHT
		ahead += Vector3(left.x, 0, left.z).normalized().cross(Vector3.UP)
	var back: = Quaternion(Vector3.UP, - atan2(ahead.x, ahead.z))
	if travel != Vector3.ZERO:
		var went: Vector3 = a.track_get_key_value(place, a.track_get_key_count(place) - 1) - a.track_get_key_value(place, 0)
		back = Quaternion(Vector3.UP, atan2(travel.x, travel.z) - atan2(went.x, went.z))
	var start: = back * (a.track_get_key_value(place, 0) as Vector3)
	for k in a.track_get_key_count(turn):
		a.track_set_key_value(turn, k, (back * (a.track_get_key_value(turn, k) as Quaternion)).normalized())
	for k in a.track_get_key_count(place):
		a.track_set_key_value(place, k, back * (a.track_get_key_value(place, k) as Vector3) - Vector3(start.x, 0, start.z))


# The take starts `lead` seconds early. Its last `lead` seconds blend into that
# run-up, so the loop closes without a jump. The steady travel comes out.
func _close_loop(a: Animation, lead: float) -> Animation:
	var out: = Animation.new()
	out.length = a.length - lead
	out.loop_mode = Animation.LOOP_LINEAR
	var place: = _hips_place(a)
	var step: Vector3 = a.position_track_interpolate(place, a.length) - a.position_track_interpolate(place, lead)
	var travel: = Vector2(step.x, step.z).length()
	step /= out.length
	var frames: = roundi(out.length * Retarget.FPS)
	for ti in a.get_track_count():
		var nt: = out.add_track(a.track_get_type(ti))
		out.track_set_path(nt, a.track_get_path(ti))
		for f in frames + 1:
			var t: = out.length * f / frames
			var w: = smoothstep(out.length - lead, out.length, t)
			if ti == place:
				var p: = a.position_track_interpolate(ti, t + lead) - step * t
				var q: = a.position_track_interpolate(ti, maxf(0.0, t + lead - out.length)) - step * (t - out.length)
				out.position_track_insert_key(nt, t, p.lerp(q, w))
			else:
				var p: = a.rotation_track_interpolate(ti, t + lead)
				out.rotation_track_insert_key(nt, t, p.slerp(a.rotation_track_interpolate(ti, maxf(0.0, t + lead - out.length)), w))
	var start: Vector3 = out.track_get_key_value(place, 0)
	for k in out.track_get_key_count(place):
		out.track_set_key_value(place, k, (out.track_get_key_value(place, k) as Vector3) - Vector3(start.x, 0, start.z))
	out.set_meta("authored_speed", snappedf(travel / out.length, 0.01))
	out.set_meta("speed_source", "root")
	out.set_meta("in_place", true)
	return out


# The studio floor and ours differ by a few centimetres.
func _stand_on_floor(a: Animation, sk: Skeleton3D) -> void :
	var place: = _hips_place(a)
	var before: = []
	for k in a.track_get_key_count(place):
		before.append((a.track_get_key_value(place, k) as Vector3).y)
		a.track_set_key_value(place, k, (a.track_get_key_value(place, k) as Vector3) - Vector3(0, 5, 0))
	_keep_above_floor(a, sk)
	var lifts: = []
	for k in before.size():
		lifts.append((a.track_get_key_value(place, k) as Vector3).y - before[k])
	var usual: = lifts.duplicate()
	usual.sort()
	for k in before.size():
		var p: Vector3 = a.track_get_key_value(place, k)
		a.track_set_key_value(place, k, Vector3(p.x, before[k] + maxf(lifts[k], usual[usual.size() / 2]), p.z))


func _copy_fingers(a: Animation, from: Animation, side: String) -> void :
	for ti in from.get_track_count():
		var bone: = String(from.track_get_path(ti).get_concatenated_subnames())
		if from.track_get_type(ti) != Animation.TYPE_ROTATION_3D or not bone.contains(side + "Hand") or bone.ends_with(side + "Hand"):
			continue
		var nt: = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(nt, NodePath("Skeleton3D:" + bone))
		a.rotation_track_insert_key(nt, 0.0, from.rotation_track_interpolate(ti, 0.0))
