class_name AnimLibrary
extends RefCounted






static var _real: = {}
static var _adapted: = {}


static func real_library(kind: String) -> AnimationLibrary:
	if not _real.has(kind):
		var path: String = AnimRoles.LIBS.get(kind, "")
		var lib: AnimationLibrary = null
		if path != "" and ResourceLoader.exists(path):
			lib = load(path) as AnimationLibrary
		if kind == "player" and lib != null:
			for extra_path in AnimRoles.EXTRA_PLAYER_LIBS:
				var extra: AnimationLibrary = load(extra_path)
				for clip in extra.get_animation_list():
					if not lib.has_animation(clip):
						lib.add_animation(clip, extra.get_animation(clip))
		_real[kind] = lib
	return _real[kind]



static func set_real_library(kind: String, lib: AnimationLibrary) -> void :
	_real[kind] = lib
	_adapted.clear()


static func clear_cache() -> void :
	_real.clear()
	_adapted.clear()



static func build(model_key: String, sk: Skeleton3D) -> Dictionary:
	var kind: = AnimRoles.kind_for(model_key)
	var lib: = AnimationLibrary.new()
	var sources: = {}
	for clip in ProceduralClips.clip_names(model_key):
		lib.add_animation(clip, ProceduralClips.get_clip(model_key, clip, sk))
	var real: = real_library(kind)
	var roles: = AnimRoles.roles(kind)
	for role in roles:
		var spec: Dictionary = roles[role]
		var a: Animation = null
		var clip_name: String = role
		if kind == "player":
			clip_name = AnimRoles.player_clip(model_key, role)
		if real and real.has_animation(clip_name):
			a = _adapt(kind, clip_name, real.get_animation(clip_name), sk)


			if bool(spec.get("loop", false)):
				a = _in_place(a, role)
			if kind == "player":
				if AnimRoles.CLIP_TRIMS.has(role):
					a = _trim(a, AnimRoles.CLIP_TRIMS[role].x, AnimRoles.CLIP_TRIMS[role].y)
				if (a.loop_mode != Animation.LOOP_NONE) != bool(spec.get("loop", false)):
					a = a.duplicate()
					a.loop_mode = Animation.LOOP_LINEAR if bool(spec.get("loop", false)) else Animation.LOOP_NONE
				if AnimRoles.CLIP_RATES.has(role):
					a = _rated(a, AnimRoles.CLIP_RATES[role])
				if AnimRoles.JUMP_WINDOWS.has(clip_name):
					a = _fit_jump(_in_place(a, role), AnimRoles.JUMP_WINDOWS[clip_name], Locomotion.AIR_TIME)
			sources[role] = "mixamo"
		elif real and spec.has("alias") and real.has_animation(str(spec.alias.role)):

			a = _alias(kind, role, spec, real, sk)
			sources[role] = "mixamo"
		else:
			a = _placeholder(model_key, spec, sk)
			sources[role] = "placeholder:" + str(spec.ph)
		if lib.has_animation(role):
			lib.remove_animation(role)
		lib.add_animation(role, a)
	return {"lib": lib, "sources": sources}


static func _placeholder(model_key: String, spec: Dictionary, sk: Skeleton3D) -> Animation:
	var src: = ProceduralClips.get_clip(model_key, str(spec.ph), sk)
	var rate: = float(spec.get("ph_speed", 1.0))
	var want_loop: = bool(spec.get("loop", false))
	var is_loop: = src.loop_mode != Animation.LOOP_NONE
	if rate == 1.0 and want_loop == is_loop:
		return src
	var key: = "ph/%s/%s/%.2f/%s@%d" % [model_key, spec.ph, rate, want_loop, sk.get_instance_id()]
	if _adapted.has(key):
		return _adapted[key]
	var a: = _retime(src, rate)
	a.loop_mode = Animation.LOOP_LINEAR if want_loop else Animation.LOOP_NONE
	a.set_meta("placeholder", true)
	_adapted[key] = a
	return a



static func _retime(src: Animation, rate: float) -> Animation:
	var a: = Animation.new()
	var r: = absf(rate) if absf(rate) > 0.01 else 1.0
	a.length = src.length / r
	for ti in src.get_track_count():
		var nt: = a.add_track(src.track_get_type(ti))
		a.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			var t: = (src.length - kt if rate < 0.0 else kt) / r
			a.track_insert_key(nt, t, src.track_get_key_value(ti, k))
	return a



