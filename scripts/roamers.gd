class_name Roamers
extends RefCounted




const COUNT: = 25
const AGGRO: = 6.0

const PEST_AGGRO: = 12.0
const WANDER: = 8.0

const CLEAR: = 12.0
const SKIP: = ["base", "shop", "overview"]




static func pick_points(rng: RandomNumberGenerator, count: = COUNT) -> Array[Vector3]:
	var zones: Array = MapLayout.ZONES.keys().filter( func(n): return not SKIP.has(n))
	var out: Array[Vector3] = []
	var tries: = 0
	while out.size() < count and tries < count * 20:
		tries += 1
		var z: Dictionary = MapLayout.ZONES[zones[out.size() % zones.size()]]
		var a: = rng.randf() * TAU
		var r: = sqrt(rng.randf()) * float(z.radius)
		var p: Vector3 = z.center + Vector3(cos(a) * r, 0, sin(a) * r)
		if too_close(p):
			continue
		out.append(p)
	return out


static func too_close(p: Vector3) -> bool:
	for name in ["base", "shop"]:
		var z: Dictionary = MapLayout.ZONES[name]
		if Vector2(p.x, p.z).distance_to(Vector2(z.center.x, z.center.z)) < float(z.radius) + CLEAR:
			return true
	return false






const SPRINT_RANGE:=14.
const IMPACT_RANGE:=9.
const SHOT_RANGE:=38.
const SHOTGUN_RANGE:=52.
const BLAST_RANGE:=65.

static func outdoor(z:Zombie)->bool:
	return not z.dead and z.has_meta("roam") and not z.has_meta("forest_wave") and not z.has_meta("env_site") and not z.has_meta("warehouse")

static func forget(z:Zombie)->void:
	if z.has_meta("heard"):z.remove_meta("heard")
	if z.has_meta("search_left"):z.remove_meta("search_left")
	if z.has_meta("last_seen"):z.remove_meta("last_seen")
	if z.has_meta("sight_left"):z.remove_meta("sight_left")

# Sound carries to a location, not a reference to the moving survivor.
# A second shot updates the search without forcing a path query per bullet.
static func hear(z:Zombie,source:Vector3,radius:float)->bool:
	if not outdoor(z) or z.has_meta("nest"):return false
	var offset:=source-z.position
	if absf(offset.y)>8. or offset.length_squared()>radius*radius:return false
	var fresh:=not z.has_meta("heard")
	if fresh:
		z.path_timer=0.
		if z.has_meta("goal"):z.remove_meta("goal")
	z.set_meta("heard",source)
	z.set_meta("search_left",clampf(offset.length()/maxf(.1,z.t.speed)+3.,5.,22.))
	return fresh

static func clear_sight(z:Zombie,pp:Vector3,crouched:bool)->bool:
	var eye:=z.position+Vector3.UP*minf(z.t.height*.8,1.55)
	var chest:=pp+Vector3.UP*(.75 if crouched else 1.25)
	var query:=PhysicsRayQueryParameters3D.create(eye,chest,1|PineForestBase.GROUND)
	return z.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

# Three nearby day roamers share a circuit. Keep their starting offsets
# so they do not all converge on a single point. Never cross an impassable gap.
static func patrol(group:Array,nav:RID)->bool:
	if group.size()!=3:return false
	var stops:=PackedVector3Array()
	for member in group:stops.append(member.position)
	for i in 3:
		var dest:=stops[(i+1)%3]
		if stops[i].distance_to(dest)>36.:return false
		var route:=NavigationServer3D.map_get_path(nav,stops[i],dest,true)
		if route.is_empty() or route[-1].distance_to(dest)>1.5:return false
	for i in 3:
		group[i].set_meta("patrol",stops)
		group[i].set_meta("patrol_next",(i+1)%3)
	return true

static func tick(z:Zombie, delta: float, pp: Vector3, nav_map: RID, lose_range: float, crouched:=false) -> String:
	var dist: = Vector2(z.position.x, z.position.z).distance_to(Vector2(pp.x, pp.z))
	var outside:=outdoor(z)
	var same_floor:bool=not outside or absf(z.position.y-pp.y)<3.5
	if z.has_meta("nest"):
		if dist < lose_range and same_floor:
			if not outside:return "chase"
			# Limit sight tests to five per second during a pursuit.
			var sight_left:=float(z.get_meta("sight_left",0.))-delta
			if sight_left>0.:
				z.set_meta("sight_left",sight_left)
				return "chase"
			if clear_sight(z,pp,crouched):
				z.set_meta("last_seen",pp)
				z.set_meta("sight_left",.2)
				return "chase"
		z.remove_meta("nest")
		if outside:
			var last:Vector3=z.get_meta("last_seen",z.position)
			forget(z)
			z.windup_t=0.
			if z.attack_ring:z.attack_ring.visible=false
			if dist<lose_range:hear(z,last,lose_range)
		if z.has_meta("goal"):
			z.remove_meta("goal")
	elif (same_floor and dist < float(z.get_meta("aggro", AGGRO))*(.55 if crouched and outside else 1.)
			and (not outside or clear_sight(z,pp,crouched))):
		forget(z)
		z.path_timer=0.
		z.set_meta("nest", true)
		if outside:
			z.set_meta("last_seen",pp)
			z.set_meta("sight_left",.2)
		return "notice"
	if z.has_meta("heard"):
		var source:Vector3=z.get_meta("heard")
		var left:=float(z.get_meta("search_left",0.))-delta
		if left>0 and z.position.distance_squared_to(source)>1.44:
			z.set_meta("search_left",left)
			z.steer(source,delta,nav_map)
			z.play("walk",z.t.speed/1.1)
			return "investigate"
		forget(z)
		z.set_meta("wait",2.)
		z.path_timer=0.
	var home: Vector3 = z.get_meta("home", z.position)
	var wait: float = z.get_meta("wait", 0.0) - delta
	if wait > 0:
		z.set_meta("wait", wait)
		z.play("walk", 0.0)
		return "wander"
	if not z.has_meta("goal") and z.has_meta("patrol"):
		var stops:PackedVector3Array=z.get_meta("patrol")
		z.set_meta("goal",stops[int(z.get_meta("patrol_next"))])
		z.path_timer=0.
	if not z.has_meta("goal"):
		var a: = randf() * TAU
		z.set_meta("goal", home + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, WANDER))
	var goal: Vector3 = z.get_meta("goal")
	if Vector2(goal.x, goal.z).distance_to(Vector2(z.position.x, z.position.z)) < 1.0:
		z.remove_meta("goal")
		if z.has_meta("patrol"):
			z.set_meta("patrol_next",(int(z.get_meta("patrol_next"))+1)%3)
		z.set_meta("wait", randf_range(1.5, 5.0))
		z.play("walk", 0.0)
		return "wander"
	# Patrol stops do not move. Keep a valid route until the waypoint
	# changes or the navigation map is rebuilt, instead of querying every 0.6s.
	if z.has_meta("patrol"):
		var revision:=NavigationServer3D.map_get_iteration_id(nav_map)
		if int(z.get_meta("patrol_revision",-1))!=revision:
			z.path_timer=0.
			z.set_meta("patrol_revision",revision)
		elif z.path_timer>0. and z.path_i<z.path.size() and z.path[-1].distance_to(goal)<1.:
			z.path_timer=maxf(z.path_timer,delta+.1)
	z.steer(goal, delta, nav_map)
	z.play("walk", 0.45)
	return "wander"
