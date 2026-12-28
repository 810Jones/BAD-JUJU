class_name EnvPolyhaven
extends RefCounted






const DIR: = "res://assets/env/polyhaven/"
const TEX: = DIR + "textures/"
const SKY: = DIR + "sky/sky_1024x512.exr"


const TREES: = [["pine_a", 10.0], ["pine_b", 11.5], ["fir_a", 12.0]]

const TREE_CELL: = 12.0
const LOD0_END: = 26.0
const LOD1_END: = 46.0
const LOD2_END: = 125.0
const PROP_CELL: = 16.0
const RING_IN: = 1.5
const RING_OUT: = 28.0
const RING_STEP: = 4.2
const CARD_SCISSOR: = 0.4
const SEED: = 9127

static var _meshes: = {}
static var _mats: = {}


static func available() -> bool:
	return ResourceLoader.exists(DIR + "glb/pine_a_lod0.glb")



static func mesh(asset: String, lod: int) -> Mesh:
	var key: = "%s_lod%d" % [asset, lod]
	if _meshes.has(key):
		return _meshes[key]
	var out: Mesh = null
	var path: = DIR + "glb/" + key + ".glb"
	if lod == 0 and asset == "pine_a": path = "res://way/pine.glb"
	if lod == 0 and asset == "fir_a": path = DIR + "glb/fir_a_lod1.glb"
	if ResourceLoader.exists(path):
		var scene: Node = (load(path) as PackedScene).instantiate()
		var mi: = _first_mesh(scene)
		if mi and mi.mesh:
			out = mi.mesh.duplicate()
			for i in out.get_surface_count():
				var src: = out.surface_get_material(i)
				var mat:=material(String(src.resource_name) if src else asset)
				if lod==0 and mat.albedo_texture and asset in ["fern","grass","pine_a","pine_b","fir_a","dead_tree"]:
					out.surface_set_material(i,wind_material(mat,asset in ["fern","grass"]))
				else:
					out.surface_set_material(i,mat)
		scene.free()
	_meshes[key] = out
	return out


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m: = _first_mesh(c)
		if m:
			return m
	return null


static func _tex(file: String) -> Texture2D:
	var p: = TEX + file
	return load(p) as Texture2D if ResourceLoader.exists(p) else null



static func material(mat_name: String) -> StandardMaterial3D:
	var name_: = mat_name.get_slice(".", 0)
	if _mats.has(name_):
		return _mats[name_]
	var m: = StandardMaterial3D.new()
	m.resource_name = name_
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var cards: = name_.ends_with("_foliage_cards")
	if cards:
		m.albedo_texture = _tex(name_.get_slice("_", 0) + "_twig_atlas.png")
	elif ResourceLoader.exists(TEX + name_ + "_diff_alpha.png"):
		m.albedo_texture = _tex(name_ + "_diff_alpha.png")
		cards = true
	else:
		m.albedo_texture = _tex(name_ + "_diff.jpg")
	if cards:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = CARD_SCISSOR
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.82, 0.88, 0.8)
	var nor: = _tex(name_ + "_nor_gl.jpg")
	if nor:
		m.normal_enabled = true
		m.normal_texture = nor
	var rough: = _tex(name_ + "_rough.jpg")
	if rough:
		m.roughness_texture = rough
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = 1.0
	else:
		m.roughness = 0.92
	m.metallic_specular = 0.3
	_mats[name_] = m
	return m



static func cells(root: Node3D, m: Mesh, xforms: Array, node_name: String, begin: float, end: float, cell: float, shadows: = false) -> int:
	if m == null or xforms.is_empty():
		return 0
	var by: = {}
	for x: Transform3D in xforms:
		var k: = Vector2i(floori(x.origin.x / cell), floori(x.origin.z / cell))
		if not by.has(k):
			by[k] = []
		by[k].append(x)
	var n: = 0
	var pad: = cell * 0.71
	for k in by:
		var list: Array = by[k]
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for j in list.size():
			mm.set_instance_transform(j, list[j])
		var mmi: = MultiMeshInstance3D.new()
		mmi.name = "%s_%d" % [node_name, n]
		mmi.multimesh = mm
		if node_name.begins_with("PH_fern") or node_name.begins_with("PH_grass"): mmi.add_to_group("soft_cover")
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_begin = begin + pad if begin > 0.0 else 0.0
		mmi.visibility_range_begin_margin = 3.0 if begin > 0.0 else 0.0
		mmi.visibility_range_end = end + pad
		mmi.visibility_range_end_margin = 3.0
		root.add_child(mmi)
		n += 1
	return n





