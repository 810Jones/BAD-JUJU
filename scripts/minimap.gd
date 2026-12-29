class_name Minimap
extends Control


const ZOMBIE_RANGE: = 90.0
const C_FRAME: = Color(0.05, 0.05, 0.06, 0.92)
const C_GROUND: = Color(0.18, 0.28, 0.18)
const C_ROAD: = Color(0.78, 0.74, 0.62)
const C_BUILDING: = Color(0.12, 0.11, 0.12)
const C_EDGE: = Color(0.25, 0.95, 0.4, 1)
const C_CAMP: = Color(1.0, 0.82, 0.25)
const C_STORE: = Color(1.0, 0.92, 0.35)
const C_INK: = Color(0.04, 0.03, 0.02)
const C_ZOMBIE: = Color(1.0, 0.28, 0.18)
const C_PLAYER: = Color(0.95, 0.98, 1.0)
const C_LABEL: = Color(0.95, 0.95, 0.9, 0.95)


const ICONS: = {"shop": "store"}

var player_pos: = Vector3.ZERO
var player_yaw: = 0.0
var zombie_positions: PackedVector3Array = []
var searching:=PackedByteArray()
var zombie_range: = ZOMBIE_RANGE
var markers: Array = []
var supply_route:=PackedVector3Array()
var _last_query:=Vector3.INF
var supply_target:=Vector3.INF:
	set(value):
		supply_target=value
		supply_route.clear()
		_last_query=Vector3.INF
		queue_redraw()
var env_run: Dictionary = {}


func _round_span() -> float:
	return 62.0 if below else 170.0
const C_GLOW: = Color(0.4, 1.0, 0.45)
const MASK: = "\nshader_type canvas_item;\nuniform vec2 centre = vec2(64.0);\nuniform float radius = 60.0;\nvarying vec2 local;\nvoid vertex() { local = VERTEX; }\nvoid fragment() {\n\tfloat d = length(local - centre);\n\tCOLOR.a *= 1.0 - smoothstep(radius - 1.0, radius + 0.5, d);\n}\n"












func _round_mask() -> ShaderMaterial:
	var sh: = Shader.new()
	sh.code = MASK
	var m: = ShaderMaterial.new()
	m.shader = sh
	return m


func _init() -> void :
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = _round_mask()


func set_span(d: float) -> void :
	custom_minimum_size = Vector2(d, d)
	size = custom_minimum_size
	queue_redraw()


func _box() -> Vector2:
	var s: = size
	if s.x < 8.0 or s.y < 8.0:
		return custom_minimum_size
	return s





func _rel_to_map(rel: Vector2) -> Vector2:
	var a: = - (player_yaw + PI)
	var ca: = cos(a)
	var sa: = sin(a)
	return Vector2(rel.x * ca - rel.y * sa, rel.x * sa + rel.y * ca)


var park_view:SubViewport
const MAP_SPAN := 540.0
var map_span := MAP_SPAN
var below := false
var map_center := MAP_CENTER
const MAP_CENTER := PineForestBase.MAP_OFFSET + Vector3(139,14,229)

