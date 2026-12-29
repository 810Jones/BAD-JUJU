extends SceneTree
# Checks each move on its own, for the man, the woman and Agent Jones.
# godot --headless --fixed-fps 60 --path . --script res://tests/player_moves.gd
const WHO: = ["survivor_m", "survivor_f", "agent_jones"]
# move: local velocity in m/s, sideways then forward. Positive x is the right.
const GAITS: = {
	"walk": Vector2(0, 1.6), "walk back": Vector2(0, -1.6), "walk left": Vector2(-1.6, 0), "walk right": Vector2(1.6, 0),
	"run": Vector2(0, 4.0), "run back": Vector2(0, -4.0), "run left": Vector2(-4.0, 0), "run right": Vector2(4.0, 0),
	"sprint": Vector2(0, 6.2),
	"crouch walk": Vector2(0, 2.0), "crouch back": Vector2(0, -2.0),
	"hurt walk": Vector2(0, 1.6), "hurt back": Vector2(0, -1.6), "hurt run": Vector2(0, 4.0), "hurt run back": Vector2(0, -4.0),
	"pistol walk": Vector2(0, 1.6), "pistol run": Vector2(0, 4.0), "pistol back": Vector2(0, -1.6), "pistol left": Vector2(-1.6, 0), "pistol right": Vector2(1.6, 0),
	"pistol run back": Vector2(0, -4.0), "pistol run left": Vector2(-4.0, 0), "pistol run right": Vector2(4.0, 0),
	"revolver walk": Vector2(0, 1.6), "revolver run": Vector2(0, 4.0), "carry walk": Vector2(0, 1.6),
	"rifle walk": Vector2(0, 1.6), "rifle run": Vector2(0, 4.0),
}
# Moves played once from standing: what is held, then the longest it may take.
const ACTIONS: = {
	"hit": ["", 1.0], "reload pistol": ["pistol", 2.0], "fire pistol": ["pistol", 1.0], "reload revolver": ["revolver", 2.0], "fire revolver": ["revolver", 1.0], "reload rifle": ["rifle", 2.6], "reload shotgun": ["shotgun", 2.6], "fire rifle": ["rifle", 1.0], "fire smg": ["smg", 1.0], "fire shotgun": ["shotgun", 1.0],
	"throw": ["", 1.6], "out of breath": ["", 3.2],
	"pick up": ["", 1.2], "use panel": ["", 2.4], "refuel": ["", 4.2], "knocked down, up": ["", 4.0],
}
const HOLDS: = {"swim": "swim", "tread": "tread", "downed": "downed", "helper": "revive_helper", "emote_4": "emote_dance", "emote_5": "emote_taunt", "emote_7": "emote_victory", "hurt": "injured_idle"}
# weapon: swung as a heavy attack, as main.gd does
const SWINGS: = {"machete": false, "bat": false, "crowbar": false, "axe": true, "sledgehammer": true}
# Carried without a target, so nothing is aimed.
const CARRIED: = [["melee", "bat"], ["melee", "axe"], ["melee", "machete"], ["gun", "pistol"], ["gun", "rifle"]]
const JOINTS: = ["Hips", "Chest", "Head", "LeftHand", "RightHand", "LeftLowerLeg", "RightLowerLeg", "LeftToes", "RightToes"]
# Share of the speed a planted toe may slip. Mixamo's own backward clips scuff:
# up to 36% in the run and 41% in the limp, measured on the untouched clips.
const SLIDE: = 0.25
const SCUFFS: = {"run back": 0.3, "hurt back": 0.4, "hurt run back": 0.35}
const FEET: = ["LeftToes", "RightToes"]
var failed: = 0
var floors: = {}


func _initialize() -> void :
	_run.call_deferred()


func _run() -> void :
	for who in WHO:
		await _stand(who)
	for move in GAITS:
		for who in WHO:
			await _gait(who, move, GAITS[move])
	for gear in CARRIED:
		for who in WHO:
			await _carry_run(who, gear[0], gear[1])
	for who in WHO:
		await _turn(who)
	for who in WHO:
		await _jump(who, 0.0)
	for who in WHO:
		await _jump(who, 4.0)
	for weapon in SWINGS:
		for who in WHO:
			await _swing(who, weapon, SWINGS[weapon])
	for move in ACTIONS:
		for who in WHO:
			await _action(who, move, ACTIONS[move][0], ACTIONS[move][1])
	for state in HOLDS:
		for who in WHO:
			await _hold(who, state, HOLDS[state])
	for who in WHO:
		await _death(who)
	print("PASS every move" if failed == 0 else "FAILED %d checks" % failed)
	quit(0 if failed == 0 else 1)


func _make(who: String) -> GameCharacter:
	var g: = GameCharacter.new()
	if who == "agent_jones":
		g.set_meta("agent_jones", true)
	root.add_child(g)
	g.setup()
	if who == "survivor_f":
		g.apply_look({"body": 1})
	assert (g.body_key == who)
	return g