const CAMP_XZ: = Vector2(-250, -70)
const CAMP_NEAR_M: = 22.0
const CAMP_FAR_M: = 110.0
const CAMP_NEAR_SCALE: = 0.92
const CAMP_FAR_SCALE: = 1.55


static func scale_from_camp(p: Vector3) -> float:
	var d: = Vector2(p.x, p.z).distance_to(CAMP_XZ)
	var t: = clampf((d - CAMP_NEAR_M) / (CAMP_FAR_M - CAMP_NEAR_M), 0.0, 1.0)
	return lerpf(CAMP_NEAR_SCALE, CAMP_FAR_SCALE, t)



static func plant_trees(root: Node3D, pts: Array[Vector3], ring: Array[Vector3]) -> int:
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED
	var inner: Array = [[], [], []]
	var outer: Array = [[], [], []]
	var snags:Array=[]
	for list_i in 2:
		var src: Array[Vector3] = pts if list_i == 0 else ring
		for p in src:
			var i: = rng.randi() % TREES.size()
			var q:=Vector2(p.x,p.z)
			if list_i == 1 and preload("res://scripts/map/zones_v1.gd").near_slot(p.x, p.z):
				continue
			var ash:=q.distance_to(Vector2(-314,-16))
			var seal:=q.distance_to(Vector2(-350,-26))
			if list_i==0 and (ash<12 or seal<10 or (seal<17 and sin(seal*3)>0.0)):
				var snag:=mesh("dead_tree",0)
				if snag:
					var h:=rng.randf_range(2.9,5.5) if ash<12 else rng.randf_range(6.5,10.5)
					var sc:=h/maxf(0.1,snag.get_aabb().size.y)
					snags.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*sc),Vector3(p.x,-0.04,p.z)))
					continue
			if sin(p.x*0.22)+cos(p.z*0.19)>0.65 and i==0: i=2
			var m0: = mesh(TREES[i][0], 0)
			if m0 == null:
				continue
			var s: float = float(TREES[i][1]) / maxf(m0.get_aabb().size.y, 0.01) * p.y * scale_from_camp(p)
			var lean: = Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03))
			var t: = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * lean * Basis().scaled(Vector3.ONE * s), Vector3(p.x, -0.05, p.z))
			(inner if list_i == 0 else outer)[i].append(t)
	cells(root,mesh("dead_tree",0),snags,"Blighted",0,32,TREE_CELL)
	cells(root,mesh("dead_tree",1),snags,"BlightedFar",32,100,TREE_CELL*2)
	var drawn:=snags.size()
	for i in TREES.size():
		var a: String = TREES[i][0]
		cells(root, mesh(a, 0), inner[i], "PH_%s_l0" % a, 0.0, LOD0_END, TREE_CELL)
		var both: Array = inner[i] + outer[i]
		cells(root, mesh(a, 1), inner[i], "PH_%s_l1" % a, LOD0_END, LOD1_END, TREE_CELL)

		cells(root, mesh(a, 1), outer[i], "PH_%s_ring_l1" % a, 0.0, LOD1_END, TREE_CELL)
		cells(root, mesh(a, 2), both, "PH_%s_l2" % a, LOD1_END, LOD2_END, TREE_CELL * 2.0)
		drawn += both.size()
	return drawn



