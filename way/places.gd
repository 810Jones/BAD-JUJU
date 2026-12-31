class_name Places
extends SetPiece
# Everything that stands at the named places outside the swamp: the temple, the ranger
# station, the parking lot, the ruins, the meadow, the boathouse, the logging camp, the
# campsites, both crossings and the benches. Then the rocks, undergrowth and falls spray
# between them. Models are finished CC0 pieces, listed in way/SOURCES.md.
# After moving anything solid here, run tools/map/bake.gd again.

const NOTICE_BOARD:=preload("res://way/frontier/park-notice-board.glb")
const OUTHOUSE:=preload("res://way/frontier/outhouse.glb")
const BOATHOUSE_MODEL:=preload("res://way/frontier/boathouse.glb")
const PICKUP = preload("res://way/frontier/wrecked-pickup.glb")
const CAB = preload("res://way/frontier/burnt-truck-cab.glb")
const BARREL = preload("res://assets/cc0/models/barrel_03/barrel_03_1k.gltf")
const WORKBENCH = preload("res://way/frontier/salvage-workbench.glb")
const URBAN := "res://assets/env/models/urban/"
const Pack := preload("res://scripts/env/td3_dressing.gd")
const Farangi := preload("res://way/farangi.gd")

const TEMPLE := Vector2(58,276)
const RANGERS := Vector2(268.3,295.5)
const LOT := Vector2(387,308)
const RUINS := Vector2(182,340)
const MEADOW := Vector2(242,388)
const BOATHOUSE := Vector2(318,392)
const LOGGING := Vector2(140,406)
const SITE_1 := Vector2(262,352)
const SITE_2 := Vector2(200,434)
const BRIDGE := [Vector2(240.2,258.6),Vector2(255.0,247.2)]
const LOG := [Vector2(132.2,256.6),Vector2(149.6,245.7)]
# Kept free of scattered trees, rocks and plants: map x, z, radius
const CLEAR := [Vector3(58,276,12),Vector3(268.3,295.5,7),Vector3(278,298,8),Vector3(387,308,14),Vector3(182,340,12),Vector3(318,392,8),Vector3(317,396,10),Vector3(140,406,11),Vector3(262,352,7),Vector3(200,434,7),Vector3(248,253,10),Vector3(141,251,10)]

var world:World
var _smoke:Array[Sprite3D] = []
var _time := 0.0

static func cleared(p:Vector2) -> bool:
	for c in CLEAR:
		if p.distance_to(Vector2(c.x,c.y))<c.z: return true
	return false

func build(host:World) -> void:
	world=host
	name="Places"
	_temple()
	await _ranger_station()
	_parking_lot()
	_ruins()
	_boathouse()
	_logging_camp()
	_campsite(SITE_1,[Vector2(-6.3,-5.2),.95],Vector2(-2.6,-5.6),[Vector2(-.6,-6.6),Vector2(-1.2,-4.1),Vector2(-4,-7)],Vector2(1.6,6.2),Vector2(-7.6,-2.0))
	_campsite(SITE_2,[Vector2(-3.4,-5.4),.35],Vector2(1.2,-4.4),[Vector2(2.9,-5.4),Vector2(2.6,-3.0),Vector2(0,-6)],Vector2(-2.4,4.6),Vector2(-5.6,-3.9))
	_tent(SITE_2+Vector2(3.6,5.0),3.5,Color("5d6a4b"))
	_bridge()
	_fallen_log()
	_benches()
	_grow()
	_spray()
	# Both doors face the clearing. Keep the first aid kit to the side
	# of the entrance and outside the path through the campsite.
	_camp_facilities(Vector2(266,356),-2.35,Vector2(266.4,354.2))
	_camp_facilities(Vector2(194,436),1.90,Vector2(195.1,437.4))

func _camp_facilities(p:Vector2,yaw:float,kit:Vector2)->void:
	var shelter:=_prop(OUTHOUSE,p,Land.height(p)-.04,Basis(Vector3.UP,yaw))
	shelter.add_to_group("park_outhouses")
	SetPiece.weather(shelter,Color(.69,.68,.59))
	world.set_down_crate(_ground(kit),yaw).cache_name="Camp first aid"

func _ground(p:Vector2, up:=0.0) -> Vector3:
	return _at(p,Land.height(p)+up)

# One finished mesh from the scanned models, solid by a simple outer shape.
func _piece(mesh:Mesh, at:Vector3, basis:Basis, solid:=true, seen:=80.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(basis,at)
	node.visibility_range_end=seen
	add_child(node)
	if solid: _shape(_hull(mesh),node.transform)
	return node

static var _hulls := {}
static func _hull(mesh:Mesh) -> Shape3D:
	if not _hulls.has(mesh): _hulls[mesh]=mesh.create_convex_shape(true,true)
	return _hulls[mesh]

func _scan(id:String, p:Vector2, yaw:float, size:=1.0, solid:=true, up:=0.0) -> MeshInstance3D:
	return _piece(EnvPBR.model(id),_ground(p,up),Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),solid,60)

func _urban(id:String, p:Vector2, yaw:float, size:float, solid:=true, up:=0.0) -> Node3D:
	var prop:=_solid_model(URBAN+id+".glb",p,Land.height(p)+up,yaw,size,solid)
	if id=="detail-bench":
		for part:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var original:=part.get_active_material(i) as StandardMaterial3D
				if original and original.resource_name=="metal":
					var finish:=original.duplicate() as StandardMaterial3D
					finish.albedo_color=Color("565d59")
					part.set_surface_override_material(i,finish)
	return prop

func _crate(p:Vector2, yaw:float, tier:="common", up:=0.0) -> void:
	world.set_down_crate(_ground(p,up),yaw,tier)

# --- buildings ------------------------------------------------------------------

# A finished house plan on a stone footing, so it sits level where the ground falls away.
const FLOOR := .2

