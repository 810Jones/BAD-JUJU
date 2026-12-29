class_name Marsh
extends SetPiece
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
const ROCK = preload("res://way/JungleOverhang.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const BARREL = preload("res://assets/cc0/models/barrel_03/barrel_03_1k.gltf")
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
	weather(boat,Color(.34,.46,.52))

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
