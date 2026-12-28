class_name Marsh
extends Node3D

# The flooded marsh south of the school. It reuses the Pine Forest scan, mirrored
# across the park's southern edge so the ground meets exactly, with its low river
# valley flooded. Plan coordinates are metres from GATE: x east, y (Vector2) south.
const GATE := Vector3(-245,0,47.5)
const SCAN_ORIGIN := Vector3(-245,0,147.5)
const WATER := -6.3
const WADE := .65
const BED := WATER-WADE
const DECK := WATER+.7
const GROUP := "marsh_ground"
const PLAY := Rect2(-97,-3,99,194)
const CROP_EAST := 45.0
# Links from the water up to the boards. Only the infected can climb them.
const CLIMB := 2

const TRUCK := Vector2(-85,95)
const CAMP := Vector2(-78,101)
const ROAD := Vector2(-78,116.5)
const HUB := Vector2(-76,140.5)
const MARA_HUT := Vector2(-85.2,141.4)
const DRUM := Vector2(-90,164)
const END := Vector2(-56,180)
# Centre x, centre y, radius
const ISLES := [Vector3(-90,164,6.5),Vector3(-56,181,14)]

const HUT = preload("res://way/JungleHut01.glb")
const JETTY = preload("res://way/Tropical_Jetty01.glb")
const ROCK = preload("res://way/JungleOverhang.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const BARREL = preload("res://assets/cc0/models/barrel_03/barrel_03_1k.gltf")
const Plants := preload("res://scripts/menu/menu_shrubs.gd")

static var opened := false

var world:World
var surfaces:Array[MeshInstance3D] = []
var seal:MeshInstance3D
var drum:Node3D
var markers:Array[LootMarker] = []
var nav_ready := false
var _solid:PackedVector3Array

static func plan(at:Vector3) -> Vector2:
	return Vector2(at.x-GATE.x,at.z-GATE.z)

static func spot(at:Vector2) -> Vector3:
	return GATE+Vector3(at.x,0,at.y)

static func contains(at:Vector3) -> bool:
	return opened and PLAY.has_point(plan(at))

# The park and marsh walking meshes stop just short of their shared edge. Step a path
# that starts in that gap straight across, or it turns back to the nearest link.
static func past_gate(start:Vector3, goal:Vector3) -> Vector3:
	var here := plan(start)
	var ahead := plan(goal).y
	if opened and absf(here.y)<2.2 and absf(ahead)>2.2 and here.x>PLAY.position.x and here.x<PLAY.end.x:
		start.z=GATE.z+2.2*signf(ahead)
	return start

# Stop at the edge of the marsh and slide along it.
static func hold(at:Vector3) -> Vector3:
	at.x=clampf(at.x,GATE.x+PLAY.position.x,GATE.x+PLAY.end.x-.01)
	at.z=clampf(at.z,GATE.z+PLAY.position.y,GATE.z+PLAY.end.y-.01)
	return at

static func area_name(at:Vector3) -> String:
	var p := plan(at)
	if p.distance_to(END)<22: return "The Drowned End"
	if p.distance_to(HUB)<20: return "Stilt Village"
	return "Flooded road" if p.y<112 else "Drowned marsh"

static func roam_points(rng:RandomNumberGenerator) -> Array[Vector3]:
	var out:Array[Vector3] = []
	for i in 7:
		out.append(spot(Vector2(rng.randf_range(-92,-20),rng.randf_range(20,185))))
	return out

func build(host:World) -> void:
	world=host
	name="Marsh"
	add_to_group(WaterQuery.GROUP)
	_ground()
	_flood()
	_causeway()
	_props()
	_grow()
	_navigation()

func depth_at(at:Vector3) -> float:
	if not contains(at): return 0.0
	return clampf(WATER-at.y,0.0,WADE)

func ground_height(at:Vector2, height:float) -> float:
	var y := maxf(height,BED)
	for isle:Vector3 in ISLES:
		var out := at.distance_to(Vector2(isle.x,isle.y))/isle.z
		y=maxf(y,lerpf(BED,WATER+.85,1.0-smoothstep(.62,1.0,out)))
	return y

func _ground() -> void:
	var source := PineForestBase.TERRAIN.surface_get_arrays(0)
	var points:PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var masks:PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
	var index:PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var remap := PackedInt32Array()
	remap.resize(points.size())
	remap.fill(-1)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var tri := PackedInt32Array()
	# Coarse copy of the heights for the unreachable backdrop.
	var coarse := {}
	for i in range(0,index.size(),3):
		if minf(points[index[i]].x,minf(points[index[i+1]].x,points[index[i+2]].x))>CROP_EAST: continue
		for k in 3:
			var from := index[i+k]
			if remap[from]<0:
				remap[from]=v.size()
				var p := points[from]
				var y := ground_height(Vector2(p.x,100-p.z),p.y)
				n.append(normals[from] if is_equal_approx(y,p.y) else Vector3.UP)
				p.y=y
				v.append(p)
				uv.append(masks[from])
				coarse[Vector2i(roundi(p.x/4),roundi(p.z/4))]=y
			tri.append(remap[from])
	var soil := world.pine_soil
	var land := _surface("MarshGround",_mesh(v,n,uv,tri),soil)
	land.transform=Transform3D(Basis.from_scale(Vector3(1,1,-1)),SCAN_ORIGIN)
	surfaces.append(land)
	_solid.resize(tri.size())
	for i in range(0,tri.size(),3):
		for k in 3: _solid[i+k]=land.transform*v[tri[i+2-k]]
	_body(_solid,true)
	_backdrop(coarse,soil)

func _backdrop(heights:Dictionary, soil:Material) -> void:
	# Continue the shoreline past the walkable edge, mirrored once more.
	for south in [true,false]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for a in range(-25 if south else 0,11 if south else 16):
			for b in range(0,16) if south else range(-25,25):
				var quad:Array[Vector3] = []
				for step:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
					var g := Vector2i(a,b)+step
					var key := Vector2i(g.x,-24+g.y) if south else Vector2i(-25+g.x,g.y)
					var y:float = heights.get(key,BED)
					quad.append(Vector3(g.x*4,y-.15,-96-g.y*4) if south else Vector3(-100-g.x*4,y-.15,g.y*4))
				for k in ([0,2,1,0,3,2] if south else [0,1,2,0,2,3]): st.add_vertex(quad[k])
		st.generate_normals()
		var far := _surface("Backdrop",st.commit(),soil)
		far.transform=Transform3D(Basis.from_scale(Vector3(1,1,-1)),SCAN_ORIGIN)

func _flood() -> void:
	var plane := PlaneMesh.new()
	plane.size=Vector2(420,420)
	var water := _surface("Floodwater",plane,EnvNature.water_material(.55))
	water.position=spot(Vector2(-220,300))+Vector3.UP*WATER
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surfaces.append(water)

func _mesh(v:PackedVector3Array,n:PackedVector3Array,uv:PackedVector2Array,tri:PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=tri
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

func _surface(label:String,mesh:Mesh,mat:Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=mat
	add_child(node)
	return node

func _body(faces:PackedVector3Array,ground:=false) -> StaticBody3D:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	return _shape(shape,Transform3D.IDENTITY,ground)

func _shape(shape:Shape3D,at:Transform3D,ground:=false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer=1|(PineForestBase.GROUND if ground else 0)
	body.collision_mask=0
	body.add_to_group(GROUP)
	var col := CollisionShape3D.new()
	col.shape=shape
	col.transform=at
	body.add_child(col)
	add_child(body)
	return body

# Place part of a finished model: keep triangles east of from_x, use a level box for
# the floor so planks do not catch the player, and keep posts, rails and walls solid.
func _timber(scene:PackedScene,at:Transform3D,from_x:float,floor_box:AABB) -> void:
	for part in Plants._meshes(scene.resource_path):
		var mesh:Mesh = part.mesh
		var cut := ArrayMesh.new()
		var solid := PackedVector3Array()
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0,index.size(),3):
				var a:Vector3 = part.xf*points[index[i]]
				var b:Vector3 = part.xf*points[index[i+1]]
				var c:Vector3 = part.xf*points[index[i+2]]
				if minf(a.x,minf(b.x,c.x))<from_x: continue
				keep.append_array(index.slice(i,i+3))
				var high := maxf(a.y,maxf(b.y,c.y))
				if high>floor_box.end.y+.12: solid.append_array(PackedVector3Array([at*a,at*b,at*c]))
			if keep.is_empty(): continue
			arrays[Mesh.ARRAY_INDEX]=keep
			cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			cut.surface_set_material(cut.get_surface_count()-1,mesh.surface_get_material(s))
		var node := MeshInstance3D.new()
		node.mesh=cut
		node.transform=at*part.xf
		node.visibility_range_end=120
		add_child(node)
		if not solid.is_empty(): _body(solid)
	var box := BoxShape3D.new()
	box.size=floor_box.size
	_shape(box,at*Transform3D(Basis.IDENTITY,floor_box.get_center()),true)

# A deck running from one plan point to another. The model's planks run along +x.
func _deck(from:Vector3,to:Vector3,shed:=false) -> void:
	var along := (to-from).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var basis := Basis(along,side.cross(along),side)
	var start := -8.1 if shed else -3.1
	var at := Transform3D(basis,from-along*start+Vector3.UP*.05)
	_timber(JETTY,at,-99.0 if shed else -3.2,AABB(Vector3(-3.1,-.25,-1.6),Vector3(10.75,.2,2.9)))
	if shed:
		var pad := BoxShape3D.new()
		pad.size=Vector3(5.1,.2,5.6)
		_shape(pad,at*Transform3D(Basis.IDENTITY,Vector3(-5.6,-.15,.1)),true)

func _causeway() -> void:
	var deck := Vector3.UP*DECK
	_deck(spot(ROAD)+deck,spot(ROAD+Vector2(0,10.7))+deck)
	_deck(spot(ROAD+Vector2(0,10.7))+deck,spot(Vector2(-76.6,137.7))+deck)
	_deck(spot(Vector2(-76,137.8))+deck,spot(Vector2(-76,153.5))+deck,true)
	# The far section has slumped into the water.
	_deck(spot(Vector2(-76,153.4))+deck,spot(Vector2(-73.6,163.7))+Vector3.UP*(BED-.05))
	for west in [true,false]:
		var yaw := PI/2 if west else -PI/2
		var at := spot(HUB+Vector2(-6.4 if west else 6.4,0))+Vector3.UP*(DECK+.54)
		_timber(HUT,Transform3D(Basis(Vector3.UP,yaw),at),-99,AABB(Vector3(-6.5,-.74,-3.4),Vector3(12.6,.2,7.0)))

func _prop(scene:PackedScene,at:Vector2,y:float,basis:Basis,solid:=true) -> Node3D:
	var node:Node3D = scene.instantiate()
	add_child(node)
	node.transform=Transform3D(basis,spot(at)+Vector3.UP*y)
	for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=110
		if not solid or not mesh.mesh: continue
		var faces := mesh.mesh.get_faces()
		var xf := _local(mesh)
		for i in faces.size(): faces[i]=xf*faces[i]
		_body(faces)
	return node

func _local(node:Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n:Node = node
	while n!=self:
		if n is Node3D: xf=n.transform*xf
		n=n.get_parent()
	return xf

# Height of the reshaped scan, before physics has seen it.
func _height(at:Vector2) -> float:
	var q := spot(at)
	for i in range(0,_solid.size(),3):
		var a := _solid[i]
		if absf(a.x-q.x)>2 or absf(a.z-q.z)>2: continue
		var hit = Geometry3D.ray_intersects_triangle(q+Vector3.UP*50,Vector3.DOWN,a,_solid[i+1],_solid[i+2])
		if hit!=null: return hit.y
	return BED

func _props() -> void:
	var truck := _prop(PICKUP,TRUCK,_height(TRUCK),Basis(Vector3.UP,2.3))
	truck.name="SurveyTruck"
	for at in [Vector2(-81.5,97.5),Vector2(-80.8,98.1),Vector2(-73.6,139.2)]:
		_prop(BARREL,at,DECK if at.y>130 else _height(at),Basis(Vector3.UP,at.x))
	# The Army marked the road in. Drums lead from the park edge to the survey truck.
	for at in [Vector2(-81.2,1),Vector2(-73.4,1.6),Vector2(-82.4,33),Vector2(-75.2,62)]:
		_prop(BARREL,at,_height(at),Basis(Vector3.UP,at.y))
		var lamp := OmniLight3D.new()
		lamp.position=spot(at)+Vector3.UP*(_height(at)+1.5)
		lamp.light_color=Color("ffb45e")
		lamp.omni_range=6
		lamp.light_energy=2.4
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=60
		add_child(lamp)
	var post := MeshInstance3D.new()
	post.name="MarshSign"
	post.mesh=EnvAssets.mesh("survival/signpost")
	post.scale=Vector3.ONE*2.4
	post.position=spot(Vector2(-80,2.2))+Vector3.UP*_height(Vector2(-80,2.2))
	add_child(post)
	var words := Label3D.new()
	words.text="ARMY SURVEY  /  07\nROAD FLOODED AHEAD"
	words.font_size=40
	words.modulate=Color("e9bd75")
	words.rotation.y=PI
	words.position=post.position+Vector3(0,2.5,-.2)
	words.visibility_range_end=30
	add_child(words)
	drum=_prop(BARREL,DRUM,_height(DRUM)+.12,Basis(Vector3.UP,.7)*Basis(Vector3.RIGHT,.35))
	drum.name="SeventhDrum"
	var rock := _prop(ROCK,END+Vector2(2,8.5),_height(END)-.5,Basis(Vector3.UP,PI).scaled(Vector3.ONE*.62))
	rock.name="DrownedStone"
	seal=MeshInstance3D.new()
	seal.name="SevenRings"
	var disc := PlaneMesh.new()
	disc.size=Vector2(6,6)
	seal.mesh=disc
	var mark := ShaderMaterial.new()
	mark.shader=preload("res://way/marsh_seal.gdshader")
	seal.material_override=mark
	seal.position=spot(END+Vector2(-2,-3.5))+Vector3.UP*(_height(END+Vector2(-2,-3.5))+.06)
	add_child(seal)
	for row in [[Vector2(-81,94),.4],[Vector2(-88.5,138.6),1.57],[Vector2(-66.5,142.5),0.],[Vector2(-92,161.5),.8],[Vector2(-49,177),2.1]]:
		var at:Vector2 = row[0]
		_crate(at,DECK if absf(at.y-HUB.y)<8 else _height(at),row[1])

func _crate(at:Vector2,y:float,yaw:float) -> void:
	var m := LootMarker.new()
	m.tier="common"
	m.theme="forest"
	m.position=spot(at)+Vector3.UP*y
	world.add_child(m)
	m.set_theme("forest")
	var prop := LootFlow.gear_crate()
	prop.position=m.position
	prop.rotation.y=yaw
	prop.set_meta("full_scale",1.0)
	world.add_child(prop)
	m.prop=prop
	markers.append(m)

func _clear(at:Vector2) -> bool:
	for row in [[TRUCK,6.5],[CAMP,5.],[HUB,17.],[DRUM,4.],[END,9.]]:
		if at.distance_to(row[0])<row[1]: return false
	var line := [Vector2(-77,-4),CAMP,ROAD,HUB,Vector2(-73.6,164),END]
	for i in range(1,line.size()):
		if Geometry2D.get_closest_point_to_segment(at,line[i-1],line[i]).distance_to(at)<3.4: return false
	return true

func _grow() -> void:
	var groups := {"pine":[],"fir":[],"rock":[],"dead":[],"fern":[],"grass":[],"roots":[],"CecropiaTree01":[],"Banana01":[],"ElephantEar":[],"TropicFern01":[]}
	var trunks := StaticBody3D.new()
	trunks.name="Trunks"
	trunks.collision_mask=0
	trunks.add_to_group(GROUP)
	add_child(trunks)
	var rng := RandomNumberGenerator.new()
	rng.seed=1107
	var file := FileAccess.open(PineForestBase.DIR+"placements.txt",FileAccess.READ)
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size()<6: continue
		var at := Vector2(float(row[1]),100-float(row[3]))
		if at.x>CROP_EAST or not _clear(at): continue
		var key := row[0]
		var y := ground_height(at,float(row[2]))
		var size := float(row[4])
		if key in ["pine","fir"]:
			if y<WATER+.35:
				# Drowned forest: bare trunks, with some broadleaf survivors.
				var pick := rng.randf()
				if pick>.62: continue
				key="dead" if pick<.42 else "CecropiaTree01"
				size=rng.randf_range(.9,1.5) if key=="dead" else rng.randf_range(.6,.95)
				_trunk(trunks,at,y,.24)
			else:
				if size>1.4: _trunk(trunks,at,y,clampf(size*.02,.075,.53))
				y-=.08
		elif y<WATER+.05 or (key=="rock" and size<.28): continue
		groups[key].append(_stand(at,y,float(row[5]),size))
	var solid_rock := EnvPolyhaven.mesh("rock_a",1).create_convex_shape(true,true)
	for xf:Transform3D in groups.rock:
		var col := CollisionShape3D.new()
		col.shape=solid_rock
		col.transform=xf
		trunks.add_child(col)
	# Rim plants gather where the ground meets the waterline and on the islands.
	var arrays := (surfaces[0].mesh as ArrayMesh).surface_get_arrays(0)
	for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var at := Vector2(p.x,100-p.z)
		if at.x>-15 or p.y<BED+.12 or p.y>WATER+1.6 or rng.randf()>.085: continue
		if at.distance_to(END)<6 or at.distance_to(DRUM)<2.5 or at.distance_to(TRUCK)<4: continue
		var tall := rng.randf()
		var kind := "ElephantEar" if tall<.45 else ("TropicFern01" if tall<.95 else "Banana01")
		if kind=="Banana01" and not _clear(at): continue
		groups[kind].append(_stand(at,p.y,rng.randf()*TAU,rng.randf_range(.6,1.1)))
	for species in ["CecropiaTree01","Banana01","ElephantEar","TropicFern01"]:
		for part in Plants._meshes("res://way/"+species+".glb"):
			var instances := []
			for xf:Transform3D in groups[species]: instances.append(xf*part.xf)
			var high:bool = species in ["CecropiaTree01","Banana01"]
			EnvPolyhaven.cells(self,part.mesh,instances,species,0,70 if high else 24,14)
	for key in PineForestBase.MODELS:
		var tree:bool = key in ["pine","fir"]
		for lod in ([1,2,3] if tree else [1]):
			var mesh := EnvPBR.impostor("fir_a" if key=="fir" else "fir_b",.47,1.0) if lod==3 else EnvPolyhaven.mesh(PineForestBase.MODELS[key],lod)
			if mesh==null: continue
			var xforms:Array = groups[key].duplicate()
			if tree:
				for i in xforms.size(): xforms[i].basis=xforms[i].basis.scaled(Vector3.ONE/mesh.get_aabb().size.y)
			var near:float = [0,0,15,34][lod] if tree else 0.
			var far:float = [0,15,34,150][lod] if tree else (90. if key=="dead" else 22.)
			EnvPolyhaven.cells(self,mesh,xforms,"Marsh_"+key+str(lod),near,far,14)
	_float_plants(rng)

func _stand(at:Vector2,y:float,yaw:float,size:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),spot(at)+Vector3.UP*y)

func _trunk(body:StaticBody3D,at:Vector2,y:float,radius:float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius=radius
	shape.height=4
	var col := CollisionShape3D.new()
	col.shape=shape
	col.position=spot(at)+Vector3.UP*(y+1.7)
	body.add_child(col)

func _float_plants(rng:RandomNumberGenerator) -> void:
	# The lily pads from the first swamp.
	for row in [["nature/lily_large",1.4,190],["nature/lily_small",.8,150]]:
		var source := EnvAssets.mesh(row[0])
		if source==null: continue
		# The supplied leaves are fully metallic, which turns black on this water.
		var mesh:Mesh = source.duplicate()
		for i in mesh.get_surface_count():
			var leaf := mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			leaf.metallic=0
			leaf.albedo_color=Color(.78,.66,.62) if leaf.resource_name=="colorRed" else Color(.27,.40,.13).lerp(Color(.19,.31,.11),float(i%2))
			mesh.surface_set_material(i,leaf)
		var scale:float = row[1]/maxf(mesh.get_aabb().size.x,.01)
		var list := []
		for i in int(row[2]):
			var at := Vector2(rng.randf_range(-100,-40),rng.randf_range(126,198))
			if not _clear(at): continue
			var dry := false
			for isle:Vector3 in ISLES: dry=dry or at.distance_to(Vector2(isle.x,isle.y))<isle.z*.95
			if not dry: list.append(_stand(at,WATER+.015,rng.randf()*TAU,scale*rng.randf_range(.7,1.2)))
		EnvPolyhaven.cells(self,mesh,list,"Lily",0,45,16)

func _navigation() -> void:
	var region := NavigationRegion3D.new()
	region.name="MarshNav"
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type=NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode=NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name=GROUP
	nav.cell_size=.3
	nav.cell_height=.25
	nav.agent_radius=.6
	nav.agent_height=1.75
	nav.agent_max_climb=.5
	nav.agent_max_slope=50
	nav.filter_baking_aabb=AABB(spot(Vector2(PLAY.position.x,0))+Vector3.UP*-10,Vector3(PLAY.size.x,24,PLAY.end.y))
	region.navigation_mesh=nav
	add_child(region)
	# The park and the marsh are separate meshes. Join them along the shared edge.
	for x in range(-94,2,4):
		var link := NavigationLink3D.new()
		link.start_position=spot(Vector2(x,-1.5))
		link.end_position=spot(Vector2(x,1.5))
		region.add_child(link)
	for y in range(121,153,4):
		if y>134 and y<147: continue
		var x := lerpf(-78,-76.6,clampf((y-127.2)/10.5,0,1)) if y<138 else -76.0
		for side in [-1,1]:
			var climb := NavigationLink3D.new()
			climb.navigation_layers=CLIMB
			climb.start_position=spot(Vector2(x+side*2.9,y))+Vector3.UP*BED
			climb.end_position=spot(Vector2(x+side*.5,y))+Vector3.UP*DECK
			region.add_child(climb)
	region.bake_finished.connect(func():
		nav_ready=true
		print("marsh: %d walkable polygons" % nav.get_polygon_count()),CONNECT_ONE_SHOT)
	region.bake_navigation_mesh.call_deferred(true)