func _house(p:Vector2, yaw:float, floor:float) -> Building:
	var house := Building.new()
	house.plan=EnvPlans.plan("shack")
	house.position=_at(p,floor)
	house.rotation.y=yaw
	add_child(house)
	await house.build()
	await house.bake_meshes()
	age_cabin(house)
	for part in house.find_children("*","GeometryInstance3D",true,false):
		part.visibility_range_end=110
	# The doorways are narrower than the paths' grid, so join the rooms by hand.
	for way in [[Vector3(-1.8,0,4.4),Vector3(-1.8,FLOOR,1.7)],[Vector3(5.4,0,1.5),Vector3(2.7,FLOOR,1.5)],[Vector3(-.4,FLOOR,1.2),Vector3(2.3,FLOOR,1.2)]]:
		var link := NavigationLink3D.new()
		link.start_position=way[0]
		link.end_position=way[1]
		house.add_child(link)
	for body in house.find_children("*","StaticBody3D",true,false): body.add_to_group(World.NAV_GROUP)
	var footing := BoxMesh.new()
	footing.size=Vector3(8.3,2.6,6.3)
	var stone := MeshInstance3D.new()
	stone.mesh=footing
	stone.material_override=_stone(Vector3(3,1.2,1))
	stone.transform=Transform3D(Basis(Vector3.UP,yaw),_at(p,floor-1.27))
	add_child(stone)
	var solid := BoxShape3D.new()
	solid.size=footing.size
	_shape(solid,stone.transform,true)
	_lamp(_at(p,floor)+Basis(Vector3.UP,yaw)*Vector3(-1.2,2.1,0),8,1.5)
	return house

static var _stones := {}
func _stone(repeat:Vector3) -> StandardMaterial3D:
	if _stones.has(repeat): return _stones[repeat]
	var mat := TempleKit.mat("mossy_rock",.54,Color(.81,.77,.7)).duplicate() as StandardMaterial3D
	mat.uv1_scale=repeat
	_stones[repeat]=mat
	return mat

func _ranger_station() -> void:
	# The front door looks east over the camp where chapters 5 to 7 happen.
	var floor := Land.height(Vector2(271.5,296))
	await _house(RANGERS,PI/2,floor)
	_sign(Vector2(272.4,290.4),1.1,"RANGER STATION")
	_urban("detail-bench",Vector2(272.3,300.4),-PI/2,2.4)
	_prop(BARREL,Vector2(272.3,291.9),Land.height(Vector2(272.3,291.9)),Basis())
	_scan("metal_jerrycan_green",Vector2(273.0,292.5),.4)
	_crate(Vector2(267.2,294.2),.2,"common",maxf(0,floor+.12-Land.height(Vector2(267.2,294.2))))

func _sign(p:Vector2, yaw:float, words:String) -> void:
	var turn := Basis(Vector3.UP,yaw)
	var board:=_prop(NOTICE_BOARD,p,Land.height(p)-.03,turn)
	board.add_to_group("park_notice_boards")
	var label := Label3D.new()
	label.text=words
	label.font_size=52
	label.pixel_size=.0042
	label.modulate=Color("efe3c2")
	label.outline_modulate=Color("1c140c")
	label.transform=Transform3D(turn,_ground(p)+turn*Vector3(0,1.85,.16))
	label.visibility_range_end=30
	add_child(label)

func _temple() -> void:
	var ruin:=_prop(load("res://way/frontier/temple-colonnade.glb"),TEMPLE,Land.height(TEMPLE)-.1,Basis().scaled(Vector3.ONE*.6),false)
	# Keep each scan intact. Splitting triangles changes swept capsule contacts.
	for mesh:MeshInstance3D in ruin.find_children("*","MeshInstance3D",true,false):
		_body(_local(mesh)*mesh.mesh.get_faces()).add_to_group("temple_collision")
	ruin.add_to_group("temple_colonnade")
	SetPiece.weather(ruin,Color(.45,.47,.42))
	_crate(TEMPLE+Vector2(-5.4,5.6),.3,"rare",.06)
	_crate(TEMPLE+Vector2(6.2,-3.0),1.9,"common",.06)

func _parking_lot() -> void:
	var tar:=ShaderMaterial.new()
	tar.shader=preload("res://way/asphalt.gdshader")
	tar.set_shader_parameter("pavement",preload("res://assets/cc0/materials/asphalt_02/diff.jpg"))
	tar.set_shader_parameter("detail",preload("res://assets/cc0/materials/asphalt_02/nor_gl.jpg"))
	tar.set_shader_parameter("leaves",load(EnvPolyhaven.TEX+"terrain_forest_leaves_04_diff.jpg"))
	tar.set_shader_parameter("gravel",load(EnvPolyhaven.TEX+"terrain_rocky_trail_diff.jpg"))
	var plane := PlaneMesh.new()
	plane.size=Vector2(23,15)
	var lot := _surface("Asphalt",plane,tar)
	lot.position=_ground(LOT,.05)
	var white := StandardMaterial3D.new()
	white.albedo_color=Color(.44,.42,.35)
	white.roughness=1
	var bay := PlaneMesh.new()
	bay.size=Vector2(.11,4.25)
	for i in 8:
		var stripe := _surface("Bay",bay,white)
		stripe.position=_ground(LOT+Vector2(-9.6+i*2.9,4.05),.065)
		stripe.visibility_range_end=60
	_prop(PICKUP,LOT+Vector2(-2.3,4.6),Land.height(LOT),Basis(Vector3.UP,.06))
	_prop(preload("res://way/frontier/wrecked-sedan.glb"),LOT+Vector2(6.65,4.15),Land.height(LOT)+.05,Basis(Vector3.UP,PI-.16))
	_prop(CAB,LOT+Vector2(7.2,-4.4),Land.height(LOT),Basis(Vector3.UP,2.2))
	for i in 5: _urban("detail-barrier-strong-damaged",LOT+Vector2(12.4,-6+i*3.0),PI/2+[.06,-.1,.0,.14,-.05][i],2.3)
	_urban("detail-dumpster-closed",LOT+Vector2(2.4,-6.6),0,2.4)
	_prop(BARREL,LOT+Vector2(-.2,-6.7),Land.height(LOT),Basis())
	_prop(BARREL,LOT+Vector2(-1.0,-6.5),Land.height(LOT),Basis(Vector3.UP,1))
	_sign(Vector2(376.4,300.6),PI/2+.3,"ROAD'S END")
	_crate(LOT+Vector2(4.3,-6.3),.2)
	_crate(LOT+Vector2(3.6,5.6),1.4)

