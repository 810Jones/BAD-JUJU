class_name WardrobeItems
extends RefCounted

# The clothes, hair and accessories the man and woman can wear. Each item is a CC0 mesh already fitted to
# both survivors (assets/chars/wardrobe/m and f) and skinned to the skeleton they ship with, so any
# animation that moves the survivor moves the item too. wardrobe.json holds, per item, which points of the
# body it covers; triangles between them are left out while it is worn so skin never shows through cloth.

const DIR := "res://assets/chars/wardrobe/"
const DATA: JSON = preload("res://assets/chars/wardrobe/wardrobe.json")
const CLOTH := preload("res://assets/chars/wardrobe/garment.gdshader")
const CUTOUT := preload("res://assets/chars/wardrobe/garment_cutout.gdshader")
const BONES := preload("res://scripts/bones.gd")

const SLOTS := ["top", "bottom", "shoes", "hair", "beard", "hat", "glasses", "gloves", "mask"]
const CLOTHING := ["top", "bottom", "shoes", "hat", "glasses", "gloves", "mask"]
const DYES := [Color("e8e4da"), Color("2a2a2c"), Color("7d8083"), Color("9c2f2a"), Color("c8772e"), Color("c9a227"),
	Color("6c8c52"), Color("4179b5"), Color("77539c"), Color("88623f")]
const DYE_NAMES := ["Bone", "Black", "Grey", "Red", "Rust", "Gold", "Moss", "Blue", "Violet", "Brown"]
# "" is what the survivor model comes with. Only slots that are optional or replaceable by nothing list "none".
const ORIGINAL_NAMES := {
	"top": ["Polo shirt", "Cat sweater"], "bottom": ["Denim jeans", "Denim cut-offs"], "shoes": ["White sneakers", "Yellow sneakers"],
	"hair": ["Shaved", "Cropped curls"], "beard": ["None", "None"], "hat": ["None", "None"], "glasses": ["None", "None"],
	"gloves": ["None", "None"], "mask": ["None", "None"]}
const ORIGINAL_PARTS := {
	"top": ["Ch01_Shirt"], "bottom": ["Ch01_Pants"], "shoes": ["Ch01_Sneakers", "Ch02_Sneakers", "Ch02_Socks"], "hair": ["Ch02_Hair"]}
const EDGE := 0.02
const META := "wardrobe_item"

static var _skins := {}
static var _bits := {}
static var _meshes := {}


static func slot_of(id: String) -> String:
	var slot: String = DATA.data.items[id].slot
	return "top" if slot == "full" else slot


static func is_full(id: String) -> bool:
	return id != "" and id != "none" and DATA.data.items[id].slot == "full"


static func options(slot: String, body: int) -> Array:
	var out := [""]
	if slot == "hair" and body == 1:
		out.append("none")
	var sex: String = ["m", "f"][body]
	for id in DATA.data.items:
		if slot_of(id) == slot and DATA.data.items[id].sex in ["", sex]:
			out.append(id)
	return out


static func title(slot: String, id: String, body: int) -> String:
	if id == "none":
		return "Shaved"
	return ORIGINAL_NAMES[slot][body] if id == "" else str(DATA.data.items[id].name)


static func can_dye(id: String) -> bool:
	return id != "" and id != "none" and DATA.data.items[id].tint and not DATA.data.items[id].slot in ["hair", "beard"]


static func normalize_wear(look: Dictionary, body: int) -> Dictionary:
	var out := {}
	var from: Dictionary = look.wear if look.get("wear") is Dictionary else {}
	for slot in SLOTS:
		var id := str(from.get(slot, ""))
		out[slot] = id if id in options(slot, body) else ""
	return out


static func normalize_dye(look: Dictionary) -> Dictionary:
	var out := {}
	var from: Dictionary = look.dye if look.get("dye") is Dictionary else {}
	for slot in SLOTS:
		var v: Variant = from.get(slot, 0)
		out[slot] = posmod(int(v), DYES.size() + 1) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0
	return out


