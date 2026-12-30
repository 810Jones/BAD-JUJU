class_name PlayHud
extends Control
# Everything drawn over the world while playing. One owner and one layout pass, so
# nothing else should place a control on the play screen.
#
#   top left      objective (phones: life and spirit above it)
#   top right     map, with the time to nightfall and cash below
#   top middle    short notices only: area name, nightfall warning, machine
#   bottom left   life, spirit and quick items (phones: movement stick)
#   bottom right  weapon and ammo (phones: attack, with moves around it)
#   bottom middle the action prompt and passing messages

const GLOW := Color(0.42, 1.0, 0.48)
const TEXT := Color(0.93, 0.96, 0.9)
const MUTED := Color(0.72, 0.8, 0.7)
const LIFE := Color(0.86, 0.16, 0.12)
const SPIRIT := Color(0.36, 0.84, 0.4)
const WARN := Color(1.0, 0.74, 0.32)
const DANGER := Color(1.0, 0.42, 0.34)
const INK := Color(0.015, 0.035, 0.022, 0.72)
const FieldDefenses := preload("res://scripts/field_defenses.gd")
const FONT := preload("res://assets/fonts/ProtestRevolution-Regular.ttf")
const ICON_DIR := "res://assets/ui/hud/"
const MELEE_ICONS := {
	"kitchen_knife": "kitchen_knife", "machete": "machete", "axe": "axe", "shovel": "axe",
	"sledgehammer": "axe", "crowbar": "crowbar",
}
# The buttons a player may move from Settings.
const PAD_ICONS := {"fire": "bat", "jump": "jump", "crouch": "crouch", "sprint": "sprint", "reload": "reload", "swap": "pistol", "interact": "emote"}
const PAD_SIZES := {"fire": Vector2(84, 84), "jump": Vector2(54, 54), "crouch": Vector2(54, 54), "sprint": Vector2(54, 54), "reload": Vector2(54, 54), "swap": Vector2(54, 54), "interact": Vector2(104, 46)}
# How each action sits around the attack button: distance and angle.
const ARC := {"fire": Vector2(0, 0), "jump": Vector2(92, 180), "reload": Vector2(92, 225), "swap": Vector2(92, 270), "sprint": Vector2(154, 180), "crouch": Vector2(150, 204)}
const PREVIEW_VIEW := Vector2(844, 390)
const COMPASS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const AREA_SECONDS := 3.2
const LOW := 0.3

static var _icons := {}


static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		_icons[name] = load(ICON_DIR + name + ".png")
	return _icons[name]


static func weapon_icon(d: Dictionary, melee: bool) -> Texture2D:
	if melee:
		return icon(MELEE_ICONS.get(str(d.get("melee", "bat")), "bat"))
	var gun := str(d.get("gun", "pistol"))
	return icon(gun if gun in ["pistol", "revolver", "shotgun", "smg", "rifle", "hunting_rifle"] else "pistol")


