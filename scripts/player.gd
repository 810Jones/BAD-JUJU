class_name Player
extends CharacterBody3D

const SPEED: = 4.0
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
var fall_speed: = 0.0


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
		return false

	var d := dir.limit_length() if dir.is_finite() and dir.length()>0.05 else Vector2.ZERO
	if d != Vector2.ZERO and not (avatar and avatar.pose and avatar.pose.action in ["light","heavy"]):
		rotation.y = lerp_angle(rotation.y,atan2(d.x,d.y),1.0-exp(-24.0*delta))
	var target := Vector3(d.x,0,d.y)*SPEED*speed_mult*motion.speed_factor()
	var flat := Vector3(velocity.x,0,velocity.z).move_toward(target,(35.0 if d==Vector2.ZERO else 24.0)*delta)
	if flat.is_zero_approx() and is_on_floor() and fall_speed==0:
		velocity=Vector3.ZERO
		return false
	_step(flat,delta)
	return velocity.length()>0.05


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



func _step_up(flat: Vector3, dt: float) -> void :
	if flat.length() < 0.5:
		return
	var up: = Vector3.UP * STEP_UP
	var from: = global_transform
	if test_move(from, up):
		return
	from.origin += up
	for reach in [0.15, 0.3, 0.45, 0.7]:
		var ahead: Vector3 = flat.normalized() * maxf(flat.length() * dt, reach)
		if test_move(from, ahead):
			return
		var landing: = from.translated(ahead)
		var hit: = KinematicCollision3D.new()
		if test_move(landing, - up * 2.0, hit) and hit.get_normal().angle_to(Vector3.UP) <= floor_max_angle:
			global_position = landing.origin + hit.get_travel()
			return


func under_open_ground() -> bool:
	if not is_inside_tree():
		return false
	var p: = position + Vector3.UP * 0.5
	for n in get_tree().get_nodes_in_group("map_underground"):
		var box: Variant = n.get_meta("box", null)
		if box is AABB and (box as AABB).has_point(p):
			return true
	return false



func local_velocity() -> Vector2:
	var r: = rotation.y
	var fwd: = Vector3(sin(r), 0, cos(r))
	var right: = Vector3( - cos(r), 0, sin(r))
	return Vector2(velocity.dot(right), velocity.dot(fwd))




func strafe_face(target: Variant) -> bool:
	if target == null or motion.sprinting or motion.in_deep_water() or motion.downed or motion.dead:
		return false
	face(target)
	return true


func face(p: Vector3) -> void :
	var d: = p - position
	if d.length() > 0.01:
		rotation.y = atan2(d.x, d.z)