static func ring_points(region: Rect2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + 1
	var outer: = region.grow(RING_OUT)
	var near: = region.grow(RING_IN)
	var swamp: Rect2 = Expansions.REGIONS["swamp"]
	var tower: = Vector2(-378, -24)
	var z: = outer.position.y
	while z < outer.end.y:
		var x: = outer.position.x
		while x < outer.end.x:
			var q: = Vector2(x + rng.randf_range(-1.6, 1.6), z + rng.randf_range(-1.6, 1.6))
			var s: = rng.randf_range(0.85, 1.35)
			x += RING_STEP
			if near.has_point(q) or not outer.has_point(q):
				continue
			if q.distance_to(tower) < 16.0 or swamp.grow(2.0).has_point(q):
				continue
			if q.y > region.end.y - 2.0 and absf(q.x + 322.0) < 14.0:
				continue
			out.append(Vector3(q.x, s, q.y))
		z += RING_STEP
	return out



static func plant_cover(root: Node3D, pts: Array[Vector3], ok: Callable) -> Dictionary:
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + 2
	var lists: = {"fern": [], "grass": [], "rock_a": [], "rock_b": [], "roots": [], "dead_tree": []}
	var rocks: Array = []
	for p in pts:
		var at: = Vector3(p.x, 0, p.z)
		if rng.randf() < 0.35:
			lists.roots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * p.y * 1.1), at))
		var q2:=Vector2(p.x,p.z)
		var lush:=q2.distance_to(Vector2(-332,-48))<18 or q2.distance_to(Vector2(-299,-104))<12 or q2.distance_to(Vector2(-316,-40))<13
		var bare:=q2.distance_to(Vector2(-314,-16))<14 or q2.distance_to(Vector2(-350,-26))<13
		var amount:=0 if bare else (9 if lush else (2 if sin(p.x*0.4+p.z*0.2)>0.3 else 4))
		for k in amount:
			var off: = Vector3(rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-3.0, 3.0))
			var kind: = "fern" if rng.randf() < 0.6 else "grass"
			var s: = rng.randf_range(2.2, 3.6) if kind == "fern" else rng.randf_range(1.8, 2.8)
			if lush: s*=1.24
			lists[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at + off))
		var r: = rng.randf()
		if r < 0.14:
			var off2: = Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(-3.5, 3.5))
			var q: = at + off2
			if ok.call(q.x, q.z):
				var kind2: = "rock_a" if rng.randf() < 0.5 else "rock_b"
				var s2: = rng.randf_range(0.7, 1.5)
				lists[kind2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s2), q - Vector3(0, 0.08 * s2, 0)))
				rocks.append([q, s2])
		elif r < 0.18:
			var off3: = Vector3(rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-3.0, 3.0))
			var q3: = at + off3
			if ok.call(q3.x, q3.z):
				lists.dead_tree.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.3)), q3))
	cells(root, mesh("fern", 0), lists.fern, "PH_fern_l0", 0.0, 14.0, PROP_CELL)
	cells(root, mesh("fern", 1), lists.fern, "PH_fern_l1", 14.0, 40.0, PROP_CELL)
	cells(root, mesh("grass", 0), lists.grass, "PH_grass_l0", 0.0, 12.0, PROP_CELL)
	cells(root, mesh("grass", 1), lists.grass, "PH_grass_l1", 12.0, 34.0, PROP_CELL)
	for a in ["rock_a", "rock_b", "roots", "dead_tree"]:
		cells(root, mesh(a, 0), lists[a], "PH_%s_l0" % a, 0.0, 26.0, PROP_CELL)
		cells(root, mesh(a, 1), lists[a], "PH_%s_l1" % a, 26.0, 90.0, PROP_CELL)

	var body: = StaticBody3D.new()
	body.name = "PH_Rocks"
	body.add_to_group("nav_source")
	body.collision_layer = 1
	body.collision_mask = 0
	for rk in rocks:
		var cs: = CollisionShape3D.new()
		var cyl: = CylinderShape3D.new()
		cyl.radius = 0.55 * float(rk[1])
		cyl.height = 1.2 * float(rk[1])
		cs.shape = cyl
		cs.position = (rk[0] as Vector3) + Vector3(0, cyl.height / 2, 0)
		body.add_child(cs)
	root.add_child(body)
	var counts: = {}
	for k in lists:
		counts[k] = lists[k].size()
	return counts



