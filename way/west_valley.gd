class_name WestValley
extends Node3D

# The low ground west of the park, where both clothing stores are: the tree people's
# clan under the Mother Tree, then the Gate House at the top left of the forest.
# It uses the mountain's own ground. Coordinates are the ones in way/layout.json:
# x east, y (Vector2) south, heights in metres.
const CLAN := Vector2(94,218)
const GATE := Vector2(58,72)
const CLAN_REACH := 34.0
const GATE_REACH := 24.0
const TRAIL_REACH := 22.0
# Level ground for each store: centre x, centre y, radius, height
const PADS := [Vector4(94,218,17,-5),Vector4(58,72,12,2.5)]
const ROUTE := [Vector2(182,227),Vector2(160,230),Vector2(140,231),Vector2(122,227),Vector2(106,223),Vector2(94,217),Vector2(83,204),Vector2(71,190),Vector2(61,168),Vector2(59,150),Vector2(60,118),Vector2(61,92),Vector2(59,78)]
# Joins the trail to the park's own, across the head of the stream.
const LANE := [Vector2(236,233),Vector2(222,237),Vector2(206,235),Vector2(192,231),Vector2(180,227)]
# The mountain mesh stops here. Past it is scenery.
const SOUTH := 244.5
const EAST := 176.0
# West of this line the walking mesh is this node's own.
const SEAM := 150.0
const GROUP := "west_ground"

const HUT := Vector2(98.5,206.5)
const MOTHER_TREE := Vector2(84.5,225)
const FIRE := Vector2(98,221)
const HOUSE := Vector2(58,66)
const STORES := {
	"clan": {"title": "Tree People", "sign": "TREE PEOPLE   /   CLOTHES", "prompt": "Browse clothes", "at": Vector2(96.5,212.2), "stand": Vector2(95.2,214.2), "face": Vector2(98,221),
		"look": {"body": 1, "tone": 3, "hair_color": 1, "wear": {"hair": "long", "top": "mail", "bottom": "canvas", "shoes": "boots"}, "dye": {"top": 7}}},
	# Brandonn will name whose house this is. Put the name in "title" and "sign".
	"gate": {"title": "Gate House", "sign": "GATE HOUSE   /   CLOTHES", "prompt": "Browse clothes", "at": Vector2(59.2,73.6), "stand": Vector2(57.8,75.6), "face": Vector2(60,84),
		"look": {"body": 0, "tone": 1, "hair_color": 5, "wear": {"hair": "slick", "beard": "beard", "top": "blazer", "bottom": "jeans", "shoes": "black_shoes"}}},
}
const Plants := preload("res://scripts/menu/menu_shrubs.gd")

var world:World
var keepers := {}
var _bins := {}
var _tick := 0.0

static func plan(at:Vector3) -> Vector2:
	return Vector2(at.x-PineForestBase.MAP_OFFSET.x,at.z-PineForestBase.MAP_OFFSET.z)

static func spot(at:Vector2, height:=0.0) -> Vector3:
	return PineForestBase.MAP_OFFSET+Vector3(at.x,height,at.y)

static func _along(line:Array, p:Vector2) -> float:
	var best := INF
	for i in line.size()-1:
		best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])))
	return best

static func trail(p:Vector2) -> float:
	return _along(ROUTE,p)

# True where the park's trees and brush give way to the lane.
static func on_lane(at:Vector3) -> bool:
	var p := plan(at)
	return p.x>174 and p.x<238 and p.y>220 and p.y<244 and _along(LANE,p)<2.8

# Paint the lane on the park's ground. Plants already keep off painted trail.
static func paint_lane(park:Mesh) -> ArrayMesh:
	var arrays := park.surface_get_arrays(0)
	var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var masks:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		var at := points[i]+PineForestBase.ORIGIN
		if not on_lane(at): continue
		masks[i].x=maxf(masks[i].x,1.0-smoothstep(.9,2.8,_along(LANE,plan(at))))
	arrays[Mesh.ARRAY_TEX_UV]=masks
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

