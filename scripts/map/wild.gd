extends RefCounted

const CRASH:=Vector3(-314,0,-16)
const SEAL:=Vector3(-350,0,-26)
const PACK:=Vector3(-332,0,-48)
const BANK:=Vector3(-357,0,-15)

static func dress(root:Node3D,low:bool)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=40193
	var tf:Array=[]
	var timber:=EnvAssets.tinted("nature/log_large",Color("6c574a"))
	for site:Vector3 in [CRASH,SEAL,PACK]:
		for j in 7:
			var r:=Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+0.24)/7)
			var p:=site+r*rng.randf_range(7.1,10.1)
			if site==SEAL and r.x< -0.4: continue
			if site==PACK and r.x>0.35: continue
			var dir:=r if site!=SEAL else -r
			var a:=timber.get_aabb()
			var yaw:=atan2(dir.x,dir.z)-(PI/2 if a.size.x>a.size.z else 0.0)
			var s:=rng.randf_range(2.1,3.7)/maxf(a.size.z,a.size.x)
			var basis:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s)
			var xf:=Transform3D(basis,p-basis*a.get_center()+Vector3.UP*a.size.y*s*0.48)
			tf.append(xf)
			EnvAssets.solid(root,timber,xf)
	EnvAssets.multi(root,timber,tf,"Deadfall",66)
	for spec in [[PACK,"hanging_moss",16,0.9],[PACK,"plant_bushDetailed",30,0.88],[SEAL,"mushroom_tanGroup",56,0.23],[CRASH,"stump_old",18,0.65],[BANK,"grass_large",85,1.1],[Vector3(-299,0,-104),"plant_bush",23,0.75],[Vector3(-316,0,-40),"plant_bush",23,0.83]]:
		var instances:Array=[]
		var mesh:=EnvAssets.mesh("nature/"+str(spec[1]))
		if str(spec[1]).begins_with("plant_bush") and EnvPolyhaven.available():
			mesh = EnvPolyhaven.mesh("fern", 0)
		if not mesh: continue
		for j in int(spec[2]):
			var u:=rng.randf()*TAU
			var p:Vector3=spec[0]+Vector3.RIGHT.rotated(Vector3.UP,u)*rng.randf_range(2.2,8.0)
			if spec[1]=="hanging_moss":
				var closest:=INF
				var nearest:=Vector3.ZERO
				for tree:Vector3 in root.trees_cache:
					var d:=Vector2(tree.x-p.x,tree.z-p.z).length_squared()
					if d<closest:
						closest=d
						nearest=tree
				p=Vector3(nearest.x,1.95,nearest.z)+Vector3.RIGHT.rotated(Vector3.UP,u)*0.27
			var s:float=spec[3]*rng.randf_range(0.55,1.25)/maxf(mesh.get_aabb().size.y,0.05)
			if not low or j%2==0: instances.append(Transform3D(Basis(Vector3.UP,u).scaled(Vector3.ONE*s),p))
		EnvAssets.multi(root,mesh,instances,"Understory",28 if low else 48)
	var strip:=BoxMesh.new()
	strip.size=Vector3(0.055,0.48,0.022)
	var dye:=StandardMaterial3D.new()
	dye.albedo_color=Color("d96f31")
	strip.material=dye
	var tape:Array=[]
	for tree:Vector3 in root.trees_cache:
		var at:=Vector3(tree.x,1.4,tree.z)
		if at.distance_to(PACK)<7 and tape.size()<4:
			tape.append(Transform3D(Basis(Vector3.FORWARD,0.23),at+(PACK-at).normalized()*0.33*tree.y))
	EnvAssets.multi(root,strip,tape,"SurveyTape",28)
	# Ash stays visible in the web build.
	var ash:=CPUParticles3D.new()
	ash.mesh=BoxMesh.new()
	ash.mesh.size=Vector3(0.032,0.009,0.024)
	var grit:=StandardMaterial3D.new()
	grit.albedo_color=Color("898274")
	ash.mesh.material=grit
	ash.amount=32 if low else 95
	ash.lifetime=6
	ash.position=CRASH+Vector3.UP*3
	ash.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents=Vector3(9,2,9)
	ash.gravity=Vector3(0.15,-0.24,0.04)
	ash.angular_velocity_max=160
	root.add_child(ash)

static func scatter(game:Node,at:Vector3)->void:
	if at.distance_to(SEAL)<20 or at.distance_to(CRASH)<14 or at.distance_to(BANK)<15: return
	if Time.get_ticks_msec()<game.get_meta("flock_time",0): return
	game.set_meta("flock_time",Time.get_ticks_msec()+28000)
	var wing:=BoxMesh.new()
	wing.size=Vector3(0.32,0.035,0.15)
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color("141519")
	wing.material=dark
	for k in 5:
		var bird:=Node3D.new()
		game.world.add_child(bird)
		bird.position=at+Vector3(k-2,3+k*0.5,-5-k*0.5)
		for side in [-1,1]:
			var joint:=Node3D.new()
			bird.add_child(joint)
			var feather:=MeshInstance3D.new()
			feather.mesh=wing
			feather.position.x=0.15*side
			joint.add_child(feather)
			var flap:=joint.create_tween().set_loops()
			flap.tween_property(joint,"rotation:z",0.8*side,0.09+k*0.005)
			flap.tween_property(joint,"rotation:z",-0.55*side,0.09+k*0.005)
		var flight:=bird.create_tween()
		flight.tween_property(bird,"position",bird.position+Vector3(7+k*2,18,-13-k),3.0)
		flight.tween_callback(bird.queue_free)
