class_name Land
extends Node3D
# The whole player map as one ground. tools/map/build.py shapes it from the picture and
# writes way/map; this only draws it, makes it solid and answers questions about it.
# Coordinates are the ones in way/layout.json: x east, z south, heights above the swamp.

const DIR := "res://way/map/"
const CHUNK := 48
# [cell size in metres, seen from, seen to]
const LODS := [[1,0.0,64.0],[2,64.0,140.0],[6,140.0,0.0]]
const WATER_LODS := [[1,0.0,90.0],[2,90.0,0.0]]
const MARGIN := 3                     # chunks of scenery past every edge
const CLIFF := 1.3                    # steepest ground anyone can walk, as a grade
# Draining the school reveals the swamp. Until then its edge is closed. Set this to false
# to walk in at any time.
const SWAMP_NEEDS_SCHOOL := true

static var info := {}
static var width := 0
static var depth := 0
static var corner := Vector2.ZERO
static var heights := PackedFloat32Array()
static var levels := PackedFloat32Array()
static var paint := PackedByteArray()
static var edge := PackedVector2Array()
static var ravine := PackedVector2Array()
static var trails := {}

static func ready_data() -> void:
	if not info.is_empty(): return
	info=JSON.parse_string(FileAccess.get_file_as_string(DIR+"land.json"))
	width=int(info.w)
	depth=int(info.h)
	corner=Vector2(info.x0,info.z0)
	heights=FileAccess.get_file_as_bytes(DIR+"ground.bin").to_float32_array()
	levels=FileAccess.get_file_as_bytes(DIR+"water.bin").to_float32_array()
	paint=FileAccess.get_file_as_bytes(DIR+"paint.bin")
	for p in info.outline: edge.append(Vector2(p[0],p[1]))
	for p in info.ravine: ravine.append(Vector2(p[0],p[1]))
	for key in info.trails:
		var line := PackedVector2Array()
		for p in info.trails[key]: line.append(Vector2(p[0],p[1]))
		trails[key]=line

static func plan(at:Vector3) -> Vector2:
	return Vector2(at.x-PineForestBase.MAP_OFFSET.x,at.z-PineForestBase.MAP_OFFSET.z)

static func _read(grid:PackedFloat32Array, p:Vector2) -> float:
	var x := clampf(p.x-corner.x,0,width-1.001)
	var z := clampf(p.y-corner.y,0,depth-1.001)
	var i := int(x)
	var j := int(z)
	var k := j*width+i
	return lerpf(lerpf(grid[k],grid[k+1],x-i),lerpf(grid[k+width],grid[k+width+1],x-i),z-j)

# Ground height at a map point, above the swamp.
static func height(p:Vector2) -> float:
	return _read(heights,p)

# A named place from the map, standing on the ground.
static func place(name:String) -> Vector3:
	ready_data()
	for m in info.places:
		if m.name==name: return spot(Vector2(m.x,m.z))
	push_error("No place on the map is called "+name)
	return Vector3.ZERO

static func spot(p:Vector2) -> Vector3:
	ready_data()
	return PineForestBase.MAP_OFFSET+Vector3(p.x,height(p),p.y)

static func _tone(p:Vector2, channel:int) -> float:
	var x := clampi(roundi(p.x-corner.x),0,width-1)
	var z := clampi(roundi(p.y-corner.y),0,depth-1)
	return paint[(z*width+x)*4+channel]/255.0

static func jungle(p:Vector2) -> float: return _tone(p,1)
static func burned(p:Vector2) -> float: return _tone(p,2)
static func swamp(p:Vector2) -> float: return _tone(p,3)

static func grade(p:Vector2) -> float:
	return Vector2(height(p+Vector2(.5,0))-height(p-Vector2(.5,0)),height(p+Vector2(0,.5))-height(p-Vector2(0,.5))).length()

static func ravine_distance(p:Vector2) -> float:
	var best := INF
	for i in ravine.size()-1:
		best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,ravine[i],ravine[i+1])))
	return best

# Inside the walkable map. The ravine is its own place, reached by the lift.
static func contains(at:Vector3) -> bool:
	ready_data()
	var p := plan(at)
	return Geometry2D.is_point_in_polygon(p,edge) and not (at.y-PineForestBase.MAP_OFFSET.y<60 and ravine_distance(p)<18)

# Stops people climbing cliffs or stepping off them. Someone already on a cliff may leave it.
static func sheer(from:Vector3, to:Vector3) -> bool:
	var a := plan(from)
	var b := plan(to)
	if a.distance_squared_to(b)<.000001: return false
	if from.y-PineForestBase.MAP_OFFSET.y-height(a)>.5: return false      # on boards or steps, not the ground
	var ahead := b+(b-a).normalized()*.35
	var next := grade(ahead)
	return next>CLIFF and next>grade(a)+.02

# The nearest allowed step: straight on, or along whichever axis is still open.
static func hold(from:Vector3, to:Vector3, open:Callable) -> Vector3:
	for slide in [Vector3(to.x,to.y,from.z),Vector3(from.x,to.y,to.z)]:
		if open.call(slide) and not sheer(from,slide): return slide
	return from