func _bone(g: GameCharacter, bone: String) -> Vector3:
	var sk: = g.body.skeleton
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin


func _low(g: GameCharacter) -> float:
	return minf(_bone(g, FEET[0]).y, _bone(g, FEET[1]).y)


func _step(g: GameCharacter, m: Locomotion, v: Vector2) -> void :
	m.tick(1.0 / 60.0, v.length() > 0.1, 0.0)
	g.drive(m, v)
	await process_frame


func _report(move: String, who: String, ok: bool, detail: String) -> void :
	if not ok:
		failed += 1
	print("%s  %-13s %-12s %s" % ["ok  " if ok else "FAIL", move, who, detail])


func _stand(who: String) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	for i in 60:
		await _step(g, m, Vector2.ZERO)
	var a: = _bone(g, "LeftToes")
	for i in 60:
		await _step(g, m, Vector2.ZERO)
	floors[who] = _low(g)
	_report("idle", who, a.distance_to(_bone(g, "LeftToes")) < 0.03 and absf(floors[who]) < 0.05, "toe height %.3f" % floors[who])
	g.free()


func _gait(who: String, move: String, v: Vector2) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	m.crouch = move.begins_with("crouch")
	m.injured = move.begins_with("hurt")
	m.carrying = move.begins_with("carry")
	if move.get_slice(" ", 0) in ["pistol", "revolver", "rifle"]:
		g.hold("gun", move.get_slice(" ", 0), true)
	for i in 90:
		await _step(g, m, v)
	var low: = 9.0
	var drift: = 0.0
	var path: = [[], []]
	for i in 120:
		await _step(g, m, v)
		low = minf(low, _low(g))
		var hips: = _bone(g, "Hips")
		drift = maxf(drift, Vector2(hips.x, hips.z).length())
		for s in 2:
			path[s].append(_bone(g, FEET[s]))
	# While a toe is planted it should move back exactly as fast as the body moves on.
	var slide: = []
	var ground: = Vector2( - v.x, v.y)
	for s in 2:
		var foot_low: = 9.0
		for p in path[s]:
			foot_low = minf(foot_low, p.y)
		for i in range(1, path[s].size()):
			var a: Vector3 = path[s][i - 1]
			var b: Vector3 = path[s][i]
			if a.y < foot_low + 0.02 and b.y < foot_low + 0.02:
				slide.append(((Vector2(b.x - a.x, b.z - a.z) * 60.0) + ground).length())
	slide.sort()
	var skate: float = slide[slide.size() / 2] / v.length() if not slide.is_empty() else 1.0
	_report(move, who, absf(low - floors[who]) < 0.05 and drift < 0.25 and skate < SCUFFS.get(move, SLIDE), "toe height %.3f, drift %.2f m, foot slide %d%%" % [low, drift, roundi(skate * 100.0)])
	g.free()


# The arm has to keep swinging with something in the hand. CombatPose has the last
# word on the arms, so read the grip it reports instead of the bones.
func _carry_run(who: String, kind: String, id: String) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	g.hold(kind, id, false)
	var swing: = {}
	for pace in {"walk": 1.6, "run": 4.0}.values():
		for i in 90:
			await _step(g, m, Vector2(0, pace))
		var front: = -9.0
		var back: = 9.0
		for i in 80:
			await _step(g, m, Vector2(0, pace))
			front = maxf(front, g.pose.grip.dot(g.pose._F))
			back = minf(back, g.pose.grip.dot(g.pose._F))
		swing[pace] = front - back
	_report("carry " + id, who, swing[1.6] > 0.25 and swing[4.0] > 0.4, "hand swings %.2f m walking, %.2f m running" % [swing[1.6], swing[4.0]])
	g.free()


# A quarter turn at a run takes a moment, ends facing the new way and keeps the
# legs stepping forward instead of sideways.
func _turn(who: String) -> void :
	var p: = Player.new()
	if who == "agent_jones":
		p.set_meta("agent_jones", true)
	root.add_child(p)
	p.setup()
	if who == "survivor_f":
		p.apply_look({"body": 1})
	for i in 60:
		p.move(Vector2(0, 1), 1.0 / 60.0)
	var took: = -1.0
	var side: = 0.0
	var lean: = 0.0
	for i in 60:
		p.move(Vector2(1, 0), 1.0 / 60.0)
		side = maxf(side, absf(p.local_velocity().x))
		lean = maxf(lean, absf(p.avatar.rotation.z))
		if took < 0.0 and absf(angle_difference(p.rotation.y, PI / 2.0)) < 0.15:
			took = i / 60.0
	_report("turn", who, took > 0.12 and took < 0.4 and side < 0.01 and lean > 0.04 and absf(p.avatar.rotation.z) < 0.02, "faces the new way after %.2f s, leans %d degrees" % [took, roundi(rad_to_deg(lean))])
	p.free()