func _ruins() -> void:
	var skins := {}
	# Broken walls around an open court. The salvage in the middle stays easy to reach.
	for row in [["ruin_wall","montaigle_ruins_01",Vector2(0,-10.6),.0,.62,-2.2],["ruin_wall","montaigle_ruins_01",Vector2(-11.4,3.4),PI/2+.15,.42,-1.6],["ruin_wall","montaigle_ruins_01",Vector2(11.2,3.0),-PI/2+.2,.36,-1.5]]:
		var mesh:Mesh = Plants._meshes("res://way/places/%s.glb" % row[0])[0].mesh
		if not skins.has(row[1]):
			var mat := StandardMaterial3D.new()
			mat.albedo_texture=load("res://assets/env/pine_forest/%s_diff.jpg" % row[1])
			mat.roughness=.95
			mat.albedo_color=Color(.7,.68,.61)
			skins[row[1]]=mat
		var box := mesh.get_aabb()
		var turn := Basis(Vector3.UP,row[3]).scaled(Vector3.ONE*row[4])
		var foot := Vector3(box.get_center().x,box.position.y,box.get_center().z)
		var node := MeshInstance3D.new()
		node.mesh=mesh
		node.material_override=skins[row[1]]
		node.transform=Transform3D(turn,_at(RUINS+row[2],Land.height(RUINS)+row[5])-turn*foot)
		node.visibility_range_end=100
		add_child(node)
		_body(node.transform*mesh.get_faces())
	for row in [[Vector2(-5.6,-3.4),.4,1.3],[Vector2(5.4,-5.0),2.0,1.7],[Vector2(6.0,7.6),4.4,1.2],[Vector2(-4.6,8.4),1.1,1.5]]:
		_piece(EnvPolyhaven.mesh("rock_b",1),_ground(RUINS+row[0],-.12),Basis(Vector3.UP,row[1]).scaled(Vector3.ONE*row[2]))
	_crate(RUINS+Vector2(-5.0,-5.2),.8,"rare")

func _boathouse() -> void:
	# The lake cabin, and the roofed jetty with its boats in front of it.
	var building:=_prop(BOATHOUSE_MODEL,BOATHOUSE,10.0,Basis(Vector3.UP,-PI/2),true)
	building.add_to_group("park_boathouse")
	_deck(_at(Vector2(309.0,396.0),11.05),_at(Vector2(324.75,396.0),11.05),false)
	_deck(_at(Vector2(319.4,396.0),11.05),_at(Vector2(335.1,396.0),11.05),true)
	for row in [[Vector2(316.6,392.3),1.3],[Vector2(326.4,392.0),1.9],[Vector2(312.9,400.4),.5]]:
		var level := maxf(10.0,Land.height(row[0]))
		weather(_solid_model("res://assets/env/models/pirate/boat-row-small.glb",row[0],level-.12,row[1],1.1),Color(.34,.46,.52))
	_sign(Vector2(302.8,398.4),PI/2,"MIRROR LAKE")
	_prop(BARREL,Vector2(301.6,388.6),Land.height(Vector2(301.6,388.6)),Basis())
	_urban("pallet",Vector2(301.4,396.6),.3,1.2)
	world.set_down_crate(_ground(Vector2(301.4,396.6),.18),.4).cache_name="Mirror Lake"

func _logging_camp() -> void:
	# The 3TD wind pump marks the work yard from the school trail.
	var mill:=Pack._bake("windmill")
	var base_at:=_ground(LOGGING+Vector2(-5.2,-3.4),-.12)
	var frame:=Pack._xf_at(mill,base_at,Pack._fit(mill,13.),1.25)
	frame.origin.y+=base_at.y
	var tower:=_piece(mill.mesh,frame.origin,frame.basis,true,230)
	tower.add_to_group("logging_windmill")
	var rotor:=_piece(mill.blades,frame.origin,frame.basis,false,230)
	var wagon:=Pack._bake("old_wagon")
	var yard:=_ground(LOGGING+Vector2(-7.2,-.3),-.05)
	var cart:=Pack._xf_at(wagon,yard,Pack._fit(wagon,1.85),1.2)
	cart.origin.y+=yard.y
	var wagon_body:=_piece(wagon.mesh,cart.origin,cart.basis,true,95)
	for part:MeshInstance3D in [tower,rotor,wagon_body]:
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
			mat.albedo_color=Color(.45,.35,.26) if part==wagon_body else Color(.49,.42,.35)
			part.set_surface_override_material(i,mat)
	# Felled trunks stacked beside the cutting ground.
	var trunk := EnvPolyhaven.mesh("dead_tree",1)
	for pile in [[Vector2(6.8,-3.2),PI/2+.12],[Vector2(6.6,5.4),PI/2-.16]]:
		var turn := Basis(Vector3.UP,pile[1])
		var base := _ground(LOGGING+pile[0])
		for i in 6:
			var row := Vector3(0,.05 if i<3 else .62 if i<5 else 1.18,[-.74,0.,.74,-.37,.37,0.][i])
			var node := _piece(trunk,base+turn*row,turn*Basis(Vector3.RIGHT,i*1.3)*Basis.from_scale(Vector3(1.75,2.1,2.1)),false,90)
			node.position-=node.basis*Vector3(0,.153,0)-Vector3.UP*.32
		var bulk := BoxShape3D.new()
		bulk.size=Vector3(5.6,1.5,2.2)
		_shape(bulk,Transform3D(turn,base+Vector3.UP*.75))
	for row in [[Vector2(.6,6.8),.95],[Vector2(-4.6,6.6),1.1],[Vector2(-8.2,3.2),.85],[Vector2(2.6,-7.6),1.05],[Vector2(-1.8,8.8),.8]]:
		_scan("tree_stump_01",LOGGING+row[0],row[1]*7,row[1])
	_prop(WORKBENCH,LOGGING+Vector2(-1.0,-5.6),Land.height(LOGGING),Basis())
	_prop(PICKUP,LOGGING+Vector2(1.6,3.2),Land.height(LOGGING),Basis(Vector3.UP,1.9))
	_urban("pallet",LOGGING+Vector2(2.6,-3.8),.2,1.5)
	for i in 3: _urban("planks",LOGGING+Vector2(2.6,-3.8),.2+i*.12,1.5,false,.22+i*.14)
	_prop(BARREL,LOGGING+Vector2(.6,-5.4),Land.height(LOGGING),Basis())
	_prop(load("res://way/frontier/campfire-ring.glb"),LOGGING+Vector2(-2.8,1.8),Land.height(LOGGING)+.1,Basis(),false)
	_scan("folding_wooden_stool",LOGGING+Vector2(-4.4,2.6),1.2,1,false)
	_sign(LOGGING+Vector2(8.6,1.0),PI/2,"LOGGING CAMP")
	_crate(LOGGING+Vector2(-.4,-7.4),.1)
	_crate(LOGGING+Vector2(4.0,8.4),2.2)