static func area_name(at:Vector3) -> String:
	ready_data()
	var p := plan(at)
	var best := ""
	var near := 26.0
	for m in info.places:
		if m.about.contains(",") and m.level_radius<=3: continue
		var d := p.distance_to(Vector2(m.x,m.z))-float(m.level_radius)*.5
		if d<near and absf(at.y-PineForestBase.MAP_OFFSET.y-m.y)<12:
			near=d
			best=TITLES.get(m.name,m.name)
	if best!="": return best
	if burned(p)>.5: return "Burned Heights"
	if swamp(p)>.5: return "The Swamp"
	if p.y<96 and height(p)>50: return "Harim"
	return "The Jungle" if jungle(p)>.5 else "Pine Forest"

const TITLES := {"Farangi":"The Ravine","Miklat":"Agent Jones' Lair","Pir":"Mine Shaft","Oplo":"Gun Trailer","Pyrgos":"Radio Tower","Pezouli":"High Shelf","Mapal":"The Great Falls","Thea":"The Overlook","Shaar":"Gate House","Ptosi":"The Fallen Bird","Dendro":"Clan of the Mother Tree","Naos":"Temple of Seven Rings","Fylakas":"Ranger Station","Telos":"Road's End","Horvot":"The Broken Walls","Livadi":"Flower Meadow","Agam":"Mirror Lake","Bolan":"The Swallowing Hole","Xylo":"Old Logging Camp","Kfar":"Stilt Village","Vythos":"The Drowned End","School":"Abandoned School","Campsite 1":"Campsite","Campsite 2":"Campsite","Gate 1":"Harim","Gate 2":"Harim"}

func depth_at(at:Vector3) -> float:
	var p := plan(at)
	var level := _read(levels,p)
	return clampf(level-(at.y-PineForestBase.MAP_OFFSET.y),0.0,3.0) if level>-20 and level<200 else 0.0

# --- drawing ------------------------------------------------------------------

var soil := ShaderMaterial.new()
var water := ShaderMaterial.new()
static var _tiles := {}

func build() -> void:
	name="Land"
	ready_data()
	add_to_group(WaterQuery.GROUP)
	var ground := ImageTexture.create_from_image(Image.create_from_data(width,depth,false,Image.FORMAT_RF,heights.to_byte_array()))
	var level := ImageTexture.create_from_image(Image.create_from_data(width,depth,false,Image.FORMAT_RF,levels.to_byte_array()))
	var tint := ImageTexture.create_from_image(Image.create_from_data(width,depth,false,Image.FORMAT_RGBA8,paint))
	soil.shader=preload("res://way/land.gdshader")
	for key in ["forest_ground_04","forest_leaves_04","mossy_rock","rocky_trail"]:
		soil.set_shader_parameter(key,load(EnvPolyhaven.TEX+"terrain_"+key+"_diff.jpg"))
	soil.set_shader_parameter("rock_detail",load(EnvPolyhaven.TEX+"terrain_rocky_trail_nor_gl.jpg"))
	soil.set_shader_parameter("grass",preload("res://way/soil/grass_ground_diff.jpg"))
	soil.set_shader_parameter("mud",preload("res://way/soil/mud_cracked_dry_riverbed_002_diff.jpg"))
	soil.set_shader_parameter("cliff",preload("res://assets/cc0/materials/rock_wall/diff.jpg"))
	water.shader=preload("res://way/land_water.gdshader")
	water.set_shader_parameter("panorama",EnvPolyhaven.sky_texture())
	water.set_shader_parameter("spray",preload("res://way/particles/smoke_04.png"))
	for mat:ShaderMaterial in [soil,water]:
		mat.set_shader_parameter("ground",ground)
		mat.set_shader_parameter("level",level)
		mat.set_shader_parameter("paint",tint)
		mat.set_shader_parameter("corner",corner)
		mat.set_shader_parameter("origin",PineForestBase.MAP_OFFSET)
	_draw_ground()
	_solid()

