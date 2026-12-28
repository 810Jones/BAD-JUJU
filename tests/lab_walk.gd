extends SceneTree
var lab=preload("res://way/jones_lab.gd").new()
var body=Player.new()
func _initialize():test.call_deferred()
func test():
	root.add_child(lab)
	root.add_child(body)
	root.set_meta("jones_lab",true)
	body.floor_max_angle=.95
	body.floor_constant_speed=true
	body.position=lab.ORIGIN+lab.ENTRY*lab.SCALE
	await physics_frame
	await physics_frame
	for goal in [Vector2(-2.75,4.5),Vector2(0,6.15),Vector2(1,7.29),Vector2(5.95,7.29),Vector2(5.95,1.1),Vector2(5.55,0),Vector2(3.25,0),Vector2(2.75,1.55),Vector2(1.55,2.75),Vector2(0,3.14),Vector2(-1.55,2.75),Vector2(-2.75,1.55),Vector2(-3.15,.6)]:
		var expected_y:=0.0 if goal.y>4 else 4.5
		for i in 600:
			var p=(body.position-lab.ORIGIN)/lab.SCALE
			var direction=goal-Vector2(p.x,p.z)
			if direction.length()<.12:break
			body.move(direction.normalized(),1./60)
			if i%15==0:await physics_frame
		for i in 12:body.move(Vector2.ZERO,1./60)
		print("WALK ",goal," -> ",(body.position-lab.ORIGIN)/lab.SCALE)
		var reached=(body.position-lab.ORIGIN)/lab.SCALE
		if Vector2(reached.x,reached.z).distance_to(goal)>.28 or absf(reached.y-expected_y)>.2:
			push_error("Lab route blocked near %s" % goal)
			quit(1)
			return
	print("PASS walked through refuge, east stair, laboratory entrance and west archive")
	quit()