# --- camps ------------------------------------------------------------------------

func _tent(p:Vector2, yaw:float, cloth:Color) -> void:
	var mesh:Mesh = load("res://way/places/tent.obj")
	var box := mesh.get_aabb()
	var turn := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*1.05)
	var node := MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(turn,_ground(p)-turn*Vector3(box.get_center().x,box.position.y+.03,box.get_center().z))
	node.visibility_range_end=90
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		if not mat: continue
		mat=mat.duplicate()
		# The canvas comes bright orange. Fade it like the rest of the park.
		if mat.albedo_color.r>.4: mat.albedo_color=cloth*lerpf(.75,1.1,mat.albedo_color.g)
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=1
		mat.metallic_specular=.1
		node.set_surface_override_material(i,mat)
	add_child(node)
	_body(node.transform*mesh.get_faces())

func _campsite(site:Vector2, tent:Array, fire:Vector2, seats:Array, log_at:Vector2, crate:Vector2) -> void:
	_tent(site+tent[0],tent[1],Color("8a7350"))
	_scan("stone_fire_pit",site+fire,.6,.9,false,.1)
	for i in seats.size():
		if i<2: _scan("folding_wooden_stool",site+seats[i],i*2.1,1.1,false)
		else: _scan("old_military_crate",site+seats[i],.7,.7)
	_scan("dead_tree_trunk_02",site+log_at,.3,.8,true,.1)
	_scan("metal_jerrycan_green",site+seats[2]+Vector2(.9,.5),.9)
	_crate(site+crate,tent[1])

# --- crossings ----------------------------------------------------------------------

func _bridge() -> void:
	var mesh:Mesh = load("res://way/places/rope_bridge.obj")
	var skin := StandardMaterial3D.new()
	skin.albedo_texture=load("res://way/places/rope_bridge.png")
	skin.roughness=.95
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	var from := _ground(BRIDGE[0],.12)
	var to := _ground(BRIDGE[1],.12)
	# Two spans meet on a rock in midstream.
	var middle := (from+to)*.5+Vector3.UP*.1
	_piece(EnvPolyhaven.mesh("rock_b",1),_ground(Vector2(middle.x,middle.z),-.3),Basis(Vector3.UP,.7).scaled(Vector3(1.9,1.6,2.6)))
	for span in [[from,middle],[middle,to]]:
		var a:Vector3 = span[0]
		var b:Vector3 = span[1]
		var along := (b-a).normalized()
		var side := Vector3.UP.cross(along).normalized()
		var turn := Basis(side,along.cross(side),along)
		var reach := a.distance_to(b)/8.2
		var node := MeshInstance3D.new()
		node.mesh=mesh
		node.material_override=skin
		node.transform=Transform3D(turn*Basis.from_scale(Vector3(1.25,1.1,reach)),(a+b)*.5)
		node.visibility_range_end=130
		add_child(node)
		# One smooth walking strip along the sagging planks, and the two ropes.
		var strip := PackedVector3Array()
		for i in 8:
			var row := []
			for k in 2:
				var t := float(i+k)/8.0
				var y := SAG.sample(t)
				for x in [-1.0,1.0]: row.append(node.transform*Vector3(x*.95,y,lerpf(-4.35,4.35,t)))
			strip.append_array(PackedVector3Array([row[0],row[1],row[2],row[1],row[3],row[2],row[0],row[2],row[1],row[1],row[2],row[3]]))
		_body(strip,true)
		for x in [-1.0,1.0]:
			var rope := BoxShape3D.new()
			rope.size=Vector3(.1,1.5,8.2*reach)
			_shape(rope,Transform3D(turn,(a+b)*.5+turn*Vector3(x*1.2,.5,0)))

# Height of the bridge's planks from one end to the other, in the model's own units.
class SAG:
	static func sample(t:float) -> float:
		return lerpf(-.02,-.36,1.0-pow(absf(t*2.0-1.0),1.7))

func _fallen_log() -> void:
	var a := _at(LOG[0],Land.height(LOG[0])+.12)
	var b := _at(LOG[1],Land.height(LOG[1])+.12)
	var along := (b-a).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var turn := Basis(along,side.cross(along),side)
	var mesh := EnvPolyhaven.mesh("dead_tree",0)
	var length := a.distance_to(b)+1.2
	var node := _piece(mesh,Vector3.ZERO,turn*Basis.from_scale(Vector3(length/3.2,3.7,4.4)),false,120)
	node.position=(a+b)*.5-turn*Vector3(0,.303*3.7-.14,0)
	var top := BoxShape3D.new()
	top.size=Vector3(length,.9,1.15)
	_shape(top,Transform3D(turn,(a+b)*.5-turn*Vector3(0,.45,0)),true)

