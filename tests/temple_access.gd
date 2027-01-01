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
	var stops:=[Vector2(60,286),Vector2(58,281),Vector2(58,276),Vector2(53,276),Vector2(53,281),Vector2(52.6,281.6),Vector2(64.2,273)]
	if get_nodes_in_group("temple_colonnade").size()!=1:
		quit(3)
		return
	if not await walk(game,body,stops,"TEMPLE"):
		quit(1)
		return
	var court:=[Vector2(182,350),Vector2(182,340),Vector2(177,334.8),Vector2(182,340),Vector2(182,350)]
	if not await walk(game,body,court,"RUINS"):
		quit(1)
		return
	var lot:=[Vector2(380,308),Vector2(391,308),Vector2(391.3,301.7),Vector2(391,308),Vector2(390.6,313.6),Vector2(391,308),Vector2(380,308)]
	if not await walk(game,body,lot,"PARKING"):
		quit(1)
		return
	var salvage:=[Vector2(167,109),Vector2(160,106),Vector2(157.5,107),Vector2(160,105),Vector2(164,101),Vector2(167,109)]
	if not await walk(game,body,salvage,"SALVAGE"):
		quit(1)
		return
	var repair:=[Vector2(277,47),Vector2(281,41),Vector2(281,45),Vector2(289,45)]
	if not await walk(game,body,repair,"RADIO"):
		quit(1)
		return
	var depot:=[Vector2(276,295.5),Vector2(270,295.5),Vector2(267.2,294.2),Vector2(270,295.5),Vector2(276,295.5)]
	if not await walk(game,body,depot,"RANGER"):
		quit(1)
		return
	print("PASS temple, ruins, parking, salvage, repair and ranger approaches and exits")
	quit()

func walk(game:Node,body:Player,stops:Array,label:String)->bool:
	body.velocity=Vector3.ZERO
	body.position=game.world.on_terrain(PineForestBase.MAP_OFFSET+Vector3(stops[0].x,0,stops[0].y))
	for stop:Vector2 in stops.slice(1):
		var reached:=false
		for frame in 1800:
			await physics_frame
			var d:=stop-Vector2(body.position.x-PineForestBase.MAP_OFFSET.x,body.position.z-PineForestBase.MAP_OFFSET.z)
			if d.length()<.7:
				reached=true
				break
			body.move(d.normalized(),1./60.)
		print(label," ",stop," actual ",body.position-PineForestBase.MAP_OFFSET," reached ",reached)
		if not reached:
			printerr("FAIL ",label," access")
			return false
	return true
