class_name Player
extends CharacterBody3D

const SPEED: = 4.0
# Metres per second gained or lost each second. Slow enough for the legs to keep up.
const SPEED_UP: = 16.0
const SLOW_DOWN: = 20.0
# On stairs and rough ground every edge takes speed away, so push off harder there.
const PUSH_OFF: = 24.0
# How quickly the body turns towards where it is going, and towards a target.
const TURN: = 10.0
const TURN_TO_TARGET: = 14.0
const LEAN_TURN: = 0.14
const LEAN_SPEED: = 0.08
var speed_mult: = 1.0
const AIM_RANGE: = 16.0

var avatar: GameCharacter
var model: Node3D
var in_radiation: = false
var in_dead_zone: = false

var motion: = Locomotion.new()



const GRAVITY: = 20.0
const MAX_FALL: = 30.0
const FLOOR_SNAP: = 0.6
# Rocks and roots up to this height are stepped over instead of stopping the player.
const STEP_UP: = 0.45
const STUCK_STEP_UP: = 0.9
# A blocked player restarts from rest every frame, so this stays below one frame of acceleration.
const PUSHING: = 0.1
var _blocked_t: = 0.0
var _blocked_at: = Vector3.INF
var fall_speed: = 0.0
# Frames left in which the body faces a target instead of the way it moves.
var _facing: = 0
var _asked := Vector3.ZERO
var _covered := Vector3.ZERO
var _snagged: = false
var _lean: = Vector2.ZERO


func _init() -> void :
	collision_layer = 4
	collision_mask = 1
	var shape: = CollisionShape3D.new()
	var capsule: = CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	floor_snap_length = FLOOR_SNAP


func setup() -> void :
	avatar = GameCharacter.new()
	add_child(avatar)
	if has_meta("agent_jones"): avatar.set_meta("agent_jones",true)
	avatar.setup()
	model = avatar.model


func apply_look(look: Variant) -> void :
	avatar.apply_look(look)
	model = avatar.model
	WornVisuals.refresh(self)


func play(anim_name: String, speed: = 1.0) -> void :
	avatar.play(anim_name, speed)



func set_talk(mode: String) -> void :
	if avatar:
		avatar.set_talk(mode)



func move(dir: Vector2, delta: float) -> bool:

	if get_parent() and get_parent().has_meta("forest_lock"):
		velocity = Vector3.ZERO
		_lean_into(0.0, 0.0, delta)
		return false

	var d := dir.limit_length() if dir.is_finite() and dir.length()>0.05 else Vector2.ZERO
	var yaw: = rotation.y
	_facing = maxi(_facing - 1, 0)
	if d != Vector2.ZERO and _facing == 0 and not (avatar and avatar.pose and avatar.pose.action in ["light","heavy"]):
		rotation.y = lerp_angle(rotation.y,atan2(d.x,d.y),1.0-exp(-TURN*delta))
	var target := Vector3(d.x,0,d.y)*SPEED*speed_mult*motion.speed_factor()
	# Walking uphill covers less ground than it asks for. Speeding up from what was covered would
	# lose that share again on every step, down to a crawl, so speed up from what was asked.
	var pace := _asked if velocity==_covered else Vector3(velocity.x,0,velocity.z)
	var flat := pace.move_toward(target,(SLOW_DOWN if d==Vector2.ZERO else (PUSH_OFF if _snagged else SPEED_UP))*delta)
	_lean_into(angle_difference(yaw,rotation.y)/maxf(delta,0.001),flat.length()-Vector2(velocity.x,velocity.z).length(),delta)
	if flat.is_zero_approx() and is_on_floor() and fall_speed==0:
		velocity=Vector3.ZERO
		return false
	_step(flat,delta)
	return velocity.length()>0.05


# Tip the body into a turn, forward when picking up speed and back when braking.
func _lean_into(yaw_rate: float, gain: float, delta: float) -> void :
	if avatar == null:
		return
	var pace: = clampf(velocity.length() / SPEED, 0.0, 1.5)
	var want: = Vector2(signf(gain) * LEAN_SPEED if absf(gain) > 0.05 else 0.0, clampf( - yaw_rate * 0.04 * pace, -LEAN_TURN, LEAN_TURN))
	_lean = _lean.lerp(want, 1.0 - exp(-9.0 * delta))
	avatar.rotation.x = _lean.x
	avatar.rotation.z = _lean.y