static func _inside(p:Vector2, margin:=0.0) -> bool:
	# Room to cut the corner on the park's own ground, just west of its old limit.
	if p.x>167.5 and p.x<=EAST and p.y>204 and p.y<256: return true
	if p.y>SOUTH-margin or p.x>EAST: return false
	return p.distance_to(CLAN)<CLAN_REACH-margin or p.distance_to(GATE)<GATE_REACH-margin or trail(p)<TRAIL_REACH-margin

static func contains(at:Vector3) -> bool:
	return _inside(plan(at))

# Stop at the edge of the valley and slide along it.
static func hold(from:Vector3, to:Vector3) -> Vector3:
	for slide in [Vector3(to.x,to.y,from.z),Vector3(from.x,to.y,to.z)]:
		if contains(slide): return slide
	return from

static func area_name(at:Vector3) -> String:
	var p := plan(at)
	if p.distance_to(CLAN)<CLAN_REACH: return "Clan of the Mother Tree"
	if p.distance_to(GATE)<GATE_REACH: return "Gate House"
	return "West trail"

static func store_near(at:Vector3) -> String:
	var p := plan(at)
	for id in STORES:
		if p.distance_to(STORES[id].at)<3.2: return id
	return ""

static func loot_sites() -> Array[Vector3]:
	var out:Array[Vector3] = []
	for p:Vector2 in [Vector2(133,238),Vector2(112,214),Vector2(76,212),Vector2(80,190),Vector2(52,160),Vector2(68,134),Vector2(52,106),Vector2(70,84)]:
		out.append(spot(p))
	return out

static func _height(p:Vector2, y:float) -> float:
	for pad:Vector4 in PADS:
		y=lerpf(pad.w,y,smoothstep(pad.z,pad.z+9.0,p.distance_to(Vector2(pad.x,pad.y))))
	return y

# The park's ground stands about two metres above the mountain's where they overlap.
# Raise the approach to meet it, then drop out of sight underneath.
const PARK_EDGE := 169.0
var _park := {}
func _read_park() -> void:
	for v:Vector3 in PineForestBase.TERRAIN.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var p := v+PineForestBase.ORIGIN-PineForestBase.MAP_OFFSET
		if p.x<EAST+4 and p.z<262: _park[Vector2i(roundi(p.x),roundi(p.z))]=p.y

func _approach(p:Vector3) -> float:
	if p.x<153 or p.z<196: return p.y
	var x := maxf(p.x,PARK_EDGE)
	var a := Vector2i(floori(x),floori(p.z))
	var top := 0.0
	var weight := 0.0
	for dx in 2:
		for dz in [-1,0,1,2]:
			var key := a+Vector2i(dx,dz)
			if not _park.has(key): continue
			var w := maxf(.01,1.6-Vector2(key).distance_to(Vector2(x,p.z)))
			top+=_park[key]*w
			weight+=w
	if weight==0: return p.y
	var y:float = top/weight-.04-1.6*smoothstep(PARK_EDGE+.3,PARK_EDGE+2.0,p.x)
	return lerpf(p.y,y,smoothstep(153,PARK_EDGE-1.5,p.x)*smoothstep(196,204,p.z))

func build(host:World, mountain:MeshInstance3D) -> void:
	world=host
	name="WestValley"
	_read_park()
	_ground(mountain)
	_clan()
	_gate_house()
	_grow()

# Take this node's part out of the mountain. What is left stays with the mountain,
# and mountain_faces() is what its collision should be made from.
var _kept:PackedVector3Array
func mountain_faces() -> PackedVector3Array:
	return _kept

