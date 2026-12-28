extends SceneTree
var ref:=PineForestBase.MAP_OFFSET
func _initialize():check.call_deferred()
func check():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:await process_frame
	for i in 60:await physics_frame
	var blocked:=0
	var exits:=0
	for angle in 360:
		var heading:=Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(angle))
		var prev:Vector3=game.world.on_terrain(ref+Vector3(322,70,145))
		for step in 550:
			var next:=prev+heading*.20
			if game.world.leaves_cliff(prev,next):
				blocked+=1
				break
			next=game.world.on_terrain(next)
			if absf(next.y-game.world._plateau_top(next))>.85 or next.y-ref.y<66 or not PineForestBase.contains(next):
				var p:=next-ref
				if Rect2(272,74,39,24).has_point(Vector2(p.x,p.z)) and p.y>66:
					exits+=1
				else: print("LEAK ",angle," ",prev-ref," ",p)
				break
			prev=next
	print("RIM blocked ",blocked," pass ",exits)
	if exits>0 and blocked>300 and blocked+exits==360:
		print("PASS all radial crossings")
		quit()
	else:quit(1)