func _benches() -> void:
	for label:String in Land.info.bench_view:
		var view:Array = Land.info.bench_view[label]
		for place in Land.info.places:
			if place.name!=label: continue
			var look := Vector2(view[0],view[1]).normalized()
			var p := Vector2(place.x,place.z)-look*.6
			_urban("detail-bench",p,atan2(-look.x,-look.y),2.6)

# --- rocks and undergrowth ---------------------------------------------------------------

var _near_trail := {}

func _mark_trails() -> void:
	for key in Land.trails:
		var line:PackedVector2Array = Land.trails[key]
		for i in range(1,line.size()):
			for k in 4:
				var p := line[i-1].lerp(line[i],k/4.0)
				for x in range(-2,3):
					for z in range(-2,3): _near_trail[Vector2i(p.round())+Vector2i(x,z)]=true

static func _fit(rng:RandomNumberGenerator, at:Vector3, up:Vector3, height:float, box:AABB) -> Transform3D:
	var basis := (Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,rng.randf()*TAU)).scaled(Vector3.ONE*(height/box.size.y))
	var foot := box.get_center()
	foot.y=box.position.y
	return Transform3D(basis,at-basis*foot-up*height*.08)

# Fit the Pine Forest scans against inaccessible cut faces. Keep the
# outcrops above the floor and below the walkable rim. The ground remains
# the collision surface. No rocks are scattered across the ravine route.
func _outcrops(meshes:Dictionary,groups:Dictionary,boxes:Dictionary)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=27413
	var batches:={"rock_a":[],"rock_b":[]}
	for i in 7500:
		var p:=Vector2(rng.randf_range(301.,392.),rng.randf_range(93.,222.))
		var y:=Land.height(p)
		if y>66. or Land.ravine_distance(p)>23.:continue
		if y<30.3 and Land.grade(p)<.6 and Land.ravine_distance(p)>8.:
			var foot:=_at(p,y)
			if rng.randf()<.78:
				groups.small_rock.append(_fit(rng,foot,Vector3.UP,rng.randf_range(.11,.39),boxes.small_rock))
			else:
				groups.roots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*1.7),foot-Vector3.UP*.025))
		if y<33. or Land.grade(p)<3.:continue
		var normal:=Vector3(Land.height(p-Vector2(.5,0))-Land.height(p+Vector2(.5,0)),1.,Land.height(p-Vector2(0,.5))-Land.height(p+Vector2(0,.5))).normalized()
		var id:="rock_a" if rng.randf()<.56 else "rock_b"
		var box:AABB=meshes[id].get_aabb()
		var scale_by:=minf(rng.randf_range(3.2,8.2),minf(y-30.,70.-y))
		var align:=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,rng.randf()*TAU)
		var basis:=align.scaled_local(Vector3(1.,.59,.87)*scale_by/box.size.y)
		var at:=_at(p,y)-normal*scale_by*.18
		batches[id].append(Transform3D(basis,at-basis*box.get_center()))
	_draw_stone(meshes,batches,"Ledge_",82)

func _draw_stone(meshes:Dictionary,batches:Dictionary,label:String,reach:float)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://way/ledge.gdshader")
	mat.set_shader_parameter("snow",preload("res://way/soil/snow_02_diff.jpg"))
	mat.set_shader_parameter("cliff",preload("res://assets/cc0/materials/rock_wall/diff.jpg"))
	mat.set_shader_parameter("detail",preload("res://assets/cc0/materials/rock_wall/nor_gl.jpg"))
	mat.set_shader_parameter("origin",PineForestBase.MAP_OFFSET)
	for id in batches:
		var ledge:Mesh=meshes[id].duplicate()
		for i in ledge.get_surface_count():ledge.surface_set_material(i,mat)
		EnvPolyhaven.cells(self,ledge,batches[id],label+id,0,reach,22,true)

# Group the existing low plants around trunks. Keep gaps along trails and
# leave the meadow, dry heights, shops and quest clearings open.
func _understory(groups:Dictionary,boxes:Dictionary,leaves:Dictionary)->void:
	var brush:Array=leaves.shrub
	var pockets:=RandomNumberGenerator.new()
	pockets.seed=30614
	var rng:=RandomNumberGenerator.new()
	rng.seed=33157
	# Independent stream keeps all existing ground cover in place.
	var understory:=RandomNumberGenerator.new()
	understory.seed=7343
	var rows:=FileAccess.get_file_as_bytes(Land.DIR+"trees.bin").to_float32_array()
	for i in range(0,rows.size(),5):
		# Cluster the existing broadleaf models underneath tropical crowns.
		# Separate random stream preserves all collision and pine placements.
		if rows[i]>=3:
			var base:=Vector2(rows[i+1],rows[i+2])
			var wet:=Land.jungle(base)
			if wet<.35 or pockets.randf()>wet*.72:continue
			for n in 4:
				var site:=base+Vector2.RIGHT.rotated(rows[i+4]+pockets.randf_range(-.95,.95))*pockets.randf_range(.8,2.6)
				if _near_trail.has(Vector2i(site.round())) or cleared(site) or Marsh.cleared(site):continue
				if site.distance_to(Vector2(62,398))<17. or Land.grade(site)>.58 or Land.swamp(site)>.32:continue
				var ground:=Land.height(site)
				if Land._read(Land.levels,site)>ground-.18:continue
				leaves["ElephantEar" if n==0 else "TropicFern01"].append(_stand(site,ground-.04,pockets.randf()*TAU,pockets.randf_range(.58,1.3)*wet))
			continue
		if rows[i]>1 or rng.randf()>.68:continue
		var tree:=Vector2(rows[i+1],rows[i+2])
		if Land.height(tree)>47 or Land.burned(tree)>.24 or Land.swamp(tree)>.25:continue
		var center:=tree+Vector2.RIGHT.rotated(rows[i+4])*1.2
		for j in 5:
			var p:=center+Vector2(rng.randf_range(-1.35,1.35),rng.randf_range(-1.35,1.35))
			if _near_trail.has(Vector2i(p.round())) or cleared(p) or Marsh.cleared(p) or p.distance_to(MEADOW)<15:continue
			var y:=Land.height(p)
			if Land._read(Land.levels,p)>y-.08 or Land.grade(p)>.76:continue
			var at:=_at(p,y-.04)
			# A low woody layer in sheltered pockets, thinning toward the heights.
			if j==0 and Land.grade(p)<.38 and y<35:
				var pocket:=sin(p.x*.107+p.y*.051)+cos(p.y*.153-p.x*.034)
				if pocket>-.25 and understory.randf()<.42+.32*pocket:
					var yaw:=understory.randf()*TAU
					for branch in 3:
						var angle:=yaw+branch*TAU/3.
						var size:=understory.randf_range(2.2,3.8)
						var tip:=p+Vector2(cos(angle),-sin(angle))*size*.55
						if _near_trail.has(Vector2i(tip.round())) or cleared(tip) or Marsh.cleared(tip):continue
						if absf(Land.height(tip)-y)<.26:
							brush.append(_stand(p,y-.055,angle,size))
			if j<3:
				var rot:=Basis(Vector3.UP,rng.randf()*TAU)
				groups.fern.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(2.1,4.7)),at))
			else:
				groups.field_grass.append(_fit(rng,at,Vector3.UP,rng.randf_range(.33,.73),boxes.field_grass))