func _draw_ground() -> void:
	var across := ceili((width-1)/float(CHUNK))
	var down := ceili((depth-1)/float(CHUNK))
	for cx in range(-MARGIN,across+MARGIN):
		for cz in range(-MARGIN,down+MARGIN):
			var low := INF
			var high := -INF
			var wet := false
			for x in range(cx*CHUNK,(cx+1)*CHUNK+1,3):
				for z in range(cz*CHUNK,(cz+1)*CHUNK+1,3):
					var k := clampi(z,0,depth-1)*width+clampi(x,0,width-1)
					low=minf(low,heights[k])
					high=maxf(high,heights[k])
					if levels[k]>-50:
						wet=true
						high=maxf(high,levels[k])
			var box := AABB(Vector3(0,low-14,0),Vector3(CHUNK,high-low+20,CHUNK))
			var at := Vector3(corner.x+cx*CHUNK,0,corner.y+cz*CHUNK)
			var inside := cx>=0 and cz>=0 and cx<across and cz<down
			for lod in LODS:
				if not inside and lod[0]<6: continue
				_tile("Ground",at,box,lod if inside else [6,0.0,0.0],soil)
			if wet:
				for lod in WATER_LODS: _tile("Water",at,box,lod,water).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _tile(label:String, at:Vector3, box:AABB, lod:Array, mat:Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name="%s_%d_%d_%d" % [label,at.x,at.z,lod[0]]
	node.mesh=grid(CHUNK,lod[0],label=="Ground")
	node.material_override=mat
	node.position=at
	node.custom_aabb=box
	node.visibility_range_begin=lod[1]
	node.visibility_range_end=lod[2]
	add_child(node)
	return node

# A flat square of the ground. The shader lifts it, so every chunk shares three meshes.
# UV.x marks the skirt that hides the step between two levels of detail.
static func grid(size:int, step:int, skirt:=true) -> ArrayMesh:
	var key := Vector3i(size,step,int(skirt))
	if _tiles.has(key): return _tiles[key]
	var n := size/step
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	for z in n+1:
		for x in n+1:
			v.append(Vector3(x*step,0,z*step))
			uv.append(Vector2.ZERO)
	for z in n:
		for x in n:
			var a := z*(n+1)+x
			index.append_array([a,a+1,a+n+1,a+1,a+n+2,a+n+1])
	if skirt:
		var rim := []
		for i in n: rim.append(i)
		for i in n: rim.append(i*(n+1)+n)
		for i in n: rim.append(n*(n+1)+n-i)
		for i in n: rim.append((n-i)*(n+1))
		var base := v.size()
		for k in rim:
			v.append(v[k])
			uv.append(Vector2(1,0))
		for i in rim.size():
			var j := (i+1)%rim.size()
			index.append_array([rim[i],base+i,rim[j],rim[j],base+i,base+j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_tiles[key]=out
	return out

func _solid() -> void:
	var shape := HeightMapShape3D.new()
	shape.map_width=width
	shape.map_depth=depth
	shape.map_data=heights
	var body := StaticBody3D.new()
	body.name="Ground"
	body.collision_layer=1|PineForestBase.GROUND
	body.collision_mask=0
	body.add_to_group(World.NAV_GROUP)
	var col := CollisionShape3D.new()
	col.shape=shape
	body.add_child(col)
	body.position=Vector3(corner.x+(width-1)*.5,0,corner.y+(depth-1)*.5)
	add_child(body)

# --- the trees already in the game, spread over the map by region -----------------

const Plants := preload("res://scripts/menu/menu_shrubs.gd")
const TREES := ["pine","fir","dead","CecropiaTree01","Banana01","Bamboo01"]

func grow() -> void:
	var rows := FileAccess.get_file_as_bytes(DIR+"trees.bin").to_float32_array()
	var groups := {}
	for key in TREES: groups[key]=[]
	var trunks := StaticBody3D.new()
	trunks.name="Trunks"
	trunks.collision_mask=0
	trunks.add_to_group(World.NAV_GROUP)
	add_child(trunks)
	for i in range(0,rows.size(),5):
		var key:String = TREES[int(rows[i])]
		var p := Vector2(rows[i+1],rows[i+2])
		if Marsh.cleared(p) or Places.cleared(p): continue
		var size := rows[i+3]
		var at := Vector3(p.x,height(p)-.1,p.y)
		groups[key].append(Transform3D(Basis(Vector3.UP,rows[i+4]).scaled(Vector3.ONE*size),at))
		if not key in ["Banana01","Bamboo01"]: PineForestBase._trunk(trunks,at,size if key in ["pine","fir"] else 12.0)
	for key in ["pine","fir"]:
		for lod in [1,2,3]:
			var mesh := EnvPBR.impostor("fir_a" if key=="fir" else "fir_b",.47,1.0) if lod==3 else EnvPolyhaven.mesh(PineForestBase.MODELS[key],lod)
			var fitted := []
			for xf:Transform3D in groups[key]: fitted.append(xf.scaled_local(Vector3.ONE/mesh.get_aabb().size.y))
			EnvPolyhaven.cells(self,mesh,fitted,"PH_"+key+str(lod),[0,0,16,36][lod],[0,16,36,170][lod],24 if lod==3 else 16,lod==1)
	EnvPolyhaven.cells(self,EnvPolyhaven.mesh("dead_tree",1),groups.dead,"PH_dead",0,110,24)
	for species in ["CecropiaTree01","Banana01","Bamboo01"]:
		for part in Plants._meshes("res://way/"+species+".glb"):
			var mesh:Mesh = part.mesh
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as StandardMaterial3D
				if mat and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
					mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold=.42
					mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			var list := []
			for xf:Transform3D in groups[species]: list.append(xf*part.xf)
			EnvPolyhaven.cells(self,mesh,list,species,0,75 if species=="CecropiaTree01" else 45,20)
