extends SceneTree
func _initialize()->void:
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		quit(2)
		return
	check.call_deferred()

func check()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	var body:Player=game.player
	var stops:=[Vector2(307,396),Vector2(325,396),Vector2(325,392),Vector2(322,392),Vector2(325,392),Vector2(328,400),Vector2(308,402),Vector2(301.4,396.6)]
	body.position=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(stops[0].x,0,stops[0].y))
	var wet:=false
	var damage:=0.0
	var least_breath:=body.motion.breath
	var elapsed:=0.0
	for stop:Vector2 in stops.slice(1):
		var reached:=false
		for frame in 1800:
			await physics_frame
			var d:=stop-Vector2(body.position.x-PineForestBase.MAP_OFFSET.x,body.position.z-PineForestBase.MAP_OFFSET.z)
			if d.length()<.7:
				reached=true
				break
			var depth:=WaterQuery.depth_at(self,body.position)
			wet=wet or depth>.6
			damage+=body.motion.tick(1./60.,true,depth)
			least_breath=minf(least_breath,body.motion.breath)
			elapsed+=1./60.
			body.move(d.normalized(),1./60.)
		print("LAKE ",stop," actual ",body.position-PineForestBase.MAP_OFFSET," reached ",reached)
		if not reached:
			printerr("FAIL lake access")
			quit(1)
			return
	if not wet:
		printerr("FAIL water route did not enter water")
		quit(1)
		return
	print("SURVIVAL seconds ",elapsed," minimum breath ",least_breath," damage ",damage)
	if damage>0.0 or body.motion.breath<Locomotion.BREATH_MAX:
		printerr("FAIL drowning damage or breath not recovered")
		quit(1)
		return
	print("PASS pier, water doorway, southern bank exit and supply cache")
	quit()
