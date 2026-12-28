extends SceneTree
const HOME:=PineForestBase.ORIGIN

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	game.set_process(false)
	var park=game.world.get_node("WayThrough/Yaar")
	var good:=true
	for label in ["Park_prairie_flower","Park_field_grass","RidgeStump","Park_small_rock","Park_moss_rock","PH_fern_Shore"]:
		var count:=0
		for cell in park.find_children(label+"*","MultiMeshInstance3D",false,false):
			var batch:MultiMesh=cell.multimesh
			count+=batch.instance_count
			for i in batch.mesh.get_surface_count():
				var mat=batch.mesh.surface_get_material(i)
				if not mat or not mat.albedo_texture:
					printerr("Missing texture ",label)
					good=false
		print("HABITAT ",label," ",count)
		if count==0:good=false
	var width:=0.
	var longest:=0.
	for step in range(160):
		var spot:Vector3=game.world.on_terrain(HOME+Vector3(50.+step*.25,0,80),0)
		width=width+.25 if park.depth_at(spot)>.04 else 0.
		longest=maxf(longest,width)
	print("LAKE continuous water width ",longest)
	if longest<16.:good=false
	var wet:=0
	var dry:=0
	for z in range(103,132):
		var middle:Vector3=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(212,0,z),0)
		var depth:float=park.depth_at(middle)
		if depth>.04:wet+=1
		if depth<=.04 or z%4==0:print("MAPAL ",middle-PineForestBase.MAP_OFFSET," depth ",depth)
		for x in [201,223]:
			var bank:Vector3=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(x,0,z),0)
			if park.depth_at(bank)==0:dry+=1
	print("MAPAL wet ",wet," dry ",dry)
	if wet!=29 or dry!=58:good=false
	var nav:RID=game.get_world_3d().navigation_map
	var lookout:Vector3=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(251,0,140))
	var pool:Vector3=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(211,0,134))
	var path:=PineForestBase.route(nav,lookout,pool)
	if path.is_empty() or path[-1].distance_to(pool)>2.:good=false
	print("MAPAL route ",path.size()," end ",path[-1]-PineForestBase.MAP_OFFSET if not path.is_empty() else Vector3.INF)
	var body:=Player.new()
	root.add_child(body)
	body.floor_snap_length=.55
	body.floor_max_angle=.95
	await physics_frame
	for site in [Vector3(68,0,-60),Vector3(55,0,-48),Vector3(-28,0,73)]:
		var start:Vector3=game.world.on_terrain(HOME+site-Vector3.RIGHT*8)
		body.position=start
		body.velocity=Vector3.ZERO
		body.fall_speed=0
		var low:=start.y
		for step in 600:
			body.move(Vector2.RIGHT,1./60)
			low=minf(low,body.position.y)
			if body.position.x-start.x>=16:break
			if step%20==0:await physics_frame
		var depth:=minf(start.y,body.position.y)-low
		print("WALK ",site," reached ",body.position-HOME," depth ",depth)
		if body.position.x-start.x<15.9 or (site.z<0 and depth<.27):good=false
	body.position=game.world.on_terrain(HOME+Vector3(46,0,76))
	body.velocity=Vector3.ZERO
	body.fall_speed=0
	for goal in [61.,46.]:
		for i in 480:
			var delta:float=goal-(body.position.x-HOME.x)
			if absf(delta)<.15:break
			body.move(Vector2(signf(delta),0),1./60)
			if i%20==0:await physics_frame
		var pos:=body.position-HOME
		print("JETTY ",goal," reached ",pos)
		if absf(pos.x-goal)>.3 or (goal>60 and (pos.y<.07 or pos.y>.5)):good=false
	print("PASS park habitats" if good else "FAIL park habitats")
	quit(0 if good else 1)