func bind_forest(land:Land) -> void:
	if park_view: return
	park_view=SubViewport.new()
	park_view.size=Vector2i(768,768)
	park_view.own_world_3d=true
	park_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(park_view)
	var eye:=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=map_span
	eye.position=Vector3.UP*260
	eye.far=600
	eye.rotation.x=-PI/2
	eye.environment=Environment.new()
	eye.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	eye.environment.ambient_light_color=Color.WHITE
	eye.environment.ambient_light_energy=1.35
	park_view.add_child(eye)
	var sun := DirectionalLight3D.new()
	sun.name = "ContourLight"
	sun.rotation_degrees = Vector3(-32,62,0)
	sun.light_energy = 1.4
	sun.visible = false
	park_view.add_child(sun)
	# The same ground and water, once each, at three metres a step.
	for mat:ShaderMaterial in [land.soil,land.water]:
		var surface := MeshInstance3D.new()
		surface.mesh = Land.grid(540,3,false)
		var ink:ShaderMaterial = mat.duplicate()
		ink.set_shader_parameter("origin",PineForestBase.MAP_OFFSET-MAP_CENTER)
		surface.material_override = ink
		surface.position = Vector3(-270,PineForestBase.MAP_OFFSET.y-MAP_CENTER.y,-270)
		surface.custom_aabb = AABB(Vector3(0,-40,0),Vector3(540,240,540))
		park_view.add_child(surface)
	eye.make_current()
	eye.look_at(Vector3.ZERO, Vector3.FORWARD)
	eye.force_update_transform()
	await get_tree().process_frame
	park_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func select_region(ravine:bool) -> void:
	if not park_view or below == ravine: return
	below = ravine
	const Farangi=preload("res://way/farangi.gd")
	map_center = Farangi.WRECK.lerp(Farangi.LAIR,.5) if below else MAP_CENTER
	map_span = 160.0 if below else MAP_SPAN
	var eye := park_view.get_camera_3d()
	eye.position = Vector3(map_center.x-MAP_CENTER.x,260,map_center.z-MAP_CENTER.z)
	park_view.get_camera_3d().size = map_span
	park_view.get_node("ContourLight").visible = below
	park_view.get_camera_3d().environment.ambient_light_energy = .65 if below else 1.35
	park_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func _map_rect() -> Rect2:
	if park_view:
		return Rect2(Vector2(map_center.x,map_center.z)-Vector2.ONE*map_span*.5,Vector2.ONE*map_span)
	return EnvMinimap.bounds()

func _to_map(p: Vector3) -> Vector2:
	var box: = _box()
	return box * 0.5 + _rel_to_map(Vector2(p.x, p.z) - Vector2(player_pos.x, player_pos.z)) * box.x / _round_span()


func zone_icons() -> Array:
	var out: = []
	var box: = _box()
	for zone in ICONS:
		var at: = _to_map(MapLayout.ZONES[zone].center)
		if Rect2(Vector2.ZERO, box).grow(-6).has_point(at):
			out.append({"kind": ICONS[zone], "at": at})
	var camp: = _to_map(Omj.CAMP)
	if Rect2(Vector2.ZERO, box).grow(-6).has_point(camp):
		out.append({"kind": "camp", "at": camp})
	return out


