extends SceneTree
# Drops a player beside every rock in the park and checks they can walk away.
# Add "-- --part=0" up to "--part=3" to check a quarter at a time.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --path . --script res://tests/rock_traps.gd

const STEP := 1./60

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var first:=0
	var stride:=1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			first=int(a.substr(7))
			stride=4
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	# Pause the game loop only. Disabling the node would also remove its collision.
	game.set_process(false)
	await physics_frame
	var rocks:=[]
	# The continuous map keeps its solid boulders under Places/Rocks.
	# Trunks contains only tree cylinders and would silently check zero rocks.
	var places:=game.world.find_child("Places",true,false) as Places
	if not places or not places.has_node("Rocks"):
		printerr("FAIL missing landscape rock collisions")
		quit(2)
		return
	for shape in places.get_node("Rocks").get_children():
		if shape.shape is ConvexPolygonShape3D: rocks.append(shape.global_position)
	if rocks.is_empty():
		printerr("FAIL no convex rock shapes found")
		quit(2)
		return
	var body:=Player.new()
	root.add_child(body)
	body.floor_max_angle=game.player.floor_max_angle
	var checked:=0
	var traps:=0
	for i in range(first,rocks.size(),stride):
		for side in 3:
			var at:Vector3=game.world.on_terrain(rocks[i]+Vector3(.6,0,0).rotated(Vector3.UP,TAU*side/3+i),1.6)
			if not PineForestBase.contains(at): continue
			_rest(body,at)
			for frame in 3:await physics_frame
			for k in 45: body.move(Vector2(.06,0),STEP)
			var settled:=body.position
			checked+=1
			if _exits(body,settled)<4:
				traps+=1
				print("TRAP ",(settled-PineForestBase.MAP_OFFSET).snapped(Vector3.ONE*.1))
	if checked==0 or traps>0:
		printerr("FAIL %d traps in %d spots around %d rocks" % [traps,checked,rocks.size()])
		quit(1)
		return
	print("PASS no traps in %d spots around %d rocks" % [checked,rocks.size()])
	quit()

func _rest(body:Player,at:Vector3) -> void:
	body.position=at
	body.velocity=Vector3.ZERO
	body.fall_speed=0

func _exits(body:Player,from:Vector3) -> int:
	var out:=0
	for i in 12:
		_rest(body,from)
		var heading:=Vector2.RIGHT.rotated(TAU*(i*5%12)/12)
		for k in 60:
			body.move(heading,STEP)
			if k%10==9 and Vector2(body.position.x-from.x,body.position.z-from.z).length()>1.1:
				out+=1
				break
		if out>=4: break
	return out
