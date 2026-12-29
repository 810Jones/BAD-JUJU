class_name PlayerAnim
extends Node











# These start below the ground the character ends up on.
const RISES_FROM_BELOW: = [&"climb_out"]
const LOCO_STATES: = ["stand", "crouch", "air", "swim", "tread", "drown", "downed", "downed_crawl", "dead_a", "dead_b", 
	"dead_c", "emote_0", "emote_1", "emote_2", "emote_3", "emote_4", "emote_5", "emote_6", "emote_7", "helper", "hurt", "drag"]
const XFADE: = 0.2

const GAIT_SPEEDS: = [0.0, 1.4, 3.6, 5.6]
# Speeds, for a 1.8 m body, where walk, run and sprint take over.
const GAIT_STARTS: = [0.1, 2.6, 5.2]
const GAIT_HOLD: = 0.08
const GAIT_RATE: = 6.0

var tree: AnimationTree
var body: MixamoCharacter
var gait_speeds: Array = GAIT_SPEEDS.duplicate()
var back_speeds: Array = GAIT_SPEEDS.duplicate()
var side_speeds: Array = GAIT_SPEEDS.duplicate()
var hurt_speeds: Array = GAIT_SPEEDS.duplicate()
var hurt_back_speeds: Array = GAIT_SPEEDS.duplicate()
var gait_now: = 0.0
var _gait_target: = 0
var _move_dir: = Vector2(0, 1)
var sources: = {}
var _loco_pb: AnimationNodeStateMachinePlayback
var _state: = "stand"
var _upper_anim: AnimationNodeAnimation
var _full_anim: AnimationNodeAnimation
var _full_shot: AnimationNodeOneShot
var _hips: = -1
var _toes: = []
var _hold_anim: AnimationNodeAnimation
var _hold_other: AnimationNodeAnimation
var _hold_side: = 0.0
var _hold_mix: = 0.0
var hold_role: = ""
var _hold_to: = 0.0
var _hold_now: = 0.0
var _driven: = false
var speed: = 0.0
var local_dir: = Vector2.ZERO
var rate: = 1.0


func setup(p_body: MixamoCharacter, p_sources: Dictionary) -> void :
	body = p_body
	sources = p_sources
	_hips = body.skeleton.find_bone("Hips")
	_toes = [body.skeleton.find_bone("LeftToes"), body.skeleton.find_bone("RightToes")]
	_measure_gaits()
	tree = AnimationTree.new()
	tree.name = "PlayerAnimTree"
	body.model.add_child(tree)
	tree.root_node = tree.get_path_to(body.model)
	tree.anim_player = tree.get_path_to(body.anim)
	var bt: = AnimationNodeBlendTree.new()
	var sm: = _build_loco()
	bt.add_node("loco", sm, Vector2(0, 0))
	var ts: = AnimationNodeTimeScale.new()
	bt.add_node("rate", ts, Vector2(200, 0))
	bt.connect_node("rate", 0, "loco")
	var upper: = AnimationNodeOneShot.new()
	upper.fadein_time = 0.08
	upper.fadeout_time = 0.18
	upper.filter_enabled = true
	for path in _upper_paths():
		upper.set_filter_path(path, true)
	bt.add_node("upper", upper, Vector2(400, 0))
	var hold: = AnimationNodeBlend2.new()
	hold.filter_enabled = true
	for path in _upper_paths():
		hold.set_filter_path(path, true)
	bt.add_node("hold", hold, Vector2(300, 0))
	_hold_anim = AnimationNodeAnimation.new()
	_hold_anim.animation = &"idle"
	bt.add_node("hold_clip", _hold_anim, Vector2(300, 300))
	bt.connect_node("hold", 0, "rate")
	# Two clip slots, so a change of direction crossfades instead of jumping.
	_hold_other = AnimationNodeAnimation.new()
	_hold_other.animation = &"idle"
	bt.add_node("hold_clip_b", _hold_other, Vector2(300, 400))
	bt.add_node("hold_mix", AnimationNodeBlend2.new(), Vector2(300, 250))
	bt.connect_node("hold_mix", 0, "hold_clip")
	bt.connect_node("hold_mix", 1, "hold_clip_b")
	bt.add_node("hold_rate", AnimationNodeTimeScale.new(), Vector2(300, 200))
	bt.connect_node("hold_rate", 0, "hold_mix")
	bt.connect_node("hold", 1, "hold_rate")
	_upper_anim = AnimationNodeAnimation.new()
	_upper_anim.animation = &"fire"
	bt.add_node("upper_clip", _upper_anim, Vector2(200, 200))
	bt.add_node("upper_rate", AnimationNodeTimeScale.new(), Vector2(300, 200))
	bt.connect_node("upper_rate", 0, "upper_clip")
	bt.connect_node("upper", 0, "hold")
	bt.connect_node("upper", 1, "upper_rate")
	var full: = AnimationNodeOneShot.new()
	_full_shot = full
	full.fadeout_time = 0.2
	# Keep the state below moving, so a change of state has finished blending
	# by the time this clip fades out.
	full.sync = true
	bt.add_node("full", full, Vector2(600, 0))
	_full_anim = AnimationNodeAnimation.new()
	_full_anim.animation = &"land"
	bt.add_node("full_clip", _full_anim, Vector2(400, 200))
	bt.add_node("full_rate", AnimationNodeTimeScale.new(), Vector2(500, 200))
	bt.connect_node("full_rate", 0, "full_clip")
	bt.connect_node("full", 0, "upper")
	bt.connect_node("full", 1, "full_rate")
	bt.connect_node("output", 0, "full")
	tree.tree_root = bt
	tree.active = true
	tree.mixer_applied.connect(_keep_feet_up)
	tree.set("parameters/hold/blend_amount", 0.0)
	tree.set("parameters/upper_rate/scale", 1.0)
	tree.set("parameters/full_rate/scale", 1.0)
	_loco_pb = tree.get("parameters/loco/playback")