## Dresses a survivor. look must already be normalized by Wardrobe.
static func dress(character: MixamoCharacter, look: Dictionary) -> void:
	var sk := character.skeleton
	var sex: String = ["m", "f"][look.body]
	var fit: Dictionary = DATA.data.fit[sex]
	var own: Dictionary = fit.original
	var wear: Dictionary = look.wear.duplicate()
	var full := is_full(wear.top)
	if full:
		wear.bottom = ""
	for slot in SLOTS:
		if wear[slot] != "" and wear[slot] != "none":
			for covered in DATA.data.items[wear[slot]].hides:
				wear[covered] = ""
	for old in sk.get_children():
		if old.has_meta(META):
			sk.remove_child(old)
			old.queue_free()

	var hem: float = own.hem if wear.top == "" else (INF if full else float(fit[wear.top].hem))
	var sleeve: float = own.sleeve if wear.top == "" else float(fit[wear.top].sleeve)
	var cuff: float = fit[wear.top].cuff if full else (own.cuff if wear.bottom == "" else float(fit[wear.bottom].cuff))
	var hat: Array = fit[wear.hat].plane if wear.hat != "" else []
	var body_masks: Array[PackedByteArray] = []
	var skin_masks: Array[PackedByteArray] = []
	for slot in ["top", "bottom", "shoes", "gloves", "hat"]:
		var id: String = wear[slot]
		if id != "":
			body_masks.append(_mask(sex, id, "body"))
			skin_masks.append(_mask(sex, id, "skin"))
		elif own.has("skin_" + slot) and not (full and slot == "bottom"):
			skin_masks.append(_mask(sex, "original", "skin_" + slot))

	var patched: bool = wear.top != "" or wear.bottom != "" or wear.shoes != ""
	if patched:
		# The survivor's skin is painted dark where it ran under the old sleeves and hems.
		body_masks.append(_mask(sex, "original", "trim"))

	for node in sk.get_children():
		if not node is MeshInstance3D or node.has_meta(META):
			continue
		var mi: MeshInstance3D = node
		var part := String(mi.name).trim_suffix("Far")
		if not mi.has_meta("whole_mesh"):
			mi.set_meta("whole_mesh", mi.mesh)
		var whole: Mesh = mi.get_meta("whole_mesh")
		if part.ends_with("_Body"):
			_swap(mi, whole if body_masks.is_empty() else _without(whole, body_masks, "%s|body|%s" % [sex, wear]))
		elif part == "Ch02_Cloth":
			# The woman's sweater and shorts are one mesh.
			mi.visible = wear.top == "" or (wear.bottom == "" and not full)
			var shorts := _mask("f", "original", "shorts")
			if wear.top == "" and wear.bottom == "":
				_swap(mi, whole)
			elif wear.top == "":
				_swap(mi, _without(whole, [shorts], "f|sweater"))
			else:
				_swap(mi, _without(whole, [_inverted(shorts)], "f|cloth_shorts|%.3f" % hem, func(p: Vector3) -> bool: return p.y > hem + EDGE))
		else:
			for slot in ORIGINAL_PARTS:
				if part in ORIGINAL_PARTS[slot]:
					mi.visible = wear[slot] == "" and not (full and slot == "bottom")
					if not mi.visible:
						continue
					if slot == "bottom" and wear.top != "":
						_swap(mi, _without(whole, [], "%s|%s|%.3f" % [sex, part, hem], func(p: Vector3) -> bool: return p.y > hem + EDGE))
					elif slot == "hair" and not hat.is_empty():
						_swap(mi, _without(whole, [], "%s|%s|%s" % [sex, part, wear.hat], _under_hat.bind(hat)))
					else:
						_swap(mi, whole)

	for slot in SLOTS:
		var id: String = wear[slot]
		if id == "" or id == "none":
			continue
		var cut := Callable()
		var key := ""
		match slot:
			"bottom":
				cut = func(p: Vector3) -> bool: return p.y > hem + EDGE
				key = "%.3f" % hem
			"shoes":
				if cuff < 0.4:
					cut = func(p: Vector3) -> bool: return p.y > cuff + EDGE
					key = "%.3f" % cuff
			"gloves":
				cut = func(p: Vector3) -> bool: return absf(p.x) < sleeve - EDGE
				key = "%.3f" % sleeve
			"hair":
				if not hat.is_empty():
					cut = _under_hat.bind(hat)
					key = wear.hat
		_add(sk, sex, id, slot, cut, key, _material(id, look))
	if patched:
		var skin := _add(sk, sex, "skin", "skin", Callable(), "", _skin_material(sk, sex))
		skin.mesh = _without(skin.mesh, skin_masks, "%s|skin|%s" % [sex, wear])


static func _under_hat(p: Vector3, plane: Array) -> bool:
	return p.y > plane[0] * p.x + plane[1] * p.z + plane[2] + 0.004


static func _swap(mi: MeshInstance3D, mesh: Mesh) -> void:
	if mi.mesh == mesh:
		return
	var kept: Array[Material] = []
	for i in mi.get_surface_override_material_count():
		kept.append(mi.get_surface_override_material(i))
	mi.mesh = mesh
	for i in mini(kept.size(), mi.get_surface_override_material_count()):
		mi.set_surface_override_material(i, kept[i])


static func _add(sk: Skeleton3D, sex: String, id: String, slot: String, cut: Callable, key: String, mat: Material) -> MeshInstance3D:
	var path := "%s%s/%s.glb" % [DIR, sex, id]
	if not _skins.has(path):
		var scene: Node = load(path).instantiate()
		var found: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		_skins[path] = {"mesh": found.mesh, "skin": _live_skin(found.skin, sk)}
		scene.free()
	var mi := MeshInstance3D.new()
	mi.name = "Wear_" + slot
	mi.set_meta(META, id)
	mi.mesh = _skins[path].mesh
	mi.skin = _skins[path].skin
	if cut.is_valid():
		mi.mesh = _without(mi.mesh, [], "%s|%s|%s" % [sex, id, key], cut)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	for i in mi.mesh.get_surface_count():
		var m := mat
		if i > 0 and mat is ShaderMaterial:
			# The second surface is the shirt under a jacket, or socks: never dyed.
			m = mat.duplicate()
			m.set_shader_parameter("dye_amount", 0.0)
		mi.set_surface_override_material(i, m)
	return mi