static func box(edge := Color(GLOW, 0.0), radius := 6, bg := INK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1 if edge.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	return s


# A tap target with a picture. Round for actions, a rounded tile for items.
class Pad extends Button:
	var picture: Texture2D
	var badge := ""
	var key := ""
	var caption := ""
	var lit := false
	var alarm := false
	var strong := false
	var is_round := true

	func _init(pic: String, on_press := Callable(), as_round := true) -> void:
		picture = PlayHud.icon(pic) if pic != "" else null
		is_round = as_round
		focus_mode = Control.FOCUS_NONE
		for n in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(n, StyleBoxEmpty.new())
		if on_press.is_valid():
			pressed.connect(on_press)

	func show_state(new_badge: String, new_lit := false, new_alarm := false) -> void:
		if badge == new_badge and lit == new_lit and alarm == new_alarm:
			return
		badge = new_badge
		lit = new_lit
		alarm = new_alarm
		queue_redraw()

	func set_picture(pic: Texture2D) -> void:
		if picture != pic:
			picture = pic
			queue_redraw()

	func _draw() -> void:
		var down := is_pressed() or lit
		var edge := PlayHud.DANGER if alarm else PlayHud.GLOW
		var bg := Color(0.08, 0.3, 0.12, 0.85) if down else PlayHud.INK
		var radius := int(minf(size.x, size.y) * 0.5) if is_round else 8
		var style := PlayHud.box(Color(edge, 1.0 if down else (0.75 if strong else 0.38)), radius, bg)
		style.set_border_width_all(2 if strong or down else 1)
		style.anti_aliasing_size = 0.6
		draw_style_box(style, Rect2(Vector2.ZERO, size))
		var ink := Color(PlayHud.TEXT, 0.35 if disabled else 1.0)
		var font := get_theme_default_font()
		if caption != "":
			var lead := 14.0
			if picture:
				var s := size.y * 0.44
				_picture(Rect2(12, (size.y - s) * 0.5, s, s), ink)
				lead = 20.0 + s
			var fs := 15
			draw_string(font, Vector2(lead, size.y * 0.5 + fs * 0.36), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - lead - 8, fs, ink)
			return
		var room := size * (0.56 if is_round else 0.54)
		var at := (size - room) * 0.5
		if badge != "" and strong:
			at.y -= size.y * 0.11
		if picture:
			_picture(Rect2(at, room), Color(edge, 1.0) if alarm else ink)
		if badge != "":
			if strong:
				var fs := int(size.y * 0.19)
				draw_string(font, Vector2(0, size.y * 0.83), badge, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, PlayHud.DANGER if alarm else ink)
			else:
				_corner(font, badge, size - Vector2(5, 5), true, PlayHud.DANGER if alarm else PlayHud.GLOW, 13)
		if key != "":
			_corner(font, key, Vector2(5, 14), false, PlayHud.MUTED, 12)

	func _corner(font: Font, words: String, at: Vector2, right: bool, color: Color, fs: int) -> void:
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := at - Vector2(w if right else 0.0, 0)
		draw_string_outline(font, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
		draw_string(font, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

	func _picture(room: Rect2, color: Color) -> void:
		var k := minf(room.size.x / picture.get_width(), room.size.y / picture.get_height())
		if picture.get_width() > picture.get_height():
			k = room.size.x * 1.25 / picture.get_width()
		var s := picture.get_size() * k
		draw_texture_rect(picture, Rect2(room.position + (room.size - s) * 0.5, s), false, color)


# Life and spirit. The pale strip behind life shows what the last hit took.
class Vitals extends Control:
	var hp := 100.0
	var max_hp := 100.0
	var spirit := 100.0
	var armor := 0.0
	var trail := 100.0
	var recovery_seconds:=0
	var calm := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		trail = maxf(hp, move_toward(trail, hp, delta * max_hp * 0.45))
		queue_redraw()

	func low() -> bool:
		return hp / maxf(1.0, max_hp) < PlayHud.LOW

	func _draw() -> void:
		var big := size.y * 0.42
		var pulse := 0.0 if calm or not low() else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
		draw_style_box(PlayHud.box(Color(PlayHud.DANGER, 0.9 * pulse)), Rect2(Vector2.ZERO, size))
		var pad := 8.0
		var ico := size.y * 0.34
		var fs := int(size.y * 0.36)
		var num_w := fs * 2.0
		var x := pad + ico + 7.0
		var w := size.x - x - num_w - pad
		var y1 := size.y * 0.32
		var y2 := size.y * 0.74
		var life := Color("65ccec") if recovery_seconds>0 else PlayHud.LIFE.lightened(0.35 * pulse)
		_icon("heart", Vector2(pad, y1 - ico * 0.5), ico, life.lightened(0.15))
		_icon("spirit", Vector2(pad + 1, y2 - ico * 0.45), ico * 0.9, PlayHud.SPIRIT)
		_bar(Rect2(x, y1 - big * 0.28, w, big * 0.56), hp / max_hp, life, trail / max_hp)
		if recovery_seconds>0:
			var text:="Protected %ds"%recovery_seconds
			var at:=Vector2(x,y1+4.)
			draw_string_outline(PlayHud.FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,w,12,3,Color("0a1722"))
			draw_string(PlayHud.FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,w,12,PlayHud.TEXT)
		if armor > 0.0:
			draw_rect(Rect2(x, y1 - big * 0.28 - 3, w * clampf(armor / 100.0, 0, 1), 2), Color(0.75, 0.87, 0.95))
		_bar(Rect2(x, y2 - big * 0.16, w, big * 0.32), spirit / 100.0, PlayHud.SPIRIT if spirit >= 30.0 else PlayHud.WARN)
		var font := PlayHud.FONT
		draw_string(font, Vector2(x + w, y1 + fs * 0.36), str(maxi(0, roundi(hp))), HORIZONTAL_ALIGNMENT_RIGHT, num_w, fs, PlayHud.DANGER if low() else PlayHud.TEXT)
		var fs2 := int(fs * 0.76)
		draw_string(font, Vector2(x + w, y2 + fs2 * 0.36), str(maxi(0, roundi(spirit))), HORIZONTAL_ALIGNMENT_RIGHT, num_w, fs2, PlayHud.MUTED if spirit >= 30.0 else PlayHud.WARN)

	func _icon(which: String, at: Vector2, s: float, color: Color) -> void:
		draw_texture_rect(PlayHud.icon(which), Rect2(at, Vector2(s, s)), false, color)

	func _bar(r: Rect2, k: float, color: Color, lag := 0.0) -> void:
		draw_style_box(PlayHud.box(Color(0, 0, 0, 0), 3, Color(0.16, 0.2, 0.17, 0.9)), r)
		if lag > k:
			draw_style_box(PlayHud.box(Color(0, 0, 0, 0), 3, Color(0.95, 0.85, 0.75, 0.8)), Rect2(r.position, Vector2(r.size.x * clampf(lag, 0, 1), r.size.y)))
		if k > 0.0:
			draw_style_box(PlayHud.box(Color(0, 0, 0, 0), 3, color), Rect2(r.position, Vector2(maxf(4.0, r.size.x * clampf(k, 0, 1)), r.size.y)))


# Weapon in hand, and how many rounds are left. Computers only; on phones the attack button says it.
class WeaponCard extends Control:
	var d := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if d.is_empty():
			return
		draw_style_box(PlayHud.box(), Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(size.x - 3, 0, 3, size.y), PlayHud.GLOW)
		var melee := str(d.weapon) == "melee"
		var pic := PlayHud.weapon_icon(d, melee)
		var h := 50.0 if melee else 44.0
		var s := pic.get_size() * (h / pic.get_height())
		draw_texture_rect(pic, Rect2(Vector2(14, (size.y - s.y) * 0.5), s), false, PlayHud.TEXT)
		var font := PlayHud.FONT
		var body := get_theme_default_font()
		var right := size.x - 16.0
		if melee:
			draw_string(font, Vector2(0, size.y * 0.5 + 9), str(d.melee_name).to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, right, 24, PlayHud.TEXT)
			return
		draw_string(body, Vector2(0, 20), str(d.gun_name), HORIZONTAL_ALIGNMENT_RIGHT, right, 13, PlayHud.MUTED)
		if int(d.get("reloading_flag", 0)) > 0:
			draw_string(font, Vector2(0, size.y - 14), "RELOADING", HORIZONTAL_ALIGNMENT_RIGHT, right, 24, PlayHud.WARN)
			return
		var clip := int(d.get("clip", 0))
		var reserve := "/ %d" % int(d.get("reserve", 0))
		var rw := font.get_string_size(reserve, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(font, Vector2(right - rw, size.y - 14), reserve, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PlayHud.MUTED)
		draw_string(font, Vector2(0, size.y - 13), str(clip), HORIZONTAL_ALIGNMENT_RIGHT, right - rw - 8, 38, PlayHud.DANGER if clip == 0 else PlayHud.TEXT)


# What to do now, how far, and an arrow that turns with the camera.
class Objective extends Control:
	var kicker := ""
	var title := ""
	var task := ""
	var job := ""
	var distance := -1
	var angle := 0.0
	var small := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func sizes() -> Array:
		return [11, 17, 13] if small else [12, 24, 15]

	func text_width() -> float:
		return size.x - 24.0 - ((44.0 if small else 62.0) if distance >= 0 else 0.0)

	func _tall(font: Font, words: String, fs: int, w: float, lines: int) -> float:
		if words == "":
			return 0.0
		return minf(font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y, font.get_height(fs) * lines)

	func fit_height() -> float:
		var fs := sizes()
		var body := get_theme_default_font()
		var w := text_width()
		var h := 14.0 + _tall(PlayHud.FONT, title, fs[1], w, 2) + _tall(body, task, fs[2], w, 3)
		if kicker != "":
			h += fs[0] + 5.0
		if job != "":
			h += _tall(body, job, fs[2], w, 2) + 4.0
		return maxf(h, 58.0 if distance >= 0 else 0.0)

	func _draw() -> void:
		draw_style_box(PlayHud.box(), Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(0, 0, 3, size.y), PlayHud.GLOW)
		var fs := sizes()
		var body := get_theme_default_font()
		var w := text_width()
		var y := 7.0
		if kicker != "":
			draw_string(body, Vector2(13, y + fs[0]), kicker, HORIZONTAL_ALIGNMENT_LEFT, w, fs[0], PlayHud.MUTED)
			y += fs[0] + 5.0
		y = _write(PlayHud.FONT, title, y, fs[1], w, 2, PlayHud.GLOW)
		y = _write(body, task, y, fs[2], w, 3, PlayHud.TEXT)
		if job != "":
			_write(body, job, y + 4.0, fs[2], w, 2, PlayHud.WARN)
		if distance < 0:
			return
		var c := Vector2(size.x - (26 if small else 36), size.y * 0.5 - 8.0)
		var s := 22.0 if small else 28.0
		draw_set_transform(c, angle)
		draw_texture_rect(PlayHud.icon("heading"), Rect2(-s * 0.5, -s * 0.5, s, s), false, PlayHud.WARN)
		draw_set_transform(Vector2.ZERO)
		draw_string(body, Vector2(c.x - 30, c.y + s * 0.5 + fs[2]), "%d m" % distance, HORIZONTAL_ALIGNMENT_CENTER, 60, fs[2], PlayHud.TEXT)

	func _write(font: Font, words: String, y: float, fs: int, w: float, lines: int, color: Color) -> float:
		if words == "":
			return y
		draw_multiline_string(font, Vector2(13, y + font.get_ascent(fs)), words, HORIZONTAL_ALIGNMENT_LEFT, w, fs, lines, color)
		return y + _tall(font, words, fs, w, lines)


var ui: Node
var main: Node
var d := {}
var vitals: Vitals
var weapon: WeaponCard
var objective: Objective
var clock: Label
var party: Label
var area: Label
var notices: VBoxContainer
var toast: Label
var prompt: Pad
var tray: GridContainer
var pads := {}
var items := {}
var edge: ColorRect
var _notice := {}
var _area_last := ""
var _area_t := 0.0
var _toast_t := 0.0
var _prompt_text := ""
var _placed := []
var _strip := Rect2(12, 12, 400, 0)
# True while the story's guide card is up, so nothing else is written there.
var guide_up := false
var _view := Vector2(1280, 720)
var _safe := Rect2()


func _init() -> void:
	name = "PlayHud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func setup(p_ui: Node, p_main: Node) -> void:
	ui = p_ui
	main = p_main
	edge = ColorRect.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/ui/hud/low_life.gdshader")
	edge.material = mat
	edge.visible = false
	# Behind the map, stick and buttons, so those stay readable.
	ui.root.add_child(edge)
	ui.root.move_child(edge, 0)
	visibility_changed.connect(func(): edge.visible = visible and vitals.low())
	vitals = Vitals.new()
	weapon = WeaponCard.new()
	objective = Objective.new()
	for c in [vitals, weapon, objective]:
		add_child(c)
	clock = _label(14, TEXT)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	party = _label(13, TEXT)
	party.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	area = _label(34, GLOW, FONT)
	area.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area.modulate.a = 0.0
	toast = _label(17, TEXT)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.modulate.a = 0.0
	remove_child(toast)
	ui.root.add_child(toast)
	toast.z_index = 40
	notices = VBoxContainer.new()
	notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notices.add_theme_constant_override("separation", 4)
	add_child(notices)
	_build_buttons()


func _label(fs: int, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func _build_buttons() -> void:
	pads = {
		"fire": Pad.new("bat"),
		"jump": Pad.new("jump", ui.jump_pressed.emit),
		"crouch": Pad.new("crouch", ui.crouch_pressed.emit),
		"sprint": Pad.new("sprint", ui.sprint_pressed.emit),
		"reload": Pad.new("reload", ui.reload_pressed.emit),
		"swap": Pad.new("bat", _swap),
		"interact": Pad.new("emote", ui.interact_pressed.emit),
	}
	pads.fire.strong = true
	pads.fire.button_down.connect(ui.fire_pressed.emit)
	pads.interact.strong = true
	for k in pads:
		pads[k].name = k.capitalize()
		add_child(pads[k])
	# The same objects the rest of the game asks for by name.
	ui.fire_btn = pads.fire
	ui.interact_btn = pads.interact
	items = {
		"heal": [Pad.new("heal", ui.medicine_pressed.emit, false), "G"],
		"eat": [Pad.new("eat", ui.eat_pressed.emit, false), "F"],
		"bag": [Pad.new("bag", ui.bag_pressed.emit, false), "I"],
		"grenade": [Pad.new("grenade", ui.throw_pressed.emit.bind("grenade"), false), "Q"],
		"molotov": [Pad.new("molotov", ui.throw_pressed.emit.bind("molotov"), false), "X"],
		"smoke": [Pad.new("smoke", ui.throw_pressed.emit.bind("smoke_bomb"), false), "V"],
		"stakes": [Pad.new("stakes", ui.defense_pressed.emit, false), "B"],
		"radio": [Pad.new("radio", ui.radio_pressed.emit, false), "J"],
		"more": [Pad.new("more", toggle_more, false), ""],
	}
	for k in items:
		items[k][0].name = "Item" + k.capitalize()
		add_child(items[k][0])
	tray = GridContainer.new()
	tray.columns = 2
	tray.add_theme_constant_override("h_separation", 8)
	tray.add_theme_constant_override("v_separation", 8)
	add_child(tray)
	for row in [["craft", "Craft", ui.craft_pressed], ["stakes", "Stakes", ui.defense_pressed], ["emote", "Emote", ui.emote_pressed], ["radio", "Radio jobs", ui.radio_pressed], ["ping", "Ping", ui.ping_pressed], ["chat", "Chat", ui.chat_pressed]]:
		var b := Pad.new(row[0], func(): _from_tray(row[2]), false)
		b.name = "More" + row[0].capitalize()
		b.caption = row[1]
		b.custom_minimum_size = Vector2(138, 46)
		tray.add_child(b)
	prompt = Pad.new("", ui.interact_pressed.emit, false)
	prompt.strong = true
	prompt.visible = false
	add_child(prompt)


func _swap() -> void:
	ui.weapon_pressed.emit("pistol" if str(d.get("weapon", "")) == "melee" else "melee")


func toggle_more() -> void:
	ui.more_open = not ui.more_open
	refresh()


func _from_tray(what: Signal) -> void:
	ui.more_open = false
	what.emit()
	refresh()


func set_data(data: Dictionary) -> void:
	d = data
	vitals.hp = float(d.hp)
	vitals.recovery_seconds=ceili(float(d.get("recovery_left",0.)))
	vitals.max_hp = maxf(1.0, float(d.get("max_hp", 100.0)))
	vitals.spirit = float(d.hunger)
	vitals.armor = float(d.get("armor", 0.0))
	weapon.d = d
	weapon.queue_redraw()
	var here := str(d.get("stage", ""))
	if here != _area_last:
		_area_last = here
		area.text = here.to_upper()
		_area_t = AREA_SECONDS
	refresh()


func say(msg: String, color := Color.WHITE) -> void:
	toast.text = msg
	toast.self_modulate = color
	if ui.current != "play":
		var sz := get_viewport_rect().size
		var w := minf(520.0, sz.x - 32.0)
		_put(toast, Rect2((sz.x - w) * 0.5, sz.y * 0.62, w, 60))
	_toast_t = clampf(1.2 + msg.length() * 0.045, 1.8, 5.0)


# A line at the top that stays while something needs watching. Empty text removes it.
func set_notice(id: String, text: String, color := TEXT) -> void:
	var l: Label = _notice.get(id)
	if l == null:
		if text == "":
			return
		l = Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := box()
		s.set_content_margin_all(6)
		l.add_theme_stylebox_override("normal", s)
		l.add_theme_font_size_override("font_size", 14)
		notices.add_child(l)
		_notice[id] = l
	l.visible = text != ""
	l.text = text
	l.add_theme_color_override("font_color", color)


func urgent_notice() -> bool:
	for label:Label in _notice.values():
		if label.visible and label.get_theme_color("font_color")==DANGER:return true
	return false


func set_prompt(text: String) -> void:
	_prompt_text = text


# The free strip along the top. The story's guide card borrows it.
func top_strip() -> Rect2:
	return _strip


# Where that strip starts. Upright phones have no room beside the objective, so it sits below.
func _clear_top() -> float:
	if _view.x > _view.y:
		return _safe.position.y + 12.0
	return objective.position.y + (objective.size.y if objective.visible else 0.0) + 10.0


func _networked() -> bool:
	var c: Variant = main.get("coop")
	return c != null and c.is_networked()


func _process(delta: float) -> void:
	_toast_t = maxf(0.0, _toast_t - delta)
	toast.modulate.a = clampf(_toast_t * 3.0, 0.0, 1.0)
	var on: bool = ui.current == "play"
	if visible != on:
		visible = on
		_placed = []
	if not on:
		return
	area.visible = not guide_up
	notices.visible = not guide_up
	_area_t = maxf(0.0, _area_t - delta)
	area.modulate.a = clampf(minf(_area_t, (AREA_SECONDS - _area_t) * 2.0), 0.0, 1.0)
	_read_objective()
	refresh()


# Picks which parts show, then lays them out again only if that changed.
func refresh() -> void:
	if ui == null or d.is_empty() or not visible:
		return
	var touch: bool = ui.touch_controls
	var armed := bool(d.get("pistol_owned", false))
	var melee := str(d.get("weapon", "")) == "melee"
	var reloading := int(d.get("reloading_flag", 0)) > 0
	var clip := int(d.get("clip", 0))
	for k in pads:
		pads[k].visible = touch
	pads.reload.visible = armed and not melee
	pads.swap.visible = armed
	pads.interact.visible = touch and _prompt_text != ""
	pads.fire.set_picture(weapon_icon(d, melee))
	pads.fire.show_state("" if melee else ("..." if reloading else "%d/%d" % [clip, int(d.get("reserve", 0))]), false, not melee and clip == 0 and not reloading)
	pads.swap.set_picture(weapon_icon(d, not melee))
	var driver = AnimHooks.driver(main) if touch and main.get("player") else null
	pads.sprint.show_state("", driver != null and bool(driver.touch_sprint))
	pads.interact.caption = _prompt_text
	pads.interact.queue_redraw()
	weapon.visible = not touch
	prompt.visible = not touch and _prompt_text != ""
	if prompt.caption != "E   " + _prompt_text:
		prompt.caption = "E   " + _prompt_text
		prompt.queue_redraw()
	if touch and not ui.more_open and tray.visible or not touch:
		tray.visible = false
	elif touch and ui.more_open:
		tray.visible = true
	var run: Dictionary = main.run
	var can_build: bool = FieldDefenses.ENABLED
	for part in FieldDefenses.COST:
		can_build = can_build and Carry.count(run, part) >= FieldDefenses.COST[part]
	var radio := bool(d.get("radio_found", false)) and bool(d.get("jobs_open", true))
	var over := int(d.get("weight", 0)) > int(d.get("weight_limit", 30))
	var food := int(d.get("food", 0))
	var meds := int(d.get("medicine", 0))
	items.heal[0].show_state(str(meds), false, vitals.low() and meds > 0)
	items.eat[0].show_state(str(food), false, float(d.hunger) < 30.0 and food > 0)
	items.bag[0].show_state("FULL" if over else "", false, over)
	for k in ["heal", "eat"]:
		var off: bool = (meds if k == "heal" else food) <= 0
		if items[k][0].disabled != off:
			items[k][0].disabled = off
	for row in [["grenade", "grenades"], ["molotov", "molotovs"], ["smoke", "smoke_bombs"]]:
		var left := int(d.get(row[1], 0))
		items[row[0]][0].visible = left > 0
		items[row[0]][0].show_state(str(left))
	items.stakes[0].visible = not touch and can_build
	items.radio[0].visible = not touch and radio
	items.more[0].visible = touch
	items.more[0].show_state("", ui.more_open)
	tray.get_node("MoreStakes").visible = FieldDefenses.ENABLED
	tray.get_node("MoreRadio").visible = radio
	tray.get_node("MorePing").visible = _networked()
	tray.get_node("MoreChat").visible = _networked()
	for k in items:
		items[k][0].key = "" if touch else items[k][1]
	edge.visible = visible and vitals.low()
	vitals.calm = ui.reduced_flash
	(edge.material as ShaderMaterial).set_shader_parameter("pulse", 0.0 if ui.reduced_flash else 1.0)
	_clock_text()
	var shape := [_view, _safe, touch, armed, melee, ui.more_open, _prompt_text, objective.visible, objective.title, objective.task, objective.job, objective.distance >= 0, ui.minimap.visible, ui.settings_btn.visible]
	if is_instance_valid(ui.loot_panel) and ui.loot_panel.visible:
		shape.append(ui.loot_panel.get_rect())
	for k in items:
		shape.append(items[k][0].visible)
	if shape != _placed:
		_placed = shape
		_layout()


func _clock_text() -> void:
	var night: bool = main.cycle.phase == "night"
	var left := str(d.get("clock", "")).get_slice(" ", 0)
	clock.text = "%s %s%s$%d" % ["Dawn in" if night else "Night in", left, "\n" if minf(_view.x, _view.y) < 520.0 else "   ", int(d.get("money", 0))]
	var soon: bool = not night and main.cycle.length() - main.cycle.t < 45.0
	clock.add_theme_color_override("font_color", DANGER if night else (WARN if soon else TEXT))
	party.visible = _networked()
	if party.visible:
		var lines := []
		var players: Variant = main.coop.get("players")
		if typeof(players) == TYPE_DICTIONARY:
			for id in players:
				var p: Dictionary = players[id]
				if bool(p.get("connected", true)) and str(p.get("name", "")) != "" and lines.size() < 4:
					lines.append("%s  %d" % [str(p.name), maxi(0, roundi(float(p.get("hp", 0.0))))])
		party.text = "\n".join(lines)


# The story and the radio jobs each keep their own line of text. Turn them into parts.
func _read_objective() -> void:
	var words := ""
	var story: Node = main.get_node_or_null("StoryDirector")
	if story:
		words = story.objective_text()
	var job := ""
	if main.get("mission_ui"):
		job = main.mission_ui.tracker_text()
	var hint := str(d.get("hint", "")) if ui.tips_on else ""
	var lines := words.split("\n", false)
	objective.kicker = ""
	objective.title = ""
	objective.task = ""
	objective.distance = -1
	if lines.size() > 0:
		var head := lines[0].strip_edges()
		if lines.size() == 1 and head.contains("•"):
			lines.append(head)
			head = ""
		if head.length() > 6 and head.substr(2, 1) == "/" and head.left(2).is_valid_int():
			objective.kicker = "CHAPTER %d OF %d" % [int(head.left(2)), int(head.substr(3, 2))]
			head = head.substr(5).strip_edges()
		objective.title = head
	var parts := PackedStringArray()
	var away := -1
	var bearing := ""
	for i in range(1, lines.size()):
		for bit in lines[i].split("•", false):
			var b := bit.strip_edges()
			var w := b.split(" ", false)
			if w.size() == 2 and w[0] == "Trail" and w[1] in COMPASS:
				bearing = w[1]
			elif w.size() == 3 and w[0].is_valid_int() and w[1] == "m" and w[2] in COMPASS:
				away = int(w[0])
				if bearing == "":
					bearing = w[2]
			elif b != "":
				parts.append(b)
	objective.task = "  ·  ".join(parts)
	if hint != "":
		objective.task = hint if objective.task == "" else objective.task + "\n" + hint
	objective.job = job
	objective.visible = objective.title != "" or objective.task != "" or job != ""
	if bearing != "":
		_aim(bearing, away)
	objective.queue_redraw()


func _aim(bearing: String, away: int) -> void:
	var turn := COMPASS.find(bearing) * PI / 4.0
	var story: Node = main.get_node_or_null("ForestStory")
	if story and story.route_goal != Vector3.INF:
		var to: Vector3 = story.next_turn - main.player.position
		if Vector2(to.x, to.z).length() > 1.0:
			turn = atan2(to.z, to.x)
		if away < 0:
			var goal: Vector3 = story.route_goal - main.player.position
			away = roundi(Vector2(goal.x, goal.z).length())
	objective.distance = away
	var ahead: Vector3 = -main.camera.global_basis.z
	# The arrow picture points right, so straight ahead is a quarter turn back.
	objective.angle = turn - atan2(ahead.z, ahead.x) - PI / 2.0


func place(view: Vector2, safe: Rect2) -> void:
	_view = view
	_safe = safe if safe.size.x > 1.0 else Rect2(Vector2.ZERO, view)
	_placed = []
	refresh()


static func _put(c: Control, r: Rect2) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.grow_horizontal = Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_END
	c.position = r.position
	c.size = r.size
	c.pivot_offset = r.size * 0.5


func _layout() -> void:
	var touch: bool = ui.touch_controls
	var tall := _view.y > _view.x
	var phone := minf(_view.x, _view.y) < 520.0
	var gap := 12.0 if phone else 18.0
	var a := _safe.grow(-gap)
	# Map, then the clock under it.
	var map: Control = ui.minimap
	var m := 92.0 if phone and (tall or _view.y < 385.0) else (104.0 if phone else 160.0)
	map.set_span(m)
	_put(map, Rect2(a.end.x - m, a.position.y, m, m))
	var under := a.position.y + (m + 4.0 if map.visible else 0.0)
	clock.add_theme_font_size_override("font_size", 12 if phone else 14)
	var cw := m if phone else 170.0
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if phone else HORIZONTAL_ALIGNMENT_CENTER
	_put(clock, Rect2(a.end.x - (cw if phone else (m + cw) * 0.5), under, cw, 34 if phone else 20))
	if not phone:
		clock.position.x = minf(clock.position.x, a.end.x - cw)
	_put(party, Rect2(a.end.x - 170, under + clock.size.y + 4, 170, 20))
	var gear: Control = ui.settings_btn
	var g := 40.0
	gear.custom_minimum_size = Vector2(g, g)
	_put(gear, Rect2(a.end.x - (m if map.visible else cw) - g - 8.0, a.position.y, g, g))
	ui.roster_panel.offset_right = -(_view.x - a.end.x)
	ui.roster_panel.offset_left = ui.roster_panel.offset_right - (156.0 if tall else 268.0)
	ui.roster_panel.offset_top = under + clock.size.y + 8.0
	ui.roster_panel.offset_bottom = ui.roster_panel.offset_top
	# Life, spirit, objective.
	var left_w := minf(360.0, a.size.x * 0.36)
	if phone:
		left_w = a.size.x - 112.0 if tall else 262.0
	var vit := Vector2(minf(gear.position.x - a.position.x - 8.0, 200.0), 46) if touch else Vector2(280, 58)
	var top := a.position.y
	if touch:
		_put(vitals, Rect2(a.position, vit))
		top += vit.y + 8.0
	else:
		_put(vitals, Rect2(a.position.x, a.end.y - vit.y, vit.x, vit.y))
	objective.small = phone
	objective.size.x = left_w
	_put(objective, Rect2(a.position.x, top, left_w, 0))
	objective.size.y = objective.fit_height()
	# Middle of the top.
	var mid_l := a.position.x if tall else a.position.x + left_w + 12.0
	var mid_r := a.end.x if tall else gear.position.x - 12.0
	var mid_w := minf(460.0, mid_r - mid_l)
	var mid_x := clampf(_view.x * 0.5 - mid_w * 0.5, mid_l, maxf(mid_l, mid_r - mid_w))
	var mid_y := _clear_top() if not tall else maxf(_clear_top(), under + clock.size.y + 6.0)
	_strip = Rect2(mid_x, mid_y, mid_w, 0)
	area.add_theme_font_size_override("font_size", 22 if phone else 36)
	_put(area, Rect2(mid_x, mid_y - 4.0, mid_w, 30 if phone else 46))
	_put(notices, Rect2(mid_x, mid_y + (30.0 if phone else 48.0), mid_w, 0))
	# Bottom.
	if touch:
		_layout_touch(a, tall)
	else:
		_layout_keys(a)
		toast.visible=true
	# Pickup messages share the HUD layer with the open inventory. Keep
	# them off its controls, including while the panel resizes after a take.
	if is_instance_valid(ui.loot_panel) and ui.loot_panel.visible:
		var panel:Rect2=ui.loot_panel.get_rect()
		var room:=panel.position.x-a.position.x-8.
		if room>=180.:
			var width:=minf(room,480.)
			_put(toast,Rect2(a.position.x+(room-width)*.5,a.get_center().y-30.,width,60.))
		elif panel.position.y>=a.position.y+68.:
			_put(toast,Rect2(a.position.x,panel.position.y-68.,a.size.x,60.))
		else:
			toast.visible=false


func _shown_items() -> Array:
	return items.keys().filter(func(k): return items[k][0].visible)


func _layout_keys(a: Rect2) -> void:
	var s := 48.0
	var x := a.position.x
	for k in _shown_items():
		_put(items[k][0], Rect2(x, vitals.position.y - s - 8.0, s, s))
		x += s + 6.0
	var ww := 230.0
	if str(d.get("weapon", "")) == "melee":
		ww = 96.0 + FONT.get_string_size(str(d.melee_name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_put(weapon, Rect2(a.end.x - ww, a.end.y - 68, ww, 68))
	# The other weapon, one key away.
	var swap: Pad = pads.swap
	swap.is_round = false
	swap.key = "1" if str(d.get("weapon", "")) == "melee" else "2"
	_put(swap, Rect2(weapon.position.x - 58, a.end.y - 52, 52, 52))
	pads.reload.is_round = false
	pads.reload.key = "R"
	_put(pads.reload, Rect2(swap.position.x - 58, a.end.y - 52, 52, 52))
	var w := _prompt_width(prompt.caption, 28.0)
	_put(prompt, Rect2((_view.x - w) * 0.5, a.end.y - 118, w, 42))
	_put(toast, Rect2(_view.x * 0.5 - 260, a.end.y - 118 - 12 - 60, 520, 60))


func _prompt_width(words: String, extra: float) -> float:
	return minf(get_theme_default_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + extra, _view.x * 0.75)


func _layout_touch(a: Rect2, tall: bool, custom := true) -> void:
	var lefty: bool = ui.joystick.right_side
	var hand := func(r: Rect2) -> Rect2:
		return Rect2(_view.x - r.end.x, r.position.y, r.size.x, r.size.y) if lefty else r
	var fire: Vector2 = a.end - PAD_SIZES.fire * 0.5
	for k in ARC:
		var c: Vector2 = fire + Vector2.from_angle(deg_to_rad(ARC[k].y)) * ARC[k].x
		pads[k].is_round = true
		pads[k].key = ""
		_put(pads[k], hand.call(Rect2(c - PAD_SIZES[k] * 0.5, PAD_SIZES[k])))
	var arc_top := fire.y - ARC.swap.x - PAD_SIZES.swap.y * 0.5
	# Items sit between the thumbs, or above the stick when the phone is upright.
	var shown := _shown_items()
	var s := 46.0
	var step := s + 6.0
	var row_y := a.end.y - s
	var x := a.position.x
	var per := 4
	if tall:
		row_y = minf(arc_top - 14.0, ui.joystick.stick_global_rect().position.y - s - 6.0)
	else:
		var from := a.position.x + 166.0
		var to := fire.x - ARC.sprint.x - PAD_SIZES.sprint.x * 0.5 - 6.0
		per = clampi(int((to - from + 6.0) / step), 1, shown.size())
		x = from + maxf(0.0, (to - from - per * step + 6.0) * 0.5)
	row_y -= step * float((shown.size() - 1) / per)
	for i in shown.size():
		_put(items[shown[i]][0], hand.call(Rect2(x + (i % per) * step, row_y + (i / per) * step, s, s)))
	# The prompt goes over the attack arc, and over the items too if it is long.
	var iw := maxf(PAD_SIZES.interact.x, _prompt_width(_prompt_text, 56.0))
	var iy := arc_top - 56.0
	if tall and iw > a.end.x - x - per * step:
		iy = minf(iy, row_y - 56.0)
	pads.interact.is_round = false
	_put(pads.interact, hand.call(Rect2(a.end.x - iw, iy, iw, PAD_SIZES.interact.y)))
	var need := tray.get_combined_minimum_size()
	_put(tray, hand.call(Rect2(x, row_y - need.y - 10.0, need.x, need.y)))
	var toast_w := minf(420.0, a.size.x) if tall else 400.0
	var toast_y := minf(row_y, iy if tall and pads.interact.visible else row_y) - 68.0
	_put(toast, Rect2((_view.x - toast_w) * 0.5 + (0.0 if tall else (24.0 if lefty else -24.0)), toast_y, toast_w, 60))
	toast.visible = not tray.visible
	if custom:
		_custom(a)


# Positions the player dragged buttons to, saved as shares of the screen.
func _custom(a: Rect2) -> void:
	for k in PAD_ICONS:
		var spec: Variant = ui.touch_layout.get(k)
		if typeof(spec) == TYPE_DICTIONARY:
			var c: Control = pads[k]
			c.position = a.position + (a.size - c.size) * Vector2(clampf(float(spec.get("x", 0)), 0, 1), clampf(float(spec.get("y", 0)), 0, 1))


# Where the buttons sit before the player moves any, in the same shares.
func default_shares() -> Dictionary:
	var was := [_view, _safe]
	_view = PREVIEW_VIEW
	_safe = Rect2(Vector2.ZERO, _view)
	var a := _safe.grow(-12.0)
	_layout_touch(a, false, false)
	var out := {}
	for k in PAD_ICONS:
		var at: Vector2 = (pads[k].position - a.position) / (a.size - pads[k].size)
		out[k] = {"x": clampf(at.x, 0, 1), "y": clampf(at.y, 0, 1)}
	_view = was[0]
	_safe = was[1]
	_placed = []
	return out


func set_feel(opacity: float, zoom: float) -> void:
	for k in pads:
		pads[k].modulate.a = opacity
		pads[k].scale = Vector2(zoom, zoom)
