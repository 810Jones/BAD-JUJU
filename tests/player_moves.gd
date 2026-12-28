extends SceneTree
# Checks each move on its own, for the man, the woman and Agent Jones.
# godot --headless --fixed-fps 60 --path . --script res://tests/player_moves.gd
const WHO: = ["survivor_m", "survivor_f", "agent_jones"]
# move: local velocity in m/s, sideways then forward. Positive x is the right.
const GAITS: = {
	"walk": Vector2(0, 1.6), "walk back": Vector2(0, -1.6), "walk left": Vector2(-1.6, 0), "walk right": Vector2(1.6, 0),
	"run": Vector2(0, 4.0), "run back": Vector2(0, -4.0), "run left": Vector2(-4.0, 0), "run right": Vector2(4.0, 0),
	"sprint": Vector2(0, 6.2),
}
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
	for who in WHO:
		await _jump(who, 0.0)
	for who in WHO:
		await _jump(who, 4.0)
	for who in WHO:
		await _slash(who)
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
	_report(move, who, absf(low - floors[who]) < 0.05 and drift < 0.25 and skate < 0.25, "toe height %.3f, drift %.2f m, foot slide %d%%" % [low, drift, roundi(skate * 100.0)])
	g.free()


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


func _slash(who: String) -> void :
	var g: = _make(who)
	var m: = Locomotion.new()
	g.hold("melee", "machete", false)
	for i in 60:
		await _step(g, m, Vector2.ZERO)
	var hit: = g.swing(false)
	var fastest: = 0.0
	var at: = 0.0
	var reach: = 0.0
	var last: = _bone(g, "RightHand")
	for i in 60:
		await _step(g, m, Vector2.ZERO)
		var hand: = _bone(g, "RightHand")
		# Lifting the blade off the hip also moves forward, so time the strike
		# only once the hand is above the neck.
		if hand.y > _bone(g, "Neck").y and hand.z - last.z > fastest:
			fastest = hand.z - last.z
			at = i / 60.0
		reach = maxf(reach, hand.z)
		last = hand
	_report("blade slash", who, absf(at - hit) < 0.08 and reach > 0.45, "hand swings forward fastest at %.2f s, hit counted at %.2f s, reach %.2f m" % [at, hit, reach])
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