func _jump(who: String, speed: float) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	var v: = Vector2(0, speed)
	for i in 60:
		await _step(g, m, v)
	m.request_jump()
	var gap: = 0.0
	var peak: = 0.0
	var landed: = -1
	var land_low: = 0.0
	for i in 120:
		await _step(g, m, v)
		if m.airborne:
			peak = maxf(peak, _low(g))
			gap = maxf(gap, m.air_y - _low(g))
		elif landed < 0:
			landed = i
			land_low = _low(g)
	var end: = _low(g)
	var ok: = gap < 0.08 and peak > 0.6 and absf(land_low - floors[who]) < 0.06
	if speed == 0.0:
		ok = ok and absf(end - floors[who]) < 0.03
	_report("jump" if speed == 0.0 else "running jump", who, ok, "toes reach %.2f m, land after %.2f s at %.3f" % [peak, landed / 60.0, land_low])
	g.free()


# The weapon has to be out in front when the game counts the hit: the hand may
# not reach its furthest point long before or after that.
func _swing(who: String, weapon: String, heavy: bool) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	g.hold("melee", weapon, false)
	for i in 120:
		await _step(g, m, Vector2.ZERO)
	var hit: = g.swing(heavy)
	var at: = 0.0
	var reach: = 0.0
	for i in 60:
		await _step(g, m, Vector2.ZERO)
		var hand: = _bone(g, "RightHand")
		if hand.z > reach:
			reach = hand.z
			at = i / 60.0
	_report("swing " + weapon, who, absf(at - hit) < 0.08 and reach > 0.45, "hand furthest forward at %.2f s, hit counted at %.2f s, reach %.2f m" % [at, hit, reach])
	g.free()


func _pose_of(g: GameCharacter) -> Array:
	return JOINTS.map(func(b): return _bone(g, b))


func _gap(a: Array, b: Array) -> float:
	var most: = 0.0
	for i in a.size():
		most = maxf(most, (a[i] as Vector3).distance_to(b[i]))
	return most


func _lowest(pose: Array) -> float:
	return pose.map(func(p): return p.y).min()


# The body has to visibly move, stay out of the floor and settle back.
func _action(who: String, move: String, gun: String, longest: float) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	if gun != "":
		g.hold("gun", gun, false)
	for i in 60:
		await _step(g, m, Vector2.ZERO)
	var before: = _pose_of(g)
	match move:
		"hit": g.hurt()
		"reload pistol", "reload revolver": g.reload(1.5)
		"reload rifle", "reload shotgun": g.reload(2.0)
		"fire pistol", "fire revolver", "fire rifle", "fire smg", "fire shotgun": g.fire()
		"out of breath": g.act("gasp")
		"throw": g.throw_item()
		"pick up": g.pickup_anim()
		"use panel": g.act("panel")
		"refuel": g.act("refuel")
		"knocked down, up":
			g.anim_ctl.full("downed_fall")
			m.downed = true
	var moved: = 0.0
	var low: = 9.0
	var settled: = 0.0
	for i in int((longest + 1.0) * 60.0):
		if move == "knocked down, up" and i == 90:
			m.downed = false
			g.anim_ctl.set_state("stand")
			g.anim_ctl.full("revive_getup")
		await _step(g, m, Vector2.ZERO)
		var now: = _pose_of(g)
		moved = maxf(moved, _gap(now, before))
		low = minf(low, _lowest(now))
		if _gap(now, before) > 0.12:
			settled = i / 60.0
	_report(move, who, moved > 0.04 and low > -0.04 and settled < longest, "moves %.2f m, lowest %.3f, settled after %.2f s" % [moved, low, settled])
	g.free()


func _hold(who: String, state: String, role: String) -> void :
	var g: = _make(who)
	for i in 30:
		await process_frame
	var before: = _pose_of(g)
	g.pose.enabled_w = 0.0
	g.anim_ctl.set_state(state)
	var low: = 9.0
	for i in 90:
		await process_frame
		if i > 20:
			low = minf(low, _lowest(_pose_of(g)))
	var ok: = g.anim_ctl.is_real(role) and _gap(_pose_of(g), before) > 0.15 and low > -0.09
	_report(state, who, ok, "lowest %.3f" % low)
	g.free()


func _death(who: String) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	for i in 30:
		await _step(g, m, Vector2.ZERO)
	m.dead = true
	g.die(0)
	for i in 180:
		await _step(g, m, Vector2.ZERO)
	var a: = _bone(g, "Head")
	for i in 60:
		await _step(g, m, Vector2.ZERO)
	var head: = _bone(g, "Head")
	_report("death", who, head.y < 0.35 and _bone(g, "Hips").y < 0.35 and a.distance_to(head) < 0.01 and head.y > -0.05, "head rests at %.2f m" % head.y)
	g.free()
