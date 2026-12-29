class_name WestValley
extends Node3D

# The two clothing stores: the tree people's clan under the Mother Tree (Dendro) and the
# Gate House (Shaar). Coordinates are map points, as in way/layout.json.
const CLAN := Vector2(94,218)
const GATE := Vector2(58,74)
const HUT := Vector2(98.5,206.5)
const MOTHER_TREE := Vector2(84.5,225)
const FIRE := Vector2(98,221)
const HOUSE := Vector2(52,69)
const STORES := {
	"clan": {"title": "Tree People", "sign": "TREE PEOPLE   /   CLOTHES", "prompt": "Browse clothes", "at": Vector2(96.5,212.2), "stand": Vector2(95.2,214.2), "face": Vector2(98,221),
		"look": {"body": 1, "tone": 3, "hair_color": 1, "wear": {"hair": "long", "top": "mail", "bottom": "canvas", "shoes": "boots"}, "dye": {"top": 7}}},
	# Brandonn will name whose house this is. Put the name in "title" and "sign".
	"gate": {"title": "Gate House", "sign": "GATE HOUSE   /   CLOTHES", "prompt": "Browse clothes", "at": Vector2(53.2,76.6), "stand": Vector2(54.6,78.4), "face": Vector2(56,86),
		"look": {"body": 0, "tone": 1, "hair_color": 5, "wear": {"hair": "slick", "beard": "beard", "top": "blazer", "bottom": "jeans", "shoes": "black_shoes"}}},
}
const Plants := preload("res://scripts/menu/menu_shrubs.gd")

var world:World
var keepers := {}
var _tick := 0.0

static func plan(at:Vector3) -> Vector2:
	return Land.plan(at)

static func spot(at:Vector2, height:=0.0) -> Vector3:
	return PineForestBase.MAP_OFFSET+Vector3(at.x,height,at.y)

static func store_near(at:Vector3) -> String:
	var p := plan(at)
	for id in STORES:
		if p.distance_to(STORES[id].at)<3.2: return id
	return ""

func build(host:World) -> void:
	world=host
	name="WestValley"
	_clan()
	await _gate_house()

func _at(p:Vector2) -> Vector3:
	return Vector3(p.x,Land.height(p),p.y)

func _shape(shape:Shape3D, at:Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_mask=0
	body.add_to_group(World.NAV_GROUP)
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
	for t:Vector4 in [Vector4(108,212,2.1,.95),Vector4(106,230,4.0,.85),Vector4(98,235,.3,1.0),Vector4(77,216,5.1,.9),Vector4(88,203,1.2,.8)]:
		_great_tree(Vector2(t.x,t.y),t.z,t.w)
	_model("res://way/clan/thatched_shack.glb",HUT,HUT_YAW,1.25)
	_model("res://way/frontier/campfire-ring.glb",FIRE,0,1,false)
	_lamp(FIRE,1.0,11,1.6)
	_lamp(STORES.clan.at+Vector2(.8,-1),2.5,8,1.3)
	_keeper("clan")

const HUT_YAW := 0.0

func _gate_house() -> void:
	var house := Building.new()
	house.plan=BuildingPlans.PLANS["cottage"]
	house.position=_at(HOUSE)
	add_child(house)
	await house.build()
	SetPiece.age_cabin(house)
	for body in house.find_children("*","StaticBody3D",true,false):
		body.add_to_group(World.NAV_GROUP)
	# The house is hundreds of separate parts. Far away, draw only what shows its outline.
	for part:GeometryInstance3D in house.find_children("*","GeometryInstance3D",true,false):
		var size := part.get_aabb().size*part.global_transform.basis.get_scale()
		part.visibility_range_end=170 if size[size.max_axis_index()]>1.8 else 45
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