static func _adapt(kind: String, role: String, src: Animation, sk: Skeleton3D) -> Animation:
	if kind=="player" and sk.find_bone("Hips")>=0: return _player_clip(src,sk)
	var hip: = sk.get_bone_rest(maxi(sk.find_bone("Hips"), 0)).origin.length()
	var ref: = float(src.get_meta("hip_height", 0.0))
	if ref <= 0.0 or absf(hip / ref - 1.0) < 0.01:
		return src
	var key: = "%s/%s@%.4f" % [kind, role, hip]
	if _adapted.has(key):
		return _adapted[key]
	var a: Animation = src.duplicate(true)
	var s: = hip / ref
	var rest0: = sk.get_bone_rest(maxi(sk.find_bone("Hips"), 0)).origin
	for ti in a.get_track_count():
		if a.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		for k in a.track_get_key_count(ti):
			var v: Vector3 = a.track_get_key_value(ti, k)

			a.track_set_key_value(ti, k, rest0 + (v - (src.get_meta("hip_rest", Vector3.ZERO) as Vector3)) * s)
	_adapted[key] = a
	return a




static func _is_hips_track(anim: Animation, ti: int) -> bool:
	if anim.track_get_type(ti) != Animation.TYPE_POSITION_3D:
		return false
	var path: = String(anim.track_get_path(ti))
	var colon: = path.rfind(":")
	var bone: = path.substr(colon + 1).to_lower() if colon >= 0 else path.to_lower()
	return bone == "hips" or bone.ends_with("_hips")


static func _in_place(src: Animation, _role: String) -> Animation:
	if src == null or src.has_meta("in_place"):
		return src
	var hip: = -1
	for ti in src.get_track_count():
		if src.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		if _is_hips_track(src, ti):
			hip = ti
			break
	if hip < 0 or src.track_get_key_count(hip) < 2:
		return src
	var v0: Variant = src.track_get_key_value(hip, 0)
	var v1: Variant = src.track_get_key_value(hip, src.track_get_key_count(hip) - 1)
	if typeof(v0) != TYPE_VECTOR3 or typeof(v1) != TYPE_VECTOR3:
		return src
	var start: Vector3 = v0
	var endp: Vector3 = v1
	var travel: = Vector2(endp.x - start.x, endp.z - start.z).length()
	if travel < 0.15:
		return src
	var a: = _copy_anim(src)
	var dt: = maxf(a.length, 0.001)
	for ti in a.get_track_count():
		if a.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		if not _is_hips_track(a, ti):
			continue
		var c: = a.track_get_key_count(ti)
		var a0: Vector3 = a.track_get_key_value(ti, 0)
		var a1: Vector3 = a.track_get_key_value(ti, c - 1)
		for k in c:
			var t: = a.track_get_key_time(ti, k)
			var v: Vector3 = a.track_get_key_value(ti, k)
			var f: = clampf(t / dt, 0.0, 1.0)
			v.x -= (a1.x - a0.x) * f
			v.z -= (a1.z - a0.z) * f
			a.track_set_key_value(ti, k, v)
	a.set_meta("authored_speed", snappedf(travel / dt, 0.01))
	a.set_meta("speed_source", "root")
	a.set_meta("in_place", true)
	return a


static func _rated(src: Animation, rate: float) -> Animation:
	var a: = _retime(src, rate)
	a.loop_mode = src.loop_mode
	for m in src.get_meta_list():
		a.set_meta(m, src.get_meta(m))
	if src.has_meta("authored_speed"):
		a.set_meta("authored_speed", float(src.get_meta("authored_speed")) * absf(rate))
	return a


# Locomotion lifts the whole body the moment jump is pressed, so the clip has to
# start at takeoff and touch down when the body does. Its own rise is removed,
# otherwise the two heights add up.
static func _fit_jump(src: Animation, window: Vector2, air_time: float) -> Animation:
	var a: = Animation.new()
	var recover: = src.length - window.y
	a.length = air_time + recover
	var frames: = int(ceil(a.length * 30.0))
	for ti in src.get_track_count():
		var kind: = src.track_get_type(ti)
		if not kind in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]:
			continue
		var nt: = a.add_track(kind)
		a.track_set_path(nt, src.track_get_path(ti))
		var is_hips: = _is_hips_track(src, ti)
		var stand_y: = src.position_track_interpolate(ti, src.length).y if is_hips else 0.0
		for f in frames + 1:
			var t: = minf(f / 30.0, a.length)
			var from: = lerpf(window.x, window.y, t / air_time) if t < air_time else window.y + t - air_time
			if kind == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(nt, t, src.rotation_track_interpolate(ti, from))
			else:
				var p: = src.position_track_interpolate(ti, from)
				if is_hips and t < air_time:
					p.y = minf(p.y, stand_y)
				a.position_track_insert_key(nt, t, p)
	return a