func _build_loco() -> AnimationNodeStateMachine:
	var sm: = AnimationNodeStateMachine.new()
	sm.add_node("stand", _blend_moves(["idle", "walk", "walk_back", "strafe_l", "strafe_r", "run", "run_back", "sprint", "strafe_run_l", "strafe_run_r"]))
	sm.add_node("crouch", _blend_moves(["crouch_idle", "crouch_walk", "crouch_back", "crouch_left", "crouch_right", "", "", ""]))
	sm.add_node("air", _anim("jump_air"))
	var swim: = AnimationNodeBlendSpace1D.new()
	swim.add_blend_point(_anim("tread"), 0.0, -1, &"tread")
	swim.add_blend_point(_anim("swim"), 1.0, -1, &"swim")
	sm.add_node("swim", swim)
	sm.add_node("tread", _anim("tread"))
	sm.add_node("drown", _anim("drown"))
	sm.add_node("downed", _anim("downed"))
	sm.add_node("downed_crawl", _anim("downed_crawl"))
	sm.add_node("dead_a", _anim("death"))
	sm.add_node("dead_b", _anim("death_b"))
	sm.add_node("dead_c", _anim("death_c"))
	for i in AnimRoles.EMOTES.size():
		sm.add_node("emote_%d" % i, _anim("emote_" + AnimRoles.EMOTES[i]))
	sm.add_node("helper", _anim("revive_helper"))

	sm.add_node("hurt", _blend_moves(["injured_idle", "injured_walk", "injured_back", "strafe_l", "strafe_r", "injured_run", "injured_run_back", "injured_run", "strafe_run_l", "strafe_run_r"]))
	sm.add_node("drag", _anim("drag"))
	var start: = AnimationNodeStateMachineTransition.new()
	start.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition("Start", "stand", start)
	for a in LOCO_STATES:
		for b in LOCO_STATES:
			if a == b:
				continue
			var tr: = AnimationNodeStateMachineTransition.new()
			tr.xfade_time = XFADE
			tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			sm.add_transition(a, b, tr)
	return sm


func _anim(role: String) -> AnimationNodeAnimation:
	var n: = AnimationNodeAnimation.new()
	n.animation = StringName(role)
	return n



func _blend_moves(roles: Array) -> AnimationNodeBlendSpace2D:
	var bs: = AnimationNodeBlendSpace2D.new()
	bs.sync = true
	bs.min_space = Vector2(-2.5, -2.5)
	bs.max_space = Vector2(2.5, 3.5)
	var pts: = [Vector2(0, 0), Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 2), Vector2(0, -2), Vector2(0, 3), Vector2(-2, 0), Vector2(2, 0)]
	for i in roles.size():
		if roles[i] != "":
			bs.add_blend_point(_anim(roles[i]), pts[i], -1, StringName("p%d" % i))
	return bs


func _upper_paths() -> Array:
	var out: = []
	var sk: = body.skeleton
	var root: = sk.find_bone("Spine")
	if root < 0:
		return out
	var legs: = [sk.find_bone("LeftUpperLeg"), sk.find_bone("RightUpperLeg")]
	var stack: = [root]
	while not stack.is_empty():
		var b: int = stack.pop_back()
		if b in legs:
			continue
		out.append(NodePath("Skeleton3D:" + sk.get_bone_name(b)))
		for c in sk.get_bone_children(b):
			stack.append(c)
	return out


