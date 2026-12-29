class_name Marsh
extends Node3D
# The swamp's finished places and what the story after the school uses: the drain mouth
# below the school, the survey truck, Kfar the stilt village, the drum island and the
# Drowned End. Coordinates are map points, as in way/layout.json. The water lies at height 0.

const DECK := 1.0                      # boards and islands stand this far above the water
const BED := -.62
const OUTFALL := Vector2(25.5,406.6)   # where the drain lets people out, waist deep
const MOUTH := Vector2(31.5,406.4)
const TRUCK := Vector2(-15,429)
const CAMP := Vector2(-20,427)
const HUB := Vector2(-46,336)
const MARA_HUT := Vector2(-68.2,336)
const EAST_HUT := Vector2(-23.8,336)
const DRUM := Vector2(-102,296)
const END := Vector2(-80,395)

const HUT = preload("res://way/JungleHut01.glb")
const JETTY = preload("res://way/Tropical_Jetty01.glb")
const ROCK = preload("res://way/JungleOverhang.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const BARREL = preload("res://assets/cc0/models/barrel_03/barrel_03_1k.gltf")
const Plants := preload("res://scripts/menu/menu_shrubs.gd")
# Kept free of scattered trees: map x, z, radius
const CLEAR := [Vector3(31,406,7),Vector3(24,407,6),Vector3(-15,428,8),Vector3(-46,336,17),Vector3(-67,336,10),Vector3(-25,336,10),Vector3(-46,318,9),Vector3(-102,296,5),Vector3(-80,395,9),Vector3(-78,403.5,8)]

var world:World
var seal:MeshInstance3D
var drum:Node3D

static func plan(at:Vector3) -> Vector2:
	return Land.plan(at)

# A story point in the world. Ask World.on_terrain for its height.
static func spot(at:Vector2) -> Vector3:
	return PineForestBase.MAP_OFFSET+Vector3(at.x,DECK,at.y)

static func contains(at:Vector3) -> bool:
	return Land.swamp(plan(at))>.5

func build(host:World) -> void:
	world=host
	name="Marsh"
	_drain_mouth()
	_village()
	_props()
	_plants()

func _drain_mouth() -> void:
	var at := Transform3D(Basis(Vector3.UP,-PI/2),Vector3(MOUTH.x,-1.02,MOUTH.y))
	SchoolDrain.vault(self,at)
	var dark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=Vector2(3.9,3.6)
	dark.mesh=quad
	var black := StandardMaterial3D.new()
	black.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color=Color("0a0f0d")
	dark.material_override=black
	dark.position=Vector3(MOUTH.x+.4,.7,MOUTH.y)
	dark.rotation.y=-PI/2
	add_child(dark)
	for side in [-1.0,1.0]:
		var z:float = MOUTH.y+side*1.72
		_block(Vector3(MOUTH.x-2,-1.4,z-.32),Vector3(MOUTH.x+2,2.5,z+.32))
	_block(Vector3(MOUTH.x+.4,-1.4,MOUTH.y-2),Vector3(MOUTH.x+2,2.5,MOUTH.y+2))
	_lamp(Vector3(MOUTH.x-2.3,2.0,MOUTH.y),7,2.0,Color("b9d8ae"))

func _block(low:Vector3, high:Vector3) -> void:
	var box := BoxShape3D.new()
	box.size=high-low
	_shape(box,Transform3D(Basis.IDENTITY,(low+high)*.5))

func _lamp(at:Vector3, reach:float, energy:float, tint:=Color("ffb45e")) -> void:
	var lamp := OmniLight3D.new()
	lamp.position=at
	lamp.light_color=tint
	lamp.omni_range=reach
	lamp.light_energy=energy
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=60
	lamp.distance_fade_length=15
	add_child(lamp)

func _at(p:Vector2, y:float) -> Vector3:
	return Vector3(p.x,y,p.y)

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
	body.add_to_group(World.NAV_GROUP)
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

# A deck running from one point to another. The model's planks run along +x.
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

func _village() -> void:
	# Boards from the island out to a hut on either side, and a roofed landing to the north.
	_deck(_at(HUB+Vector2(-8.4,0),DECK),_at(HUB+Vector2(-19.15,0),DECK))
	_deck(_at(HUB+Vector2(8.4,0),DECK),_at(HUB+Vector2(19.15,0),DECK))
	_deck(_at(HUB+Vector2(0,-8.6),DECK),_at(HUB+Vector2(0,-24.35),DECK),true)
	for west in [true,false]:
		var hut:Vector2 = MARA_HUT if west else EAST_HUT
		_timber(HUT,Transform3D(Basis(Vector3.UP,PI/2 if west else -PI/2),_at(hut,DECK+.54)),-99,AABB(Vector3(-6.5,-.74,-3.4),Vector3(12.6,.2,7.0)))
		_lamp(_at(hut,DECK+2.3),7,1.5)
	_solid_model("res://way/frontier/campfire-ring.glb",HUB,DECK,0,1.3,false)
	_lamp(_at(HUB,DECK+.8),9,2.2,Color("ff7d32"))
	_boat(HUB+Vector2(3.4,-20),.2)
	_boat(HUB+Vector2(12.5,3.6),1.9)

func _boat(at:Vector2, yaw:float) -> void:
	var boat := _solid_model("res://assets/env/models/pirate/boat-row-small.glb",at,-.12,yaw,1.1,true)
	weather(boat,Color(.42,.36,.30))

# Tone a bright model down to match the scanned ones around it.
static func weather(node:Node3D, tint:Color) -> void:
	for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as BaseMaterial3D
			if not mat: continue
			mat=mat.duplicate()
			mat.albedo_color*=tint
			mat.roughness=.95
			mat.metallic=0
			mesh.set_surface_override_material(i,mat)

# A finished model set down whole, solid as it looks.
func _solid_model(path:String, at:Vector2, y:float, yaw:float, size:float, solid:=true) -> Node3D:
	return _prop(load(path),at,y,Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),solid)

