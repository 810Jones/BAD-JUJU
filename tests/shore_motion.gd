extends SceneTree

func _initialize() -> void:
	Land.ready_data()
	var land := Land.new()
	var checked := 0
	var edges := 0
	var errors := 0
	for z in Land.depth-1:
		for x in Land.width-1:
			var k := z*Land.width+x
			var a := Land.levels[k]
			var b := Land.levels[k+1]
			var c := Land.levels[k+Land.width]
			var d := Land.levels[k+Land.width+1]
			if maxf(maxf(a,b),maxf(c,d)) <= -50.: continue
			for i in 2:
				var h := a if i==0 else d
				var visible := minf(h,minf(b,c)) > -50.
				var point := Land.corner+Vector2(x,z)+Vector2.ONE*((i+1)/3.0)
				var at := PineForestBase.MAP_OFFSET+Vector3(point.x,(h+b+c)/3.-1.,point.y)
				var actual := land.depth_at(at)
				if absf(actual-(1. if visible else 0.))>.003: errors+=1
				if visible and (d if i==0 else a)<=-50.: edges+=1
				checked+=1
	land.free()
	var motion := Locomotion.new()
	for i in 301:
		var depth := i/100.
		motion.tick(1./60.,true,depth)
		if absf(motion.body_offset()-maxf(0.,depth-1.3))>.001: errors+=1
		if (motion.state()==Locomotion.State.SWIM)!=(i>=130): errors+=1
	motion.tick(.01,false,2.)
	if motion.state()!=Locomotion.State.TREAD: errors+=1
	motion.tick(.01,true,.4)
	if not motion.request_jump(): errors+=1
	motion.tick(.1,true,.4)
	if motion.body_offset()<=0.: errors+=1
	print("Triangles ",checked," shoreline ",edges," errors ",errors)
	quit(1 if errors or not edges else 0)
