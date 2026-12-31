extends SceneTree
# Walks a player between every region of the map, one named place after another, with the
# game's own rules for cliffs and the map edge. Then pushes them at the edges and cliffs.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --fixed-fps 60 --path . --script res://tests/walk_map.gd
# Needs --fixed-fps: without it one slow frame makes the next steps metres long.
# Add "-- --legs=0", "1" up to "6" to run one part of it.
const ROUND := [
	["Pir","Edge of the Burned Heights","Oplo","Foggy Pass","Pyrgos","Pezouli","Mountain west ridge","Gate 2","Gate 1","Shaar"],
	["Fylakas","Telos","Lake shore","Livadi","South woods","Campsite 1","River bend","Rope Bridge","North park clearing","Fylakas","Horvot","Campsite 2","Xylo","School","Swamp island","Vythos","Kfar","Naos"],
	["Shaar","Ptosi","Below the Great Falls","Thea","Clifftop above the clan's tree","Dendro","Naos","Fallen Log","Horvot","Fylakas","Pir"],
]
var bad := 0
var game
var body:Player

func _initialize() -> void:
	check.call_deferred()

func fail(what:String) -> void:
	bad+=1
	print("FAIL ",what)

func check() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	game.set_process(false)
	game.run.school_passed=true   # the swamp opens once the school is drained
	body=Player.new()
	root.add_child(body)
	body.floor_max_angle=game.player.floor_max_angle
	body.floor_snap_length=game.player.floor_snap_length
	await physics_frame
	for m in Land.info.places:
		var at:Vector3=Land.place(m.name)
		var above:float = 2.0 if m.name=="Rope Bridge" else .1   # the bridge stands over the ford
		if game.world.on_terrain(at,0).distance_to(at)>above: fail("the ground at %s is not where the map says" % m.name)
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--legs="): only=int(a.substr(7))
	for i in ROUND.size():
		if only>=0 and i!=only: continue
		body.position=spot(ROUND[i][0])
		for j in range(1,ROUND[i].size()): await leg(ROUND[i][j-1],ROUND[i][j])
	if only<=0: await uphill()
	if only<0 or only==3: await ravine()
	if only<0 or only==3: await reach()
	if only<0 or only>3: await edges(only-4)
	print("PASS the whole map can be walked" if bad==0 else "FAIL %d" % bad)
	quit(mini(bad,1))

# The school is a building, so meet it at its door.
func spot(label:String) -> Vector3:
	return game.world.on_terrain(ForestStory.SCHOOL+Vector3(0,0,2) if label=="School" else Land.place(label))

func open(at:Vector3) -> bool: return PineForestBase.contains(at)

# One step the way scripts/main.gd takes it.
func step(heading:Vector2, inside:Callable) -> void:
	var before:=body.position
	body.move(heading,1./60)
	if not inside.call(body.position) or Land.sheer(before,body.position):
		var y:=body.position.y
		body.position=Land.hold(before,body.position,inside)
		if body.position!=before: body.position.y=maxf(before.y,game.world.on_terrain(body.position,0).y)

func follow(path:PackedVector3Array, inside:Callable) -> bool:
	for target in path:
		for i in 1500:
			var v:=target-body.position
			var d:=Vector2(v.x,v.z)
			if d.length()<.6: break
			var heading:=d.normalized()
			if i>75+int(d.length()*20) and i%90<35: heading=heading.rotated(1.35 if i%180<90 else -1.35)
			step(heading,inside)
			if i%20==0: await physics_frame
			if i==1499: return false
	return true

func leg(from:String, to:String) -> void:
	var goal:=spot(to)
	var path:=PineForestBase.route(game.get_world_3d().navigation_map,body.position,goal)
	var length:=0.0
	for i in range(1,path.size()): length+=path[i].distance_to(path[i-1])
	if path.is_empty() or path[-1].distance_to(goal)>2.5:
		fail("no way from %s to %s, stops at %s" % [from,to,(path[-1]-PineForestBase.MAP_OFFSET).round() if path.size() else "nothing"])
	elif not await follow(path,open):
		fail("stuck at %s going from %s to %s" % [(body.position-PineForestBase.MAP_OFFSET).snapped(Vector3.ONE*.1),from,to])
	else: print("ok   %s to %s, %d m" % [from,to,length])
	body.position=goal

# Steep but walkable ground may slow a player, not bring them to a crawl.
func uphill() -> void:
	body.position=game.world.on_terrain(Land.spot(Vector2(258.5,107.1)))
	for i in 3: await physics_frame
	var from:=body.position
	for i in 90: step(Vector2(.6,-.8),open)
	var far:=Vector2(body.position.x-from.x,body.position.z-from.z).length()
	if far<2.0: fail("a second and a half uphill covers only %.1f m" % far)
	else: print("ok   uphill, %.1f m in a second and a half" % far)