static func authored_at(g: float, h: float, speeds: Array = GAIT_SPEEDS) -> float:
	var i: = clampi(int(floor(g)), 0, speeds.size() - 2)
	var f: = clampf(g - i, 0.0, 1.0)
	return lerpf(speeds[i], speeds[i + 1], f) * h / AnimRoles.REF_HEIGHT




func _measure_gaits() -> void :
	gait_speeds = _speeds_of(["walk", "run", "sprint"])
	back_speeds = _speeds_of(["walk_back", "run_back", "run_back"])
	side_speeds = _speeds_of(["strafe_l", "strafe_run_l", "strafe_run_l"])
	hurt_speeds = _speeds_of(["injured_walk", "injured_run", "injured_run"])
	hurt_back_speeds = _speeds_of(["injured_back", "injured_run_back", "injured_run_back"])


func _speeds_of(clips: Array) -> Array:
	var out: = [0.0]
	for i in clips.size():
		var role: String = clips[i]
		var a: Animation = body.anim.get_animation(role) if body.anim.has_animation(role) else null
		out.append(AnimRoles.authored_speed("player", role, a, AnimRoles.REF_HEIGHT) if is_real(role) else float(GAIT_SPEEDS[i + 1]))
	return out



func set_move(local_v: Vector2) -> void :
	_driven = true
	speed = local_v.length()
	local_dir = local_v / speed if speed > 0.01 else Vector2.ZERO
	var ref_speed: = speed * AnimRoles.REF_HEIGHT / maxf(body.height, 0.1)
	_gait_target = pick_gait(ref_speed, _gait_target)
	if _gait_target > 0:
		_move_dir = local_dir


# Mixing two gaits whose strides are out of step drags the feet, so a steady
# speed always plays one clip and only a change of pace crossfades.
static func pick_gait(ref_speed: float, current: = 0) -> int:
	var g: = 0
	for i in GAIT_STARTS.size():
		var start: float = GAIT_STARTS[i]
		if ref_speed >= start - (GAIT_HOLD * start if current > i else 0.0):
			g = i + 1
	return g


func _advance_gait(delta: float) -> void :
	gait_now = move_toward(gait_now, float(_gait_target), delta * GAIT_RATE)
	var side: = minf(gait_now, 2.0)
	var pos: = Vector2(_move_dir.x * side, _move_dir.y * (gait_now if _move_dir.y > 0.0 else side))
	tree.set("parameters/loco/stand/blend_position", pos)
	tree.set("parameters/loco/hurt/blend_position", pos)
	tree.set("parameters/loco/crouch/blend_position", _move_dir * minf(gait_now, 1.0))
	tree.set("parameters/loco/swim/blend_position", 1.0 if speed > 0.2 else 0.0)
	var h: = body.height
	var hurt: = _state == "hurt"
	var ahead: = hurt_speeds if hurt else gait_speeds
	var fwd: = authored_at(gait_now, h, ahead if _move_dir.y >= 0.0 else (hurt_back_speeds if hurt else back_speeds))
	var authored: = lerpf(fwd, authored_at(gait_now, h, side_speeds), _move_dir.x * _move_dir.x)
	if _state in ["crouch", "swim", "downed_crawl", "drag"]:
		var role: = _state
		if _state == "crouch":
			role = "crouch_walk" if absf(_move_dir.y) >= absf(_move_dir.x) else ("crouch_left" if _move_dir.x < 0.0 else "crouch_right")
		authored = AnimRoles.authored_speed("player", role, body.anim.get_animation(role) if body.anim.has_animation(role) else null, h)
	rate = AnimRoles.match_rate(speed, authored) if speed > 0.05 and _state in ["stand", "crouch", "swim", "downed_crawl", "hurt", "drag"] else 1.0
	tree.set("parameters/rate/scale", rate)


func set_state(s: String) -> void :
	if s == _state or not s in LOCO_STATES:
		return
	_state = s
	_loco_pb.travel(s)


func state() -> String:
	return _state


