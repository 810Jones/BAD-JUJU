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
	# Seat the complete ranger depot on the camp grade. Blend back into
	# the hillside beyond its footprint before building terrain and physics.
	for z in range(288,304):
		for x in range(259,278):
			var d:=Vector2(maxf(0.,absf(x-268.5)-4.5),maxf(0.,absf(z-295.5)-2.5)).length()
			var k:=(z-int(corner.y))*width+x-int(corner.x)
			heights[k]=lerpf(14.,heights[k],smoothstep(0.,5.,d))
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
	# Match the two triangles of the near water mesh. Dry vertices are
	# masked by the shader and must never pull the other triangle down.
	var x := clampf(p.x-corner.x,0,width-1.001)
	var z := clampf(p.y-corner.y,0,depth-1.001)
	var k := int(z)*width+int(x)
	var u := x-floorf(x)
	var v := z-floorf(z)
	var other := u+v>1.0
	var a := levels[k+width+1] if other else levels[k]
	var b := levels[k+1]
	var c := levels[k+width]
	var weights := Vector3(u+v-1.,1.-v,1.-u) if other else Vector3(1.-u-v,u,v)
	var mask := Vector3(float(a>-50.),float(b>-50.),float(c>-50.))
	if weights.dot(mask)<.999: return 0.
	var level := weights.dot(Vector3(maxf(a,-20.),maxf(b,-20.),maxf(c,-20.)))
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
	for surface in ["burned_ground_01","snow_02"]:
		for layer in ["diff","nor_gl"]:
			var asset:String=surface+"_"+layer
			soil.set_shader_parameter(asset,load("res://way/soil/"+asset+".jpg"))
	soil.set_shader_parameter("grass",preload("res://way/soil/grass_ground_diff.jpg"))
	soil.set_shader_parameter("mud",preload("res://way/soil/mud_cracked_dry_riverbed_002_diff.jpg"))
	soil.set_shader_parameter("cliff_normal",preload("res://assets/cc0/materials/rock_wall/nor_gl.jpg"))
	soil.set_shader_parameter("cliff",preload("res://assets/cc0/materials/rock_wall/diff.jpg"))
	water.shader=preload("res://way/land_water.gdshader")
	water.set_shader_parameter("panorama",EnvPolyhaven.sky_texture())
	water.set_shader_parameter("surface_detail",preload("res://way/soil/snow_02_nor_gl.jpg"))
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

# Mipmaps thin out the twig atlases well before a tree reaches its
# distance cutoff. Keep more of the photographed needles at distance.
# Use private materials so the menu trees retain their existing settings.
func _canopy(key:String,lod:int)->Mesh:
	var source:=EnvPBR.impostor("fir_a" if key=="fir" else "fir_b",.47,1.0) if lod==3 else EnvPolyhaven.mesh(PineForestBase.MODELS[key],lod)
	var tree:=source.duplicate() as Mesh
	for i in tree.get_surface_count():
		var original:=tree.surface_get_material(i) as StandardMaterial3D
		if not original or original.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:continue
		var leaves:=original.duplicate() as StandardMaterial3D
		leaves.alpha_scissor_threshold=[.4,.27,.19,.21][lod]
		leaves.albedo_color=Color(.68,.77,.67) if lod<3 else Color(.64,.73,.69)
		leaves.metallic_specular=.09
		tree.surface_set_material(i,leaves)
	return tree