func ravine() -> void:
	var R=preload("res://way/farangi.gd")
	body.position=game.world.on_terrain(R.WRECK)
	# As in edges(), synchronize the capsule after a long test relocation.
	for frame in 3:await physics_frame
	for site in [R.SUPPLY,R.EVAC,R.MEDICAL,R.LAIR]:
		var goal:Vector3=game.world.on_terrain(site)
		var path:=PineForestBase.route(game.get_world_3d().navigation_map,body.position,goal)
		if path.is_empty() or path[-1].distance_to(goal)>2.5 or not await follow(path,R.contains_point): fail("ravine stops at %s" % (body.position-PineForestBase.MAP_OFFSET))
	# Nobody climbs out except by the lift.
	for site in [R.WRECK,R.SUPPLY,R.EVAC,R.MEDICAL,R.LAIR]:
		for turn in 8:
			body.position=game.world.on_terrain(site)
			for frame in 3:await physics_frame
			for i in 240: step(Vector2.RIGHT.rotated(turn*TAU/8),R.contains_point)
			if body.position.y>PineForestBase.MAP_OFFSET.y+38: fail("climbed out of the ravine at %s" % (body.position-PineForestBase.MAP_OFFSET))
	print("ok   ravine, start to the lair")

# Every crate that was set down at a place, and the inside of every cabin, has a way in.
func reach() -> void:
	var facilities:=get_nodes_in_group("park_outhouses")
	if facilities.size()!=2:fail("Missing park facilities")
	var mill:=get_first_node_in_group("logging_windmill") as MeshInstance3D
	if mill==null:fail("Missing logging windmill")
	else:
		for i in mill.mesh.get_surface_count():
			if not mill.get_active_material(i).albedo_texture:fail("Windmill material missing")
		var yard:=0
		for marker:LootMarker in get_nodes_in_group("loot"):
			if marker.cache_name!="Old Logging Camp" or marker.position.distance_to(mill.global_position)>9:continue
			yard+=1
			for pair in [[spot("Xylo"),marker.position],[marker.position,spot("Xylo")]]:
				body.position=pair[0]
				for i in 3:await physics_frame
				var path:=PineForestBase.route(game.get_world_3d().navigation_map,pair[0],pair[1])
				if path.is_empty() or not await follow(path,open) or body.position.distance_to(pair[1])>1.6:
					fail("Logging camp workbench route blocked")
		if yard!=1:fail("No unique nail cache near the windmill")
	var first_aid:=0
	for marker:LootMarker in get_nodes_in_group("loot"):
		if marker.cache_name!="Camp first aid":continue
		first_aid+=1
		var near:=facilities.filter(func(n):return n.global_position.distance_to(marker.position)<2.5)
		if near.size()!=1:fail("First aid kit is separated from its landmark")
		var camp:Vector3=spot("Campsite 1" if Land.plan(marker.position).y<400 else "Campsite 2")
		var approach:=PineForestBase.route(game.get_world_3d().navigation_map,camp,marker.position)
		body.position=camp
		for i in 3:await physics_frame
		if approach.is_empty() or not await follow(approach,open) or body.position.distance_to(marker.position)>1.6:
			fail("Cannot walk up to first aid at %s"%marker.position)
	if first_aid!=2:fail("Missing campsite first aid")
	var goals := {}
	for m in game.world.get_children():
		if m is LootMarker: goals["crate at %s" % (m.position-PineForestBase.MAP_OFFSET).round()]=m.position
	var depot:=get_first_node_in_group("ranger_depot") as Node3D
	if not depot:
		fail("Missing ranger depot")
	else:
		var interior:Vector3=game.world.on_terrain(depot.global_position)
		if absf(interior.y-depot.global_position.y)>.35:fail("Depot roof mistaken for ground")
		goals["ranger depot"]=interior
	var nav:RID = game.get_world_3d().navigation_map
	for label in goals:
		var path := PineForestBase.route(nav,spot("Rope Bridge"),goals[label])
		if label=="ranger depot" and not path.is_empty():
			# Walk the last stretch, in through the door.
			body.position=game.world.on_terrain(path[maxi(0,path.size()-12)])
			for i in 3: await physics_frame
			if not await follow(path.slice(-11),open): fail("stuck at %s on the way into the %s" % [(body.position-PineForestBase.MAP_OFFSET).snapped(Vector3.ONE*.1),label])
		if path.is_empty() or path[-1].distance_to(goals[label])>1.7: fail("no way to the %s, stops at %s" % [label,(path[-1]-PineForestBase.MAP_OFFSET).round() if path.size() else "nothing"])
	print("ok   %d crate and depot destinations can be reached" % goals.size())

# Push outward from every named place, sliding along whatever stops the player.
func edges(part:int) -> void:
	for n in Land.info.places.size():
		var m:Dictionary=Land.info.places[n]
		if m.name in ["Farangi","Miklat"] or (part>=0 and n%3!=part): continue
		for turn in 3:
			body.position=game.world.on_terrain(Land.place(m.name))
			# Until physics has caught up with the jump, every step is swept across the whole distance.
			for i in 3: await physics_frame
			for i in 200:
				step(Vector2.RIGHT.rotated(turn*TAU/3+n),open)
				if i%50==0:
					await physics_frame
					if body.position.y<game.world.on_terrain(body.position,0).y-1:
						fail("fell through near %s at %s" % [m.name,body.position-PineForestBase.MAP_OFFSET])
						break
			if not open(body.position): fail("left the map near %s at %s" % [m.name,body.position-PineForestBase.MAP_OFFSET])
	print("ok   the edges hold")