func _step(flat: Vector3, delta: float) -> void :
	var dt: = delta if delta > 0.0 and is_finite(delta) else 1.0 / 60.0
	if is_on_floor():
		fall_speed = 0.0
	else:
		fall_speed = minf(fall_speed + GRAVITY * dt, MAX_FALL)
	var start := position
	velocity = flat + Vector3.DOWN * fall_speed
	if is_inside_tree():
		move_and_slide()
		var travelled := Vector2(position.x-start.x,position.z-start.z).length()
		_snagged = travelled < flat.length() * dt * 0.8
		# Count time spent pushing without getting anywhere, small slides included.
		if flat.length() < PUSHING or position.distance_to(_blocked_at) > 0.35:
			_blocked_at = position
			_blocked_t = 0.0
		else:
			_blocked_t += dt
		# Wedged between two steep rocks there is contact but no floor.
		var held := is_on_floor() or (get_slide_collision_count()>0 and absf(position.y-start.y)<.01)
		if held and travelled<flat.length()*dt*.35:
			_step_up(flat,dt)
	else:
		position += velocity * dt
	if is_on_floor():
		fall_speed = 0.0

	if position.y < -40.0 or not is_finite(position.y):
		position.y = 0.0
		fall_speed = 0.0
	velocity = ((position-start)/dt).slide(Vector3.UP).limit_length(flat.length())
	_covered = velocity
	_asked = flat if is_on_floor() and not is_on_wall() else velocity



func _step_up(flat: Vector3, dt: float) -> void :
	if flat.length() < PUSHING:
		return
	# After a moment without progress, also look for a way out to either side.
	var stuck: = _blocked_t > 0.4
	var lift: = STUCK_STEP_UP if stuck else STEP_UP
	var heading: = flat.normalized()
	for turn in ([0.0, 0.6, -0.6, 1.2, -1.2] if stuck else [0.0]):
		for reach in ([0.7, 1.0, 0.45] if stuck else [0.15, 0.3, 0.45, 0.7]):
			var ahead: Vector3 = heading.rotated(Vector3.UP, turn) * maxf(flat.length() * dt, reach)
			if _place_over(ahead, lift, stuck):
				return


# Sweeping the capsule fails while it touches rocks on both sides, so test the
# landing spot itself. The sight line keeps this from passing through a wall.
func _place_over(ahead: Vector3, lift: float, steep: bool) -> bool:
	var space: = get_world_3d().direct_space_state
	var chest: = global_position + Vector3.UP * 1.2
	var spot: = global_position + ahead + Vector3.UP * lift
	var sight: = PhysicsRayQueryParameters3D.create(chest, spot + Vector3.UP * 1.2, collision_mask, [get_rid()])
	if not space.intersect_ray(sight).is_empty():
		return false
	var body: CollisionShape3D = get_child(0)
	var room: = PhysicsShapeQueryParameters3D.new()
	room.shape = body.shape
	room.transform = Transform3D(Basis.IDENTITY, spot + body.position)
	room.collision_mask = collision_mask
	room.exclude = [get_rid()]
	if not space.intersect_shape(room, 1).is_empty():
		return false
	var hit: = KinematicCollision3D.new()
	if not test_move(Transform3D(global_basis, spot), Vector3.DOWN * lift * 2.0, hit):
		return false
	if not steep and hit.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return false
	var landing: = spot + hit.get_travel()
	# Getting unstuck must not become a way to climb cliffs.
	if landing.y > global_position.y + STEP_UP:
		return false
	global_position = landing
	return true


func under_open_ground() -> bool:
	if not is_inside_tree():
		return false
	var p: = position + Vector3.UP * 0.5
	for n in get_tree().get_nodes_in_group("map_underground"):
		var box: Variant = n.get_meta("box", null)
		if box is AABB and (box as AABB).has_point(p):
			return true
	return false



# Sideways and forward speed as the animation should show it. A body that turns
# towards where it goes always steps forward; only facing a target makes it sidestep.
func local_velocity() -> Vector2:
	if _facing == 0:
		return Vector2(0, velocity.length())
	var r: = rotation.y
	var fwd: = Vector3(sin(r), 0, cos(r))
	var right: = Vector3( - cos(r), 0, sin(r))
	return Vector2(velocity.dot(right), velocity.dot(fwd))




func strafe_face(target: Variant) -> bool:
	if target == null or motion.sprinting or motion.in_deep_water() or motion.downed or motion.dead:
		return false
	turn_to(target)
	return true


# Call every frame to keep facing a point. Use face() to snap there at once.
func turn_to(p: Vector3) -> void :
	_facing = 2
	var d: = p - position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-TURN_TO_TARGET * get_process_delta_time()))


func face(p: Vector3) -> void :
	var d: = p - position
	if d.length() > 0.01:
		rotation.y = atan2(d.x, d.z)
