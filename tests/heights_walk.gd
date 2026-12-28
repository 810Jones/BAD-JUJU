extends SceneTree
var ref:=PineForestBase.MAP_OFFSET
func _initialize():check.call_deferred()
func check():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	var nav=game.get_world_3d().navigation_map
	var from=game.world.on_terrain(ref+Vector3(296,70,196))
	if NavigationServer3D.map_get_closest_point(nav,from).distance_to(from)>3:
		push_error("Lift route missing when the map reported ready")
		quit(4)
		return
	var body=Player.new()
	root.add_child(body)
	body.floor_max_angle=.95
	body.floor_snap_length=.55
	var tour:="--mapal" in OS.get_cmdline_user_args()
	var sites:=[Vector3(309,75,90),Vector3(284,100,40),game.world.get_spawn_point()-ref]
	if tour:
		var overlook:=Vector3(251,38,140)
		from=game.world.on_terrain(ref+overlook)
		sites=[Vector3(211,34,134),overlook]
	body.position=from
	await physics_frame
	for site in sites:
		var to=game.world.on_terrain(ref+site)
		var path=PineForestBase.route(nav,body.position,to)
		print("TRAIL ",site," nodes ",path.size()," end ",path[-1]-ref if path.size() else Vector3.ZERO," target ",to-ref)
		if path.is_empty() or path[-1].distance_to(to)>2:quit(1);return
		for target in path:
			for i in 900:
				var v=target-body.position
				var d=Vector2(v.x,v.z)
				if d.length()<.5:break
				var prev=body.position
				var heading=d.normalized()
				if i>75 and i%90<35:heading=heading.rotated(1.35)
				body.move(heading,1./60)
				if not PineForestBase.contains(body.position) or game.world.leaves_cliff(prev,body.position):
					print("EDGE ",prev-ref," -> ",body.position-ref)
					quit(2);return
				if i%20==0:await physics_frame
				if i==899:
					if body.get_slide_collision_count():print("HIT ",body.get_slide_collision(0).get_collider().get_path())
					print("BLOCK ",body.position-ref," -> ",target-ref)
					quit(3);return
		print("WALK ",body.position-ref)
	print("PASS overlook to pool and back" if tour else "PASS lift to pass, summit and park")
	quit()