func _draw() -> void :
	var box: = _box()
	material.set_shader_parameter("centre", box * 0.5)
	material.set_shader_parameter("radius", box.x * 0.5)
	draw_rect(Rect2(Vector2.ZERO, box), C_FRAME)
	var safe: Rect2 = _map_rect()
	var tl: = _to_map(Vector3(safe.position.x, 0, safe.position.y))
	var br: = _to_map(Vector3(safe.end.x, 0, safe.end.y))
	if park_view:
		var center:=_to_map(map_center)
		var span:=map_span*box.x/_round_span()
		# Keep vertices in control coordinates so the watch mask clips around
		# the player instead of clipping around the moving texture origin.
		var uv := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		var corners := PackedVector2Array()
		for corner in uv:
			corners.append(center + _rel_to_map((corner-Vector2.ONE*.5)*span))
		draw_polygon(corners,PackedColorArray([Color.WHITE]),uv,park_view.get_texture())
		var fringe:=_to_map(PineForestBase.MAP_OFFSET+Vector3(-75,0,300))
		draw_string_outline(ThemeDB.fallback_font,fringe,"Swamp",HORIZONTAL_ALIGNMENT_LEFT,-1,11,3,C_INK)
		draw_string(ThemeDB.fallback_font,fringe,"Swamp",HORIZONTAL_ALIGNMENT_LEFT,-1,11,C_LABEL)
	else:
		var jobs: Rect2 = MapLayout.SAFE_RECT
		var ja: = _to_map(Vector3(jobs.position.x, 0, jobs.position.y))
		for f in EnvMinimap.region_fills():
			var ra: = _to_map(Vector3(f.rect.position.x, 0, f.rect.position.y))
			draw_rect(Rect2(ra, _to_map(Vector3(f.rect.end.x, 0, f.rect.end.y)) - ra), f.color)
		draw_rect(Rect2(ja, _to_map(Vector3(jobs.end.x, 0, jobs.end.y)) - ja), C_GROUND)
		for seg in MapLayout.ROADS:
			draw_line(_to_map(Vector3(seg[0].x, 0, seg[0].y)), _to_map(Vector3(seg[1].x, 0, seg[1].y)), C_ROAD, 3)
		for b in MapLayout.building_rects(false):
			var a: = _to_map(Vector3(b.position.x, 0, b.position.y))
			var e: = _to_map(Vector3(b.end.x, 0, b.end.y))
			draw_rect(Rect2(a, (e - a).max(Vector2(3, 3))), C_BUILDING)
		for b in EnvMinimap.home_rects():
			var a: = _to_map(Vector3(b.position.x, 0, b.position.y))
			draw_rect(Rect2(a, (_to_map(Vector3(b.end.x, 0, b.end.y)) - a).max(Vector2(3, 3))), C_BUILDING)
		for seg in EnvMinimap.edges():
			draw_line(_to_map(Vector3(seg[0].x, 0, seg[0].y)), _to_map(Vector3(seg[1].x, 0, seg[1].y)), C_EDGE, 2.4)
		for icon in EnvMinimap.site_icons(env_run):
			var at: = _to_map(icon.pos)
			var c: Color = EnvMinimap.C_SITE if icon.open else EnvMinimap.C_SITE_LOCKED
			draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), C_INK)
			draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), c)
		for icon in zone_icons():
			_draw_icon(icon.kind, icon.at)
	for i in zombie_positions.size():
		var zp:=zombie_positions[i]
		if zp.distance_squared_to(player_pos)>zombie_range*zombie_range:continue
		var dot:=_to_map(zp)
		if i<searching.size() and searching[i]:
			draw_circle(dot,4.5,C_INK)
			draw_arc(dot,3.2,0,TAU,16,Color("ffda60"),1.8)
		else:
			draw_circle(dot,3.4,C_ZOMBIE)
			draw_arc(dot,3.4,0,TAU,12,C_INK,1)
	for m in markers:
		var mp: = _to_map(m.pos)
		draw_arc(mp, 7, 0, TAU, 20, m.color, 2.4)
		draw_circle(mp, 3.0, m.color)
	var me: = _to_map(player_pos)
	if supply_target!=Vector3.INF and below==cache_below(supply_target):
		_draw_supply_route(me,box.x*.5-15.)
	if zombie_range < ZOMBIE_RANGE:
		draw_arc(me, zombie_range * (br.x - tl.x) / maxf(1.0, safe.size.x), 0, TAU, 32, Color(0.85, 0.85, 0.85, 0.4), 1.2)
	var fwd: = Vector2(0, -1)
	var side: = Vector2(fwd.y, - fwd.x)
	var arrow: = PackedVector2Array([me + fwd * 9, me - fwd * 5 + side * 5.5, me - fwd * 2, me - fwd * 5 - side * 5.5])
	draw_colored_polygon(arrow, C_PLAYER)
	arrow.append(arrow[0])
	draw_polyline(arrow, C_INK, 1.4)
	_draw_compass(box)


func _draw_icon(kind: String, at: Vector2) -> void :
	var font: = get_theme_default_font()
	match kind:
		"camp":
			var roof: = PackedVector2Array([at + Vector2(-7, -1), at + Vector2(0, -8), at + Vector2(7, -1)])
			draw_rect(Rect2(at + Vector2(-7, -2), Vector2(14, 10)).grow(1), C_INK)
			draw_colored_polygon(PackedVector2Array([roof[0] + Vector2(-1, 1), roof[1] + Vector2(0, -1.5), roof[2] + Vector2(1, 1)]), C_INK)
			draw_rect(Rect2(at + Vector2(-5, -2), Vector2(10, 8)), C_CAMP)
			draw_colored_polygon(roof, C_CAMP)
			draw_string(font, at + Vector2(-16, 18), "Camp", HORIZONTAL_ALIGNMENT_LEFT, 40, 11, C_LABEL)
		"store":
			draw_circle(at, 8, C_INK)
			draw_circle(at, 7, C_STORE)
			draw_string(font, at + Vector2(-5, 5), "$", HORIZONTAL_ALIGNMENT_CENTER, 12, 13, C_INK)
			draw_string(font, at + Vector2(-16, 20), "Store", HORIZONTAL_ALIGNMENT_LEFT, 40, 11, C_LABEL)