func _ground(mountain:MeshInstance3D) -> void:
	var source := mountain.mesh.surface_get_arrays(0)
	var points:PackedVector3Array = mountain.transform*(source[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	preload("res://way/mapal.gd").fit(mountain,source,points)
	var index:PackedInt32Array = source[Mesh.ARRAY_INDEX]
	if index.is_empty(): index=PackedInt32Array(range(points.size()))
	var stays := PackedInt32Array()
	var mine := PackedVector3Array()
	var solid_from := PackedByteArray()
	for i in range(0,index.size(),3):
		var a := points[index[i]]
		var b := points[index[i+1]]
		var c := points[index[i+2]]
		var mid := (a+b+c)/3
		var walk := mid.x<SEAM and mid.z>54
		if walk or (mid.x<EAST and mid.z>190):
			mine.append_array([a,b,c])
			solid_from.append(1 if walk else 0)
		else:
			stays.append_array(index.slice(i,i+3))
			_kept.append_array([a,b,c])
	source[Mesh.ARRAY_INDEX]=stays
	preload("res://way/harim.gd").paint(mountain,source,points)
	var rest := ArrayMesh.new()
	rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source)
	mountain.mesh=rest
	var faces := PackedVector3Array()
	var solid := PackedVector3Array()
	# Ground past the edge still stops bullets and cameras, but no path leads onto it.
	var beyond := PackedVector3Array()
	var approach := PackedVector3Array()
	for i in range(0,mine.size(),3):
		var mid := (mine[i]+mine[i+1]+mine[i+2])/3
		var p := Vector2(mid.x,mid.z)
		var away := minf(trail(p),minf(p.distance_to(CLAN)-17,p.distance_to(GATE)-12))
		# Finer ground where the trail is painted and the stores are levelled.
		var fine := _split(mine.slice(i,i+3),2) if away<34 else mine.slice(i,i+3)
		for k in fine.size():
			fine[k].y=_height(Vector2(fine[k].x,fine[k].z),fine[k].y)
			fine[k].y=_approach(fine[k])
		faces.append_array(fine)
		if away<34 or not solid_from[i/3]:
			var walk := solid if solid_from[i/3] else approach
			for k in range(0,fine.size(),3):
				var c := (fine[k]+fine[k+1]+fine[k+2])/3
				(walk if _inside(Vector2(c.x,c.z),1.5) else beyond).append_array(fine.slice(k,k+3))
		for k in range(0,fine.size(),3): _bin(fine,k)
	var soil:Material = world.pine_soil
	add_child(_surface("WestGround",faces,soil))
	_body(solid)
	_body(beyond,false)
	# This part is east of the seam, so the park's walking mesh covers it.
	_body(approach,false).add_to_group(World.NAV_GROUP)
	# Scenery past the south edge: the same ground, mirrored.
	var edge := -INF
	for p in points: edge=maxf(edge,p.z)
	var far := PackedVector3Array()
	for i in range(0,faces.size(),3):
		if minf(faces[i].z,minf(faces[i+1].z,faces[i+2].z))<edge-90: continue
		for k in [0,2,1]:
			var p := faces[i+k]
			p.z=2*edge-p.z
			far.append(p)
		_bin(far,far.size()-3)
	add_child(_surface("WestBackdrop",far,soil))

static func _split(tri:PackedVector3Array, times:int) -> PackedVector3Array:
	for t in times:
		var out := PackedVector3Array()
		for i in range(0,tri.size(),3):
			var a := tri[i]
			var b := tri[i+1]
			var c := tri[i+2]
			var ab := (a+b)/2
			var bc := (b+c)/2
			var ca := (c+a)/2
			out.append_array([a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,ca])
		tri=out
	return tri

func _bin(faces:PackedVector3Array, i:int) -> void:
	var a := faces[i]
	var b := faces[i+1]
	var c := faces[i+2]
	for x in range(floori(minf(a.x,minf(b.x,c.x))/6),floori(maxf(a.x,maxf(b.x,c.x))/6)+1):
		for z in range(floori(minf(a.z,minf(b.z,c.z))/6),floori(maxf(a.z,maxf(b.z,c.z))/6)+1):
			var key := Vector2i(x,z)
			if not _bins.has(key): _bins[key]=[]
			_bins[key].append([a,b,c])

# Height of the ground at a map point, or NAN off the edge.
func ground(p:Vector2) -> float:
	for tri in _bins.get(Vector2i(floori(p.x/6),floori(p.y/6)),[]):
		var a := Vector2(tri[0].x,tri[0].z)
		var b := Vector2(tri[1].x,tri[1].z)-a
		var c := Vector2(tri[2].x,tri[2].z)-a
		var area := b.cross(c)
		if absf(area)<.0001: continue
		var v := (p-a).cross(c)/area
		var w := b.cross(p-a)/area
		if v>-.001 and w>-.001 and v+w<1.001: return tri[0].y+v*(tri[1].y-tri[0].y)+w*(tri[2].y-tri[0].y)
	return NAN

func _at(p:Vector2) -> Vector3:
	return Vector3(p.x,ground(p),p.y)

# The soil shader paints the trail where UV.x is high.
static func _surface(label:String, faces:PackedVector3Array, mat:Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for p in faces:
		var at := Vector2(p.x,p.z)
		var worn := 1.0-smoothstep(.7,2.6,trail(at)+sin(at.x*1.7)*cos(at.y*1.3)*.35) if p.z<SOUTH+1.5 else 0.0
		for pad:Vector4 in PADS:
			worn=maxf(worn,.55*(1.0-smoothstep(4.0,pad.z*.8,at.distance_to(Vector2(pad.x,pad.y)))))
		st.set_uv(Vector2(worn,0))
		st.add_vertex(p)
	st.index()
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name=label
	node.mesh=st.commit()
	node.material_override=mat
	return node

func _body(faces:PackedVector3Array, walkable:=true) -> StaticBody3D:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	return _shape(shape,Transform3D.IDENTITY,true,walkable)

func _shape(shape:Shape3D, at:Transform3D, land:=false, walkable:=true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer=1|(PineForestBase.GROUND if land else 0)
	body.collision_mask=0
	if walkable: body.add_to_group(GROUP)
	var col := CollisionShape3D.new()
	col.shape=shape
	col.transform=at
	body.add_child(col)
	add_child(body)
	return body

func _model(path:String, at:Vector2, yaw:float, size:float, solid:=true, sink:=0.0) -> Node3D:
	var node:Node3D = (load(path) as PackedScene).instantiate()
	node.transform=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),_at(at)-Vector3.UP*sink)
	add_child(node)
	if solid:
		for part in Plants._meshes(path): _shape_scaled(part.mesh,node.transform*part.xf)
	return node

# Physics shapes cannot be scaled reliably, so scale the triangles instead.
func _shape_scaled(mesh:Mesh, at:Transform3D) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(at*mesh.get_faces())
	_shape(shape,Transform3D.IDENTITY)

func _great_tree(at:Vector2, yaw:float, size:float) -> void:
	var node := _model("res://way/clan/clan_tree.glb",at,yaw,size,false,.25*size)
	for mi:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold=.45
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var trunk := CylinderShape3D.new()
	trunk.radius=1.05*size
	trunk.height=6
	_shape(trunk,Transform3D(Basis.IDENTITY,_at(at)+Vector3.UP*2.5))

func _lamp(at:Vector2, up:float, reach:float, energy:float) -> void:
	var light := OmniLight3D.new()
	light.position=_at(at)+Vector3.UP*up
	light.light_color=Color("ffb469")
	light.light_energy=energy
	light.omni_range=reach
	light.distance_fade_enabled=true
	light.distance_fade_begin=60
	light.distance_fade_length=15
	add_child(light)

func _clan() -> void:
	_great_tree(MOTHER_TREE,.6,1.8)
	for t:Vector4 in [Vector4(111,206,2.1,.95),Vector4(114,236,4.0,.85),Vector4(98,240,.3,1.0),Vector4(72,218,5.1,.9),Vector4(88,201,1.2,.8)]:
		_great_tree(Vector2(t.x,t.y),t.z,t.w)
	_model("res://way/clan/thatched_shack.glb",HUT,HUT_YAW,1.25)
	_model("res://way/frontier/campfire-ring.glb",FIRE,0,1,false)
	_lamp(FIRE,1.0,11,1.6)
	_lamp(STORES.clan.at+Vector2(.8,-1),2.5,8,1.3)
	_model("res://assets/env/models/survival/signpost.glb",Vector2(174,230),-PI/2,2.2,false)
	# One more signpost where the lane leaves the park trail.
	var post:Node3D = (load("res://assets/env/models/survival/signpost.glb") as PackedScene).instantiate()
	post.transform=Transform3D(Basis(Vector3.UP,-PI/2).scaled(Vector3.ONE*2.2),Vector3(233,7.3,230))
	add_child(post)
	_keeper("clan")

const HUT_YAW := 0.0

func _gate_house() -> void:
	var house := Building.new()
	house.plan=BuildingPlans.PLANS["cottage"]
	house.position=_at(HOUSE)
	add_child(house)
	await house.build()
	for body in house.find_children("*","StaticBody3D",true,false):
		body.remove_from_group(World.NAV_GROUP)
		body.add_to_group(GROUP)
	_lamp(STORES.gate.at+Vector2(-1,.6),2.4,9,1.4)
	_keeper("gate")

func _keeper(id:String) -> void:
	var store:Dictionary = STORES[id]
	var who := Player.new()
	who.name="Keeper_"+id
	who.collision_layer=0
	who.collision_mask=0
	add_child(who)
	who.setup()
	who.apply_look(store.look)
	who.position=_at(store.at)
	var facing:Vector2 = store.face-store.at
	who.rotation.y=atan2(facing.x,facing.y)
	keepers[id]=who
	var label := Label3D.new()
	label.text=store.sign
	label.position=who.position+Vector3.UP*2.9
	label.visibility_range_end=38
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=38
	add_child(label)

# Shopkeepers only animate, and turn to the player, when someone is close enough to see.
func tick(delta:float, at:Vector3) -> void:
	_tick-=delta
	for id in keepers:
		var who:Player = keepers[id]
		var away := who.global_position.distance_to(at)
		if _tick<=0:
			who.visible=away<70
			who.process_mode=Node.PROCESS_MODE_INHERIT if who.visible else Node.PROCESS_MODE_DISABLED
		if not who.visible: continue
		who.play("idle")
		if away<7:
			var to := at-who.global_position
			who.rotation.y=lerp_angle(who.rotation.y,atan2(to.x,to.z),minf(1,delta*4))
	if _tick<=0: _tick=.5

func _grow() -> void:
	var trees := {"pine":[],"fir":[]}
	var low := {"fern":[],"grass":[]}
	var rng := RandomNumberGenerator.new()
	rng.seed=2218
	var trunks := StaticBody3D.new()
	trunks.name="WestTrunks"
	trunks.add_to_group(GROUP)
	add_child(trunks)
	for gx in range(0,int(166/5.0)):
		for gz in range(12,int(330/5.0)):
			var p := Vector2(gx*5.0+rng.randf_range(-2,2),gz*5.0+rng.randf_range(-2,2))
			var size := rng.randf_range(11,19)
			var spin := rng.randf()*TAU
			var kind := "fir" if rng.randf()<.45 else "pine"
			var keep := rng.randf()
			var near := trail(p)
			if near<3.4 or p.distance_to(CLAN)<20 or p.distance_to(GATE)<13.5: continue
			if near>75 and p.distance_to(CLAN)>75: continue
			if keep>(.5 if near<14 else .8): continue
			var y := ground(p)
			if is_nan(y): continue
			trees[kind].append(Transform3D(Basis(Vector3.UP,spin).scaled(Vector3.ONE*size),Vector3(p.x,y-.1,p.y)))
			if near<TRAIL_REACH+3 or p.distance_to(CLAN)<CLAN_REACH+3:
				var shape := CylinderShape3D.new()
				shape.radius=clampf(size*.02,.075,.53)
				shape.height=4
				var col := CollisionShape3D.new()
				col.shape=shape
				col.position=Vector3(p.x,y+1.7,p.y)
				trunks.add_child(col)
	for i in 3600:
		var p := Vector2(rng.randf_range(30,166),rng.randf_range(58,262))
		var kind := "fern" if rng.randf()<.4 else "grass"
		var size := rng.randf_range(2.4,5.0) if kind=="fern" else rng.randf_range(.8,1.5)
		var spin := rng.randf()*TAU
		if trail(p)<1.9 or trail(p)>30: continue
		if p.distance_to(CLAN)<9 or p.distance_to(HUT)<6 or (absf(p.x-HOUSE.x)<7.5 and absf(p.y-HOUSE.y)<8): continue
		var y := ground(p)
		if not is_nan(y): low[kind].append(Transform3D(Basis(Vector3.UP,spin).scaled(Vector3.ONE*size),Vector3(p.x,y,p.y)))
	# Same models and distances as the park.
	for key in trees:
		for lod in 4:
			var mesh := EnvPBR.impostor("fir_a" if key=="fir" else "fir_b",.47,1.0) if lod==3 else EnvPolyhaven.mesh("pine_a" if key=="pine" else "fir_a",lod)
			var places := []
			for at:Transform3D in trees[key]: places.append(at.scaled_local(Vector3.ONE/mesh.get_aabb().size.y))
			EnvPolyhaven.cells(self,mesh,places,"PH_west_"+key+str(lod),[0,6,15,34][lod],[6,15,34,140][lod],12,lod==0)
	for key in low:
		EnvPolyhaven.cells(self,EnvPolyhaven.mesh(key,1),low[key],"PH_"+key+"_west",0,15,10)

	_verge()

# Keep the trail readable from both ends. The shaded banks below the clan
# favour ferns, with roots along the Mother Tree and nettles up the slope.
func _verge() -> void:
	var library:=preload("res://scripts/menu/menu_shrubs.gd")
	var rng:=RandomNumberGenerator.new()
	rng.seed=9201
	var patches:={"shrub":[],"nettle":[],"fern":[],"roots":[]}
	for i in 350:
		var a:Vector2=ROUTE[i%(ROUTE.size()-1)]
		var b:Vector2=ROUTE[i%(ROUTE.size()-1)+1]
		var side:=1 if rng.randf()<.5 else -1
		var center:=a.lerp(b,rng.randf())+(b-a).normalized().orthogonal()*rng.randf_range(3.1,14.)*side
		var kind:="shrub" if rng.randf()<.22 else ("nettle" if center.y<170 else "fern")
		for j in range(2 if kind=="shrub" else 5):
			var p:=center+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(.1,2.3)
			if trail(p)<2.3 or p.distance_to(CLAN)<10 or p.distance_to(GATE)<9 or p.distance_to(HUT)<7:continue
			var y:=ground(p)
			if is_nan(y):continue
			var size:Vector2=library.PLANTS[kind].scale
			var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(size.x,size.y))
			patches[kind].append(Transform3D(basis,Vector3(p.x,y-.04,p.y)))
	for i in 32:
		var angle:=rng.randf()*TAU
		var p:=MOTHER_TREE+Vector2.RIGHT.rotated(angle)*rng.randf_range(3.,7.)
		var pos:=_at(p)
		if not pos.is_finite() or trail(p)<2:continue
		var basis:=Basis(Vector3.UP,-angle).scaled(Vector3.ONE*rng.randf_range(1.2,2.8))
		patches.roots.append(Transform3D(basis,pos-Vector3.UP*.05))
	EnvPolyhaven.cells(self,EnvPolyhaven.mesh("roots",1),patches.roots,"ClanRoots",0,16,12)
	for key in ["fern","nettle","shrub"]:
		for part in library._meshes(library.PLANTS[key].path):
			var placements:=[]
			for t:Transform3D in patches[key]:placements.append(t*part.xf)
			EnvPolyhaven.cells(self,part.mesh,placements,"WestBank_"+key,0,16,14)

# The valley's own walking mesh, joined to the park's along the seam.
func navigation() -> NavigationRegion3D:
	var region := NavigationRegion3D.new()
	region.name="WestNav"
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type=NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode=NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name=GROUP
	nav.cell_size=.4
	nav.cell_height=.25
	nav.agent_radius=.4
	nav.agent_height=1.75
	nav.agent_max_climb=.5
	nav.agent_max_slope=50
	nav.filter_baking_aabb=AABB(Vector3(24,-24,54),Vector3(SEAM-24,60,192))
	region.navigation_mesh=nav
	add_child(region)
	for z in range(210,244,4):
		var link := NavigationLink3D.new()
		link.start_position=_at(Vector2(SEAM-1.5,z))
		link.end_position=_at(Vector2(SEAM+1.5,z))
		region.add_child(link)
	region.bake_navigation_mesh(true)
	return region