# Work from the imported water samples so the plants follow the actual
# bank. Leave the bridge landings, fords and mission entrances open.
func _banks(groups:Dictionary,boxes:Dictionary)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=47233
	for z in range(62,451,2):
		for x in range(22,397,2):
			var p:=Vector2(x,z)
			var k:=(z-int(Land.corner.y))*Land.width+x-int(Land.corner.x)
			var water:=Land.levels[k]
			if water< -50. or absf(Land.heights[k]-water)>1.:continue
			for j in 4:
				var q:=p+Vector2(rng.randf_range(-1.7,1.7),rng.randf_range(-1.7,1.7))
				if _near_trail.has(Vector2i(q.round())) or Marsh.cleared(q) or Land.grade(q)>.85:continue
				if cleared(q) and q.distance_to(Vector2(248,253))>10.:continue
				if Geometry2D.get_closest_point_to_segment(q,BRIDGE[0],BRIDGE[1]).distance_to(q)<2.:continue
				var y:=Land.height(q)
				if y<water-.08 or y>water+1.05:continue
				var at:=_at(q,y)
				if j==0:
					groups.moss_rock.append(_fit(rng,at,Vector3.UP,rng.randf_range(.16,.39),boxes.moss_rock))
				elif j==1 and y>water:
					groups.fern.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(2.,4.)),at-Vector3.UP*.04))
				else:
					groups.field_grass.append(_fit(rng,at,Vector3.UP,rng.randf_range(.33,.86),boxes.field_grass))

# Weathered edges around the hard surfaces. Placement follows the outside
# of each footprint, keeping the asphalt, thresholds and loot clear.
func _verges(groups:Dictionary,boxes:Dictionary)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=12731
	for border:Vector4 in [Vector4(387,308,11.65,7.7),Vector4(182,340,12.3,10.9),Vector4(268.3,295.5,3.45,4.4),Vector4(297,392,3.55,4.45)]:
		for j in 52:
			var axis:=Vector2.RIGHT if j%2==0 else Vector2.DOWN
			var side:=1. if j%4<2 else -1.
			if border.x==268.3 and axis.x>0 and side>0:continue
			if border.x==297 and axis.x>0 and side>0:continue
			var extent:=Vector2(border.z,border.w)
			var base:=Vector2(border.x,border.y)+(axis*side+axis.orthogonal()*rng.randf_range(-1.,1.))*extent
			for i in 4:
				var p:=base+axis*side*rng.randf_range(.08,1.6)+axis.orthogonal()*rng.randf_range(-.74,.74)
				if _near_trail.has(Vector2i(p.round())):continue
				var y:=Land.height(p)
				if Land._read(Land.levels,p)>y-.15 or Land.grade(p)>.66:continue
				var at:=_at(p,y)
				if i==0:
					groups.moss_rock.append(_fit(rng,at,Vector3.UP,rng.randf_range(.09,.32),boxes.moss_rock))
				elif i==1:
					groups.fern.append(_stand(p,y-.04,rng.randf()*TAU,rng.randf_range(1.5,3.2)))
				else:
					groups.field_grass.append(_fit(rng,at,Vector3.UP,rng.randf_range(.22,.62),boxes.field_grass))

# Low growth in sheltered patches inside the ruins' tree exclusion.
func _courtyard(groups:Dictionary,boxes:Dictionary,brush:Array)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=182340
	var cache:=RUINS+Vector2(-5,-5.2)
	for centre:Vector2 in [Vector2(-6,5),Vector2(-6,-2),Vector2(5,-5),Vector2(6,3),Vector2(4,8),Vector2(-3,8),Vector2(1,-6)]:
		for i in 32:
			var p:=RUINS+centre+Vector2(rng.randfn(0,1.25),rng.randfn(0,1.5))
			if _near_trail.has(Vector2i(p.round())) or Land.grade(p)>.5:continue
			if absf(p.x-RUINS.x)<1.6 and p.y>RUINS.y-4.:continue
			if Geometry2D.get_closest_point_to_segment(p,RUINS,cache).distance_to(p)<1.6:continue
			var y:=Land.height(p)
			if Land._read(Land.levels,p)>y-.15:continue
			if i%7==0:
				brush.append(_stand(p,y-.055,rng.randf()*TAU,rng.randf_range(.7,1.3)))
			elif i%5==0:
				groups.fern.append(_stand(p,y-.04,rng.randf()*TAU,rng.randf_range(2.,3.8)))
			else:
				var id:="moss_rock" if i%4==0 else "field_grass"
				var height:=rng.randf_range(.08,.21) if id=="moss_rock" else rng.randf_range(.24,.65)
				groups[id].append(_fit(rng,_at(p,y),Vector3.UP,height,boxes[id]))