static func _live_skin(source: Skin, sk: Skeleton3D) -> Skin:
	# The game renames the main joints when it loads a survivor; the item has to follow the same names.
	var skin: Skin = source.duplicate(true)
	for i in skin.get_bind_count():
		var bone := str(skin.get_bind_name(i))
		if sk.find_bone(bone) < 0:
			var role := bone.substr(bone.find("_") + 1)
			if BONES.MAP.has(role):
				bone = BONES.MAP[role]
		if sk.find_bone(bone) < 0:
			push_error("Wardrobe: the survivor has no bone " + bone)
		skin.set_bind_name(i, bone)
	return skin


static func _material(id: String, look: Dictionary) -> ShaderMaterial:
	var item: Dictionary = DATA.data.items[id]
	var m := ShaderMaterial.new()
	m.shader = CUTOUT if item.alpha else CLOTH
	m.set_shader_parameter("albedo_tex", load("%stex/%s_color.webp" % [DIR, id]))
	if item.normal:
		m.set_shader_parameter("normal_tex", load("%stex/%s_normal.webp" % [DIR, id]))
		m.set_shader_parameter("use_normal", true)
	m.set_shader_parameter("ref", Vector3(item.ref[0], item.ref[1], item.ref[2]))
	if item.slot in ["hair", "beard"]:
		m.set_shader_parameter("dye", Wardrobe._v(Wardrobe.HAIR_COLORS[look.hair_color]))
		m.set_shader_parameter("dye_amount", 1.0)
		m.set_shader_parameter("roughness", 0.6)
		m.set_shader_parameter("gain", 1.15)
	elif item.tint and look.dye[slot_of(id)] > 0:
		m.set_shader_parameter("dye", Wardrobe._v(DYES[look.dye[slot_of(id)] - 1]))
		m.set_shader_parameter("dye_amount", 1.0)
	return m


static func _skin_material(sk: Skeleton3D, sex: String) -> StandardMaterial3D:
	# Same surface settings and tone as the survivor's own skin, which has already been tinted.
	var body: MeshInstance3D = sk.get_node("Ch01_Body" if sex == "m" else "Ch02_Body")
	var m: StandardMaterial3D = (body.get_active_material(0) as StandardMaterial3D).duplicate()
	m.albedo_texture = load("%stex/skin_%s_color.webp" % [DIR, sex])
	m.normal_enabled = false
	return m


static func _mask(sex: String, id: String, which: String) -> PackedByteArray:
	var key := sex + id + which
	if not _bits.has(key):
		_bits[key] = Marshalls.base64_to_raw(DATA.data.fit[sex][id][which])
	return _bits[key]


static func _inverted(bits: PackedByteArray) -> PackedByteArray:
	var out := bits.duplicate()
	for i in out.size():
		out[i] = ~out[i] & 255
	return out


## For each vertex, its place among the mesh's distinct positions sorted by x, y, z. The masks are stored in
## that order because the engine reshuffles triangles and vertices when it imports a model.
static func _places(points: PackedVector3Array) -> PackedInt32Array:
	var sorted := points.duplicate()
	sorted.sort()
	var distinct := PackedVector3Array()
	for p in sorted:
		if distinct.is_empty() or p != distinct[-1]:
			distinct.append(p)
	var out := PackedInt32Array()
	out.resize(points.size())
	for i in points.size():
		out[i] = distinct.bsearch(points[i])
	return out


## A copy of mesh without the triangles whose three corners are all set in one mask, or all satisfy cut.
static func _without(mesh: Mesh, masks: Array, key: String, cut := Callable()) -> Mesh:
	if _meshes.has(key):
		return _meshes[key]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		# One bit per reason to hide a vertex; a triangle goes when its corners share one.
		var why := PackedInt32Array()
		why.resize(points.size())
		if cut.is_valid():
			for i in points.size():
				if cut.call(points[i]):
					why[i] = 1
		if not masks.is_empty():
			var places := _places(points)
			for m in masks.size():
				var bits: PackedByteArray = masks[m]
				for i in points.size():
					var n := places[i]
					if bits[n >> 3] >> (n & 7) & 1:
						why[i] |= 2 << m
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if why[index[i]] & why[index[i + 1]] & why[index[i + 2]] == 0:
				kept.append(index[i])
				kept.append(index[i + 1])
				kept.append(index[i + 2])
		if kept.is_empty():
			# Keep the surface so material slots still line up.
			kept = PackedInt32Array([0, 0, 0])
		a[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, mesh.surface_get_material(s))
	if _meshes.size() > 60:
		_meshes.clear()
	_meshes[key] = out
	return out