static func _copy_anim(src: Animation) -> Animation:
	var a: = Animation.new()
	a.length = src.length
	a.loop_mode = src.loop_mode
	a.step = src.step
	for m in src.get_meta_list():
		a.set_meta(m, src.get_meta(m))
	for ti in src.get_track_count():
		var nt: = a.add_track(src.track_get_type(ti))
		a.track_set_path(nt, src.track_get_path(ti))
		a.track_set_interpolation_type(nt, src.track_get_interpolation_type(ti))
		a.track_set_enabled(nt, src.track_is_enabled(ti))
		for k in src.track_get_key_count(ti):
			a.track_insert_key(nt, src.track_get_key_time(ti, k), src.track_get_key_value(ti, k), src.track_get_key_transition(ti, k))
	return a


static func has_real(kind: String, role: String) -> bool:
	var real: = real_library(kind)
	if real == null:
		return false
	if real.has_animation(AnimRoles.player_clip("", role) if kind == "player" else role):
		return true
	var spec: Dictionary = AnimRoles.roles(kind).get(role, {})
	return spec.has("alias") and real.has_animation(str(spec.alias.role))



static func _alias(kind: String, role: String, spec: Dictionary, real: AnimationLibrary, sk: Skeleton3D) -> Animation:
	var al: Dictionary = spec.alias
	var src_role: = str(al.role)
	var base: = _adapt(kind, src_role, real.get_animation(src_role), sk)
	if bool(spec.get("loop", false)):
		base = _in_place(base, src_role)
	var rate: = float(al.get("rate", 1.0))
	var trim: Array = al.get("trim", [])
	var want_loop: = bool(spec.get("loop", false))
	if rate == 1.0 and trim.is_empty() and (base.loop_mode != Animation.LOOP_NONE) == want_loop:
		return base
	var key: = "alias/%s/%s@%d" % [kind, role, sk.get_instance_id()]
	if _adapted.has(key):
		return _adapted[key]
	var cut: = base
	if trim.size() == 2:
		cut = _trim(base, float(trim[0]), float(trim[1]))
	var a: = _retime(cut, rate)
	a.loop_mode = Animation.LOOP_LINEAR if want_loop else Animation.LOOP_NONE
	for m in base.get_meta_list():
		a.set_meta(m, base.get_meta(m))
	if base.has_meta("authored_speed"):
		a.set_meta("authored_speed", float(base.get_meta("authored_speed")) * absf(rate))
	a.set_meta("alias_of", src_role)
	_adapted[key] = a
	return a



static func _trim(src: Animation, t0: float, t1: float) -> Animation:
	var a: = Animation.new()
	var e: = clampf(t1, t0 + 0.05, src.length)
	a.length = e - t0
	for ti in src.get_track_count():
		var nt: = a.add_track(src.track_get_type(ti))
		a.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			if kt >= t0 - 0.0001 and kt <= e + 0.0001:
				a.track_insert_key(nt, kt - t0, src.track_get_key_value(ti, k))
	return a

# The imported library still addresses the original Mixamo names. Models
# normalize major joints and leave the remaining finger names prefixed.
static func _player_clip(src:Animation,sk:Skeleton3D)->Animation:
	var hips:=sk.get_bone_rest(sk.find_bone("Hips")).origin
	var key:="bindings/%d/%s"%[src.get_instance_id(),str(hips)]
	if _adapted.has(key): return _adapted[key]
	var names:Dictionary={}
	for i in sk.get_bone_count():
		var actual:=String(sk.get_bone_name(i))
		names[actual.get_slice("_",1) if actual.begins_with("mixamorig") else actual]=actual
	var mapped:Animation=src.duplicate(true)
	var roles:Dictionary=preload("res://scripts/bones.gd").MAP
	for i in range(mapped.get_track_count()-1,-1,-1):
		var path:=mapped.track_get_path(i)
		if path.get_subname_count()!=1: continue
		var name:=String(path.get_subname(0))
		if not name.begins_with("mixamorig"): continue
		var short_name:=name.get_slice("_",1)
		var target:=str(roles.get(short_name,names.get(short_name,short_name)))
		if sk.find_bone(target)<0:
			mapped.remove_track(i)
			continue
		mapped.track_set_path(i,NodePath("Skeleton3D:"+target))
		if target=="Hips" and mapped.track_get_type(i)==Animation.TYPE_POSITION_3D and hips.y<0.96:
			for k in mapped.track_get_key_count(i):
				var p:Vector3=mapped.track_get_key_value(i,k)
				mapped.track_set_key_value(i,k,p*(hips.y/0.991631))
	_adapted[key]=mapped
	return mapped