func _grow() -> void:
	_mark_trails()
	var rng := RandomNumberGenerator.new()
	rng.seed=5521
	var meshes := {}
	for id in ["prairie_flower","field_grass","small_rock","moss_rock"]:
		var mesh:Mesh = Pack._bake(id).mesh
		var mat := mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		mat.albedo_color={"field_grass":Color(.62,.69,.48),"moss_rock":Color(.55,.58,.52)}.get(id,Color(.84,.82,.71))
		mat.metallic_specular=.12
		mesh.surface_set_material(0,mat)
		meshes[id]=mesh
	for id in ["fern","grass","roots","rock_a","rock_b","dead_tree"]: meshes[id]=EnvPolyhaven.mesh(id,1)
	var snag:=EnvPBR.tree("fir_b","fir",Color(.41,.36,.32)).duplicate() as ArrayMesh
	for surface in range(snag.get_surface_count()-1,-1,-1):
		var material:=snag.surface_get_material(surface) as BaseMaterial3D
		if material and material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			snag.surface_remove(surface)
	meshes.burned_snag=snag
	var groups := {}
	var boxes := {}
	for id in meshes:
		groups[id]=[]
		boxes[id]=meshes[id].get_aabb()
	var leaves := {"ElephantEar":[],"TropicFern01":[],"shrub":[]}
	var blocks := StaticBody3D.new()
	blocks.name="Rocks"
	blocks.collision_mask=0
	blocks.add_to_group(World.NAV_GROUP)
	add_child(blocks)
	var area := Rect2(-10,8,412,440)
	for i in 52000:
		var p := area.position+Vector2(rng.randf()*area.size.x,rng.randf()*area.size.y)
		var roll := rng.randf()
		var tall := rng.randf()
		if Land.swamp(p)>.3 or not Geometry2D.is_point_in_polygon(p,Land.edge) or Land.ravine_distance(p)<3: continue
		if cleared(p) or Marsh.cleared(p) or p.distance_to(Vector2(62,398))<10 or p.distance_to(MEADOW)<15: continue
		var y := Land.height(p)
		var level := Land._read(Land.levels,p)
		if level>y-.15 and level<200: continue
		var steep := Land.grade(p)
		var trail := _near_trail.has(Vector2i(p.round()))
		var up := Vector3(Land.height(p-Vector2(.5,0))-Land.height(p+Vector2(.5,0)),1,Land.height(p-Vector2(0,.5))-Land.height(p+Vector2(0,.5))).normalized()
		var at := _at(p,y)
		if steep>1.5: continue
		var high := y>40 or Land.burned(p)>.4
		if roll<.026 and not trail and steep<1.1:
			var id := "rock_a" if roll<.015 else "rock_b"
			var size := lerpf(.35,1.5,tall*tall)
			var xf := _fit(rng,at,up,size,boxes[id])
			groups[id].append(xf)
			if size>.45:
				var shape := CollisionShape3D.new()
				shape.shape=_hull(meshes[id])
				shape.transform=xf
				blocks.add_child(shape)
		elif roll<.13: groups["small_rock" if high or roll<.09 else "moss_rock"].append(_fit(rng,at,up,lerpf(.08,.3,tall),boxes.small_rock if high or roll<.09 else boxes.moss_rock))
		elif trail: continue
		elif roll<.2: groups.roots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*lerpf(.8,1.7,tall)),at-Vector3.UP*.025))
		elif high:
			if roll<.212 and steep<.6: groups.dead_tree.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*lerpf(.8,1.3,tall)),at-Vector3.UP*.04))
			elif roll<.34 and Land.burned(p)<.3: groups.field_grass.append(_fit(rng,at,up,lerpf(.35,.7,tall),boxes.field_grass))
		elif Land.jungle(p)>.5:
			if roll<.44: leaves["ElephantEar" if roll<.32 else "TropicFern01"].append(_stand(p,y,rng.randf()*TAU,lerpf(.55,1.05,tall)))
			else: groups.fern.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*lerpf(2.2,4.4,tall)),at))
		elif roll<.62: groups.fern.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*lerpf(2,4,tall)),at))
		elif roll<.9: groups.field_grass.append(_fit(rng,at,up,lerpf(.4,.8,tall),boxes.field_grass))
		elif roll<.93: groups.prairie_flower.append(_fit(rng,at,up,lerpf(.35,.6,tall),boxes.prairie_flower))
	# Reclaim the perimeter of the abandoned school without hiding the door.
	var verge:=RandomNumberGenerator.new()
	verge.seed=94311
	for i in 230:
		var p:=Vector2(62,398)+Vector2.RIGHT.rotated(verge.randf()*TAU)*verge.randf_range(10.,17.5)
		if absf(p.x-62.)<12.8 and absf(p.y-398.)<7.8:continue
		if _near_trail.has(Vector2i(p.round())) or (p.y>398 and absf(p.x-58.85)<3.):continue
		var y:=Land.height(p)
		if Land._read(Land.levels,p)>y-.1 or Land.grade(p)>.8:continue
		if i%4==0:
			leaves["ElephantEar" if i%8==0 else "TropicFern01"].append(_stand(p,y-.08,verge.randf()*TAU,verge.randf_range(.7,1.25)))
		else:
			groups.fern.append(_stand(p,y-.05,verge.randf()*TAU,verge.randf_range(1.6,4.)))
	# Preserve recognizable burned stands beside the high trail.
	for centre in [Vector2(292,162),Vector2(307,145),Vector2(282,133)]:
		for offset in [Vector2(-3,1),Vector2(2,3),Vector2(1,-3)]:
			var p:Vector2=centre+offset
			if _near_trail.has(Vector2i(p.round())) or cleared(p) or Land.grade(p)>.55:continue
			if Land.height(p)<45 or Land.burned(p)<.3:continue
			var height:=rng.randf_range(6.,9.)
			groups.burned_snag.append(_fit(rng,_ground(p),Vector3.UP,height,boxes.burned_snag))
			var trunk:=CylinderShape3D.new()
			trunk.radius=.19
			trunk.height=height*.8
			_shape(trunk,Transform3D(Basis(),_ground(p,height*.32)))
	_meadow(rng,groups,boxes)
	_outcrops(meshes,groups,boxes)
	_understory(groups,boxes,leaves)
	_banks(groups,boxes)
	_verges(groups,boxes)
	_courtyard(groups,boxes,leaves.shrub)
	# Partition after scattering so no RNG draws or collision transforms change.
	var alpine:={}
	for id in ["rock_a","rock_b","small_rock","roots","dead_tree","field_grass"]:
		var low:=[]
		var high_rocks:=[]
		for xf:Transform3D in groups[id]:
			if xf.origin.y<78.:low.append(xf)
			elif id in ["rock_a","rock_b","small_rock"]:high_rocks.append(xf)
		groups[id]=low
		if not high_rocks.is_empty():alpine[id]=high_rocks
	_draw_stone(meshes,alpine,"Alpine_",42)
	var seen := {"prairie_flower":34,"field_grass":24,"small_rock":18,"moss_rock":22,"fern":20,"grass":12,"roots":12,"rock_a":42,"rock_b":42,"dead_tree":34,"burned_snag":100}
	for id in groups: EnvPolyhaven.cells(self,meshes[id],groups[id],"Low_"+id,0,seen[id],24)
	for species in leaves:
		for part in Plants._meshes("res://way/"+species+".glb"):
			var list := []
			for xf:Transform3D in leaves[species]: list.append(xf*part.xf)
			# Keep the imported leaf masks. Avoid reflective, lime-green clusters
			# on the transition from pine shade to the wetland.
			var canopy:Mesh=part.mesh.duplicate()
			for i in canopy.get_surface_count():
				var src:=canopy.surface_get_material(i) as BaseMaterial3D
				if not src:continue
				var leaf:=src.duplicate() as BaseMaterial3D
				leaf.metallic=0.
				leaf.metallic_specular=.14
				leaf.roughness=.92
				leaf.albedo_color*=Color(.78,.76,.69) if species!="shrub" else Color(.87,.87,.81)
				canopy.surface_set_material(i,leaf)
			EnvPolyhaven.cells(self,canopy,list,"Low_"+species,0,28,24)
	_near_trail.clear()