# Younger firs grow in pockets around established trees, leaving the
# meadow, high ground and the three-metre trail shoulders unobstructed.
func _young_firs(rows:PackedFloat32Array,trunks:StaticBody3D)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=8853
	var occupied:={}
	for i in range(0,rows.size(),5):
		occupied[Vector2i(floori(rows[i+1]/2.),floori(rows[i+2]/2.))]=true
	var young:=[]
	var mesh:=EnvPBR.tree("fir_b","fir",Color(.82,.88,.79)).duplicate() as Mesh
	for i in mesh.get_surface_count():
		var mat:=mesh.surface_get_material(i) as BaseMaterial3D
		if mat and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			mat=mat.duplicate()
			mat.alpha_scissor_threshold=.26
			mesh.surface_set_material(i,mat)
	var box:=mesh.get_aabb()
	var distant:=[]
	for i in range(0,rows.size(),5):
		if rows[i]>1. or rng.randf()>.7:continue
		var tree:=Vector2(rows[i+1],rows[i+2])
		if height(tree)>48 or swamp(tree)>.15 or burned(tree)>.2 or jungle(tree)>.5:continue
		for j in 2:
			var p:=tree+Vector2.RIGHT.rotated(rows[i+4]+j*1.6)*rng.randf_range(2.6,4.5)
			var cell:=Vector2i((p/2.).floor())
			if occupied.has(cell) or Marsh.cleared(p) or Places.cleared(p) or grade(p)>.7:continue
			if p.distance_to(Places.MEADOW)<22. or p.distance_to(Vector2(62,398))<20.:continue
			if not Geometry2D.is_point_in_polygon(p,edge) or ravine_distance(p)<24:continue
			var y:=height(p)
			if _read(levels,p)>y-1. or y<3.:continue
			var clear:=true
			for d in [Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
				if _tone(p+d*1.8,0)>.03:
					clear=false
					break
			if not clear:continue
			for m in info.places:
				if p.distance_to(Vector2(m.x,m.z))<maxf(m.level_radius+3.,8.):
					clear=false
					break
			if not clear:continue
			occupied[cell]=true
			var h:=rng.randf_range(3.1,7.8)
			var base:=Vector3(p.x,y-.16,p.y)
			var turn:=Basis(Vector3.UP,rng.randf()*TAU)
			var scale_by:=h/box.size.y
			young.append(Transform3D(turn.scaled(Vector3.ONE*scale_by),base-Vector3.UP*box.position.y*scale_by))
			distant.append(Transform3D(turn.scaled(Vector3.ONE*h),base))
			PineForestBase._trunk(trunks,base,h)
			_shade_tree(p,2.35)
	EnvPolyhaven.cells(self,mesh,young,"YoungFir",0,21,14,true)
	EnvPolyhaven.cells(self,EnvPBR.impostor("fir_b",.64,1.,Color(.67,.76,.63)),distant,"YoungFirFar",21,96,14)

# Cache ambient cover at the terrain grid resolution. Use only the trees
# accepted by the placement rules, including young firs outside the trails.
var _cover:=PackedByteArray()

func _shade_tree(p:Vector2,radius:float)->void:
	var c:=p-corner
	var inv:=1.0/(radius*radius)
	for z in range(maxi(0,ceili(c.y-radius)),mini(depth,floori(c.y+radius)+1)):
		for x in range(maxi(0,ceili(c.x-radius)),mini(width,floori(c.x+radius)+1)):
			var weight:=1.0-c.distance_squared_to(Vector2(x,z))*inv
			if weight<=0.:continue
			var i:=z*width+x
			_cover[i]+=int((255-_cover[i])*weight*weight*.86)

func grow() -> void:
	_cover.resize(width*depth)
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
		_shade_tree(p,1.35 if key=="dead" else (clampf(size*.29,2.6,5.2) if key in ["pine","fir"] else 2.6))
		var at := Vector3(p.x,height(p)-.1,p.y)
		groups[key].append(Transform3D(Basis(Vector3.UP,rows[i+4]).scaled(Vector3.ONE*size),at))
		if not key in ["Banana01","Bamboo01"]: PineForestBase._trunk(trunks,at,size if key in ["pine","fir"] else 12.0)
	# Extend the scanned forest into the eastern scenery margin. Reuse
	# existing stands beyond the walkable outline, without adding colliders.
	for key in ["pine","fir"]:
		var margin:=[]
		for tree:Transform3D in groups[key]:
			var pos:=tree.origin
			if pos.x<240. or pos.x>330. or pos.z<195. or pos.z>460.:continue
			var site:=Vector2(pos.x+176.,pos.z)
			if _read(levels,site)>height(site)-.2:continue
			tree.origin=Vector3(site.x,height(site)-.2,site.y)
			margin.append(tree)
		groups[key].append_array(margin)
	_young_firs(rows,trunks)
	var cover:=Image.create_from_data(width,depth,false,Image.FORMAT_R8,_cover)
	soil.set_shader_parameter("canopy",ImageTexture.create_from_image(cover))
	_cover.clear()
	for key in ["pine","fir"]:
		for lod in [0,1,2,3]:
			var mesh := _canopy(key,lod)
			var fitted := []
			var height_scale:=1./mesh.get_aabb().size.y
			for xf:Transform3D in groups[key]:
				var width_scale:=1.28 if key=="fir" else 1.15
				fitted.append(xf.scaled_local(Vector3(width_scale,1.,width_scale)*height_scale))
			EnvPolyhaven.cells(self,mesh,fitted,"PH_"+key+str(lod),[0,12,30,60][lod],[12,30,60,170][lod],24 if lod==3 else 12,lod<=1)
	# The old slot put a 30 cm high fallen branch on an upright trunk
	# collider. Retain the bark and bare limbs of the imported fir instead.
	var snag:=EnvPBR.tree("fir_b","fir",Color(.41,.36,.32)).duplicate() as ArrayMesh
	for surface in range(snag.get_surface_count()-1,-1,-1):
		var bark:=snag.surface_get_material(surface) as BaseMaterial3D
		if bark and bark.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			snag.surface_remove(surface)
	EnvPolyhaven.cells(self,snag,groups.dead,"PH_dead",0,110,24,true)
	for species in ["CecropiaTree01","Banana01","Bamboo01"]:
		for part in Plants._meshes("res://way/"+species+".glb"):
			var mesh:Mesh = part.mesh.duplicate()
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as StandardMaterial3D
				if mat:
					mat=mat.duplicate()
					mat.albedo_color*=Color(.66,.71,.58)
					mat.metallic=0.
					mat.metallic_specular=.16
					mesh.surface_set_material(i,mat)
				if mat and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
					mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold=.42
					mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			var list := []
			for xf:Transform3D in groups[species]: list.append(xf*part.xf)
			EnvPolyhaven.cells(self,mesh,list,species,0,75 if species=="CecropiaTree01" else 45,20)