func _prop(scene:PackedScene,at:Vector2,y:float,basis:Basis,solid:=true) -> Node3D:
	var node:Node3D = scene.instantiate()
	add_child(node)
	node.transform=Transform3D(basis,_at(at,y))
	for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=110
		if not solid or not mesh.mesh: continue
		_body(_local(mesh)*mesh.mesh.get_faces())
	return node

func _local(node:Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n:Node = node
	while n!=self:
		if n is Node3D: xf=n.transform*xf
		n=n.get_parent()
	return xf

func _props() -> void:
	_prop(PICKUP,TRUCK,Land.height(TRUCK),Basis(Vector3.UP,2.3)).name="SurveyTruck"
	for at in [Vector2(-18.4,431.2),Vector2(-19.1,430.4),Vector2(-42.6,340.2),Vector2(-9.5,424.6)]:
		_prop(BARREL,at,Land.height(at),Basis(Vector3.UP,at.x))
		_lamp(_at(at,Land.height(at)+1.5),6,1.6)
	drum=_prop(BARREL,DRUM,Land.height(DRUM)+.12,Basis(Vector3.UP,.7)*Basis(Vector3.RIGHT,.35))
	drum.name="SeventhDrum"
	_prop(ROCK,END+Vector2(2,8.5),.4,Basis(Vector3.UP,PI).scaled(Vector3.ONE*.62)).name="DrownedStone"
	seal=rings(self,_at(END+Vector2(-2,-3.5),Land.height(END+Vector2(-2,-3.5))+.06),6)
	for row in [[Vector2(-11,431),.4],[Vector2(-71,334.4),1.57],[Vector2(-21.4,337.6),0.],[Vector2(-103,299.4),.8],[Vector2(-73.6,391),2.1]]:
		var deck:bool = absf(row[0].y-HUB.y)<8.0
		world.set_down_crate(_at(row[0],DECK if deck else Land.height(row[0])),row[1])

# The mark of seven rings, painted on the ground.
static func rings(parent:Node3D, at:Vector3, across:float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name="SevenRings"
	var disc := PlaneMesh.new()
	disc.size=Vector2(across,across)
	node.mesh=disc
	var mark := ShaderMaterial.new()
	mark.shader=preload("res://way/marsh_seal.gdshader")
	node.material_override=mark
	node.position=at
	parent.add_child(node)
	return node

static func cleared(p:Vector2) -> bool:
	for c in CLEAR:
		if p.distance_to(Vector2(c.x,c.y))<c.z: return true
	return false

func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=1107
	var groups := {"ElephantEar":[],"TropicFern01":[]}
	var lilies := [[],[]]
	for i in 9000:
		var p := Vector2(rng.randf_range(-124,24),rng.randf_range(256,452))
		if Land.swamp(p)<.6 or cleared(p): continue
		var y := Land.height(p)
		if y>-.25 and y<.75: groups["ElephantEar" if rng.randf()<.5 else "TropicFern01"].append(_stand(p,y,rng.randf()*TAU,rng.randf_range(.6,1.1)))
		elif y<-.4 and y>-1.2 and rng.randf()<.09: lilies[i%2].append(p)
	for species in groups:
		for part in Plants._meshes("res://way/"+species+".glb"):
			var list := []
			for xf:Transform3D in groups[species]: list.append(xf*part.xf)
			EnvPolyhaven.cells(self,part.mesh,list,species,0,26,16)
	# The lily pads from the first swamp. The supplied leaves are fully metallic,
	# which turns black on this water.
	for k in 2:
		var source := EnvAssets.mesh(["nature/lily_large","nature/lily_small"][k])
		if source==null: continue
		var mesh:Mesh = source.duplicate()
		for i in mesh.get_surface_count():
			var leaf := mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			leaf.metallic=0
			leaf.albedo_color=Color(.78,.66,.62) if leaf.resource_name=="colorRed" else Color(.27,.40,.13).lerp(Color(.19,.31,.11),float(i%2))
			mesh.surface_set_material(i,leaf)
		var size:float = [1.4,.8][k]/maxf(mesh.get_aabb().size.x,.01)
		var list := []
		for p in lilies[k]:
			for n in 3: list.append(_stand(p+Vector2(rng.randf_range(-2,2),rng.randf_range(-2,2)),.03,rng.randf()*TAU,size*rng.randf_range(.7,1.2)))
		EnvPolyhaven.cells(self,mesh,list,"Lily",0,40,20)

func _stand(at:Vector2,y:float,yaw:float,size:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),_at(at,y))