# Livadi: drifts of flowers in tall grass, thinning toward the trees.
func _meadow(rng:RandomNumberGenerator, groups:Dictionary, boxes:Dictionary) -> void:
	var drifts := []
	for i in 13: drifts.append(MEADOW+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*13)
	for i in 2600:
		var p := MEADOW+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*19
		var thin := 1.-smoothstep(12.,19.,p.distance_to(MEADOW))
		var near := INF
		for d:Vector2 in drifts: near=minf(near,d.distance_to(p))
		if _near_trail.has(Vector2i(p.round())) and rng.randf()<.8: continue
		var at := _ground(p)
		if rng.randf()<thin*(.08+.75*(1.-smoothstep(1.,4.2,near))): groups.prairie_flower.append(_fit(rng,at,Vector3.UP,rng.randf_range(.4,.85),boxes.prairie_flower))
		elif rng.randf()<.55*thin: groups.field_grass.append(_fit(rng,at,Vector3.UP,rng.randf_range(.5,1.0),boxes.field_grass))
		elif rng.randf()<.35*thin: groups.grass.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.9,1.8)),at-Vector3.UP*.02))
	for row in [[Vector2(-9,6),.8,.5],[Vector2(8,8.6),1.0,2.0],[Vector2(10.6,-5),.7,4.0]]:
		_piece(EnvPolyhaven.mesh("rock_a",1),_ground(MEADOW+row[0],-.1),Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[1]*1.6))
	_crate(MEADOW+Vector2(9.4,7.4),2.0)

# --- falls ----------------------------------------------------------------------------------

# Slow drifting mist at the foot of each fall. Cards only, so phones can draw it.
func _spray() -> void:
	var puff := preload("res://way/particles/smoke_04.png")
	# Where, how wide a card, how many, how far apart.
	for row in [[Vector2(200.5,100),7.0,6,4.6],[Vector2(119,153),4.0,3,1.6],[Vector2(203,196),3.2,3,1.6],[Vector2(348.4,419),3.4,3,1.6]]:
		for i in row[2]:
			var card := Sprite3D.new()
			card.texture=puff
			card.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			card.pixel_size=row[1]/puff.get_width()
			card.modulate=Color(.88,.94,.96,.62)
			card.transparent=true
			var p:Vector2 = row[0]+Vector2(i*row[3],(i%2)*1.2)
			var level := Land._read(Land.levels,p)
			card.position=_at(p,maxf(Land.height(p),level if level>-20 and level<200 else -99.0)+row[1]*.22)
			card.visibility_range_end=170
			Farangi.particle_material(card)
			card.set_meta("rest",card.position)
			add_child(card)
			_smoke.append(card)

func _process(delta:float) -> void:
	_time+=delta
	for i in _smoke.size():
		var card := _smoke[i]
		var rest:Vector3 = card.get_meta("rest")
		card.position=rest+Vector3(sin(_time*.35+i*1.7)*.8,sin(_time*.5+i*2.3)*.45,cos(_time*.3+i)*.6)
		card.scale=Vector3.ONE*(1.0+.16*sin(_time*.7+i*1.1))