func from_locomotion(st: int, moving: bool, emote: int, injured: = false, dragging: = false) -> String:
	if st == Locomotion.State.STAND and dragging:
		return "drag"

	if st == Locomotion.State.STAND and injured and is_real("injured_idle"):
		return "hurt"
	match st:
		Locomotion.State.CROUCH:
			return "crouch"
		Locomotion.State.AIR:
			# The fitted jump clip covers the whole body; keep the gait running below it.
			return "stand" if is_real("jump_up") else "air"
		Locomotion.State.SWIM:
			return "swim"
		Locomotion.State.TREAD:
			return "tread"
		Locomotion.State.DROWN:
			return "drown"
		Locomotion.State.DOWNED:
			return "downed_crawl" if moving else "downed"
		Locomotion.State.EMOTE:
			return "emote_%d" % clampi(emote, 0, 7)
		Locomotion.State.DEAD:
			return _state if _state.begins_with("dead") else "dead_a"
	return "stand"


func upper(role: String, p_rate: = 1.0) -> void :
	if not _has(role):
		return
	_upper_anim.animation = StringName(role)
	tree.set("parameters/upper_rate/scale", clampf(p_rate, 0.25, 4.0))
	tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func full(role: String, p_rate: = 1.0) -> void :
	if not _has(role):
		return
	_full_anim.animation = StringName(role)
	# A slow fade from standing would push the feet through the floor.
	_full_shot.fadein_time = 0.0 if role == "downed_fall" else 0.1
	tree.set("parameters/full_rate/scale", clampf(p_rate, 0.25, 4.0))
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)




func set_hold(role: String, amount: = 1.0) -> void :
	if role == "" or not _has(role):
		_hold_to = 0.0
		hold_role = ""
		return
	if role != hold_role:
		_hold_side = 1.0 - _hold_side
		(_hold_anim if _hold_side == 0.0 else _hold_other).animation = StringName(role)
		if _hold_now <= 0.0:
			_hold_mix = _hold_side
		hold_role = role
		var hold: AnimationNodeBlend2 = tree.tree_root.get_node("hold") as AnimationNodeBlend2
		if hold:
			hold.filter_enabled = not (role.begins_with("aim_pistol") or role.begins_with("pistol_") or role.begins_with("gesture_"))
	_hold_to = clampf(amount, 0.0, 1.0)



# Crossfading into or out of a full-body clip straightens the legs faster than
# the hips rise, which pushes the feet into the floor. Raise the hips to match.
func _keep_feet_up() -> void :
	if not tree.get("parameters/full/active") or _full_anim.animation in RISES_FROM_BELOW:
		return
	var sk: = body.skeleton
	var low: = 0.0
	for b in _toes:
		low = minf(low, sk.get_bone_global_pose(b).origin.y)
	if low < 0.0:
		var hips: = sk.get_bone_pose_position(_hips)
		sk.set_bone_pose_position(_hips, hips - Vector3(0, low, 0))


# A hold clip that also moves the legs has to keep pace with the body.
func _hold_rate() -> float:
	if speed < 0.05 or not (hold_role.begins_with("pistol_") or hold_role.ends_with("_move")):
		return 1.0
	var a: = body.anim.get_animation(hold_role)
	return AnimRoles.match_rate(speed, AnimRoles.authored_speed("player", hold_role, a, body.height))


# Falling down or getting up: the clip needs the arms to itself.
func is_on_floor_clip() -> bool:
	return _full_anim.animation in [&"downed_fall", &"revive_getup"] and tree.get("parameters/full/active")


func end_full() -> void :
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func length_of(role: String) -> float:
	return body.anim.get_animation(role).length if _has(role) else 0.0


func is_real(role: String) -> bool:
	return str(sources.get(role, "")) == "mixamo"


func _has(role: String) -> bool:
	return body.anim.has_animation(role)


func die(variant: int) -> void :
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	set_state(["dead_a", "dead_b", "dead_c"][clampi(variant, 0, 2)])


func revive() -> void :
	set_state("stand")
	full("revive_getup")



func legacy(anim_name: String, spd: float) -> void :
	if _driven:
		return
	match anim_name:
		"idle":
			_apply_legacy(Vector2.ZERO)
		"run", "walk":
			_apply_legacy(Vector2(0, 4.0 * spd / 1.5 if anim_name == "run" else 1.4 * spd))


func _apply_legacy(v: Vector2) -> void :
	set_move(v)
	_driven = false


func _process(delta: float) -> void :
	_advance_gait(delta)
	_hold_now = move_toward(_hold_now, _hold_to, delta * 8.0)
	tree.set("parameters/hold/blend_amount", _hold_now)
	_hold_mix = move_toward(_hold_mix, _hold_side, delta * 6.0)
	tree.set("parameters/hold_mix/blend_amount", _hold_mix)
	tree.set("parameters/hold_rate/scale", _hold_rate())
	_driven = false