func _draw_compass(box: Vector2) -> void :
	var c: = box * 0.5
	var r: = box.x * 0.5
	draw_arc(c, r * 0.55, 0, TAU, 48, Color(C_GLOW, 0.18), 1.0)
	for i in 24:
		var a: = TAU * i / 24.0
		var dir: = Vector2(sin(a), - cos(a))
		var l: = 7.0 if i % 6 == 0 else 3.5
		draw_line(c + dir * (r - 2.0), c + dir * (r - 2.0 - l), Color(C_GLOW, 0.75 if i % 6 == 0 else 0.4), 1.6)
	draw_arc(c, r - 1.5, 0, TAU, 64, Color(0.02, 0.05, 0.03, 0.9), 3.0)
	draw_arc(c, r - 3.0, 0, TAU, 64, Color(C_GLOW, 0.95), 2.0)

	var tip: = c + Vector2(0, - (r - 4.0))
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4.5, 8.0), tip + Vector2(4.5, 8.0)]), C_GLOW)
	var font: = get_theme_default_font()
	var fs: = 13 if r > 70.0 else 11
	for card in [["N", Vector2(0, -1)], ["E", Vector2(1, 0)], ["S", Vector2(0, 1)], ["W", Vector2(-1, 0)]]:
		var d: = _rel_to_map(card[1])
		if d.length_squared() < 0.0001:
			continue
		d = d.normalized()
		var at: = c + d * (r - 16.0)
		var col: = C_GLOW if card[0] == "N" else Color(C_GLOW, 0.7)
		draw_string_outline(font, at + Vector2(-5, 5), card[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
		draw_string(font, at + Vector2(-5, 5), card[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

static func cache_below(at:Vector3)->bool:
	const Ravine=preload("res://way/farangi.gd")
	return at.y-PineForestBase.MAP_OFFSET.y<38. and Ravine.contains_point(at)

func update_supply_route(nav:RID)->void:
	if supply_target==Vector3.INF or cache_below(supply_target)!=below:return
	if not nav.is_valid() or NavigationServer3D.map_get_iteration_id(nav)==0:return
	# Advance along the current route. A long park-wide search only runs
	# when a pin changes, or when the player strays off the route.
	while supply_route.size()>1:
		var next:=supply_route[1]
		var closest:=Geometry3D.get_closest_point_to_segment(player_pos,supply_route[0],next)
		if closest.distance_to(next)<.65 and player_pos.distance_to(next)<3.:
			supply_route.remove_at(0)
			continue
		if closest.distance_to(player_pos)<4.:
			supply_route[0]=closest
			return
		break
	if player_pos.distance_to(_last_query)<4.:return
	_last_query=player_pos
	supply_route=PineForestBase.route(nav,player_pos,supply_target)
	if supply_route.size()<2 or supply_route[-1].distance_to(supply_target)>2.5 or supply_route[0].distance_to(player_pos)>4.:
		supply_route.clear()

func _draw_supply_route(me:Vector2,radius:float)->void:
	var cyan:=Color("55e6ea")
	var pin:=_to_map(supply_target)
	var previous:=me
	for point in supply_route:
		var next:=_to_map(point)
		if next.distance_to(me)>radius:
			var t:=Geometry2D.segment_intersects_circle(previous,next,me,radius)
			pin=previous.lerp(next,t) if t>=0. else me+(next-me).limit_length(radius)
			draw_line(previous,pin,cyan,2.)
			break
		draw_line(previous,next,cyan,2.)
		previous=next
	# A direct bearing remains available where the navigation mesh ends.
	pin=me+(pin-me).limit_length(maxf(0.,radius))
	draw_circle(pin,6.,C_INK)
	draw_arc(pin,4.,0,TAU,18,cyan,2.5)
	if pin.distance_to(me)>=radius-1.:
		draw_line(pin,pin+me.direction_to(pin)*8.,cyan,2.5)