static func apply_ground(mat: ShaderMaterial) -> void :
	var pairs: = [["tex_forest", "terrain_forest_ground_04_diff.jpg"], ["tex_leaves", "terrain_forest_leaves_04_diff.jpg"], 
		["tex_trail", "terrain_rocky_trail_diff.jpg"], ["tex_moss", "terrain_mossy_rock_diff.jpg"], 
		["nor_forest", "terrain_forest_ground_04_nor_gl.jpg"], ["nor_trail", "terrain_rocky_trail_nor_gl.jpg"]]
	var all: = true
	for pr in pairs:
		var t: = _tex(pr[1])
		if t == null:
			all = false
			continue
		mat.set_shader_parameter(pr[0], t)
	mat.set_shader_parameter("ph_layers", 1.0 if all else 0.0)



static func trail_material() -> StandardMaterial3D:
	var d: = _tex("terrain_rocky_trail_diff.jpg")
	if d == null:
		return null
	var m: = StandardMaterial3D.new()
	m.albedo_texture = d
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.albedo_color = Color(0.72, 0.68, 0.62)
	var n: = _tex("terrain_rocky_trail_nor_gl.jpg")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


static func sky_texture() -> Texture2D:
	return load(SKY) as Texture2D if ResourceLoader.exists(SKY) else null

static var windy:Dictionary={}
static var wind_shader:Shader
static func wind_material(src:StandardMaterial3D,soft:bool)->Material:
	if windy.has(src): return windy[src]
	if not wind_shader:
		wind_shader=Shader.new()
		wind_shader.code="""
shader_type spatial;
render_mode world_vertex_coords,cull_disabled;
uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool soft;
uniform bool cards;
uniform bool playing;
uniform bool mapped;
uniform vec3 survivor;
uniform float wet;
varying vec3 world_pos;
void vertex(){
	vec2 v=VERTEX.xz-survivor.xz;
	float h=max(0.0,VERTEX.y);
	float gust=sin(TIME*1.65+dot(VERTEX.xz,vec2(0.38,0.2)))+0.34*sin(TIME*3.05+VERTEX.z);
	if(soft){
		VERTEX.xz+=vec2(0.07,0.027)*h*gust;
		if(playing){VERTEX.xz+=v*max(0.0,1.0-length(v))*h*1.4;}
	}else if(cards){
		VERTEX.x+=gust*min(h,12.0)*(0.009+wet*0.006);
	}
	world_pos=VERTEX;
}
void fragment(){
	vec4 leaf=texture(base_tex,UV);
	if(cards && leaf.a<0.4){discard;}
	if(playing){
		vec3 sight=CAMERA_POSITION_WORLD-survivor;
		float t=dot(world_pos-survivor,sight)/max(dot(sight,sight),0.001);
		if(t>0.0 && t<1.02){
			float d=distance(world_pos,survivor+t*sight);
			float noise=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.06711,0.00584))));
			if(noise>smoothstep(0.32,0.96,d)){discard;}
		}
	}
	ALBEDO=leaf.rgb*(cards?vec3(0.66,0.76,0.63):vec3(1.0))*(1.0-0.2*wet);
	if(mapped){NORMAL_MAP=texture(normal_tex,UV).rgb;}
	ROUGHNESS=0.92-0.39*wet;
	SPECULAR=0.3;
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=wind_shader
	mat.set_shader_parameter("base_tex",src.albedo_texture)
	mat.set_shader_parameter("mapped",src.normal_enabled)
	if src.normal_enabled: mat.set_shader_parameter("normal_tex",src.normal_texture)
	mat.set_shader_parameter("soft",soft)
	mat.set_shader_parameter("cards",src.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED)
	windy[src]=mat
	return mat

static func wind_update(at:Vector3,rain:float,playing:bool)->void:
	for mat:ShaderMaterial in windy.values():
		mat.set_shader_parameter("survivor",at+Vector3.UP)
		mat.set_shader_parameter("wet",rain)
		mat.set_shader_parameter("playing",playing)
