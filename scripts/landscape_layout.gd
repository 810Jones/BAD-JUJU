extends RefCounted








const SHORT_H: = 520.0
const MENU_GAP_SHORT: = 4.0
const MENU_GAP: = 26.0
const MENU_SEP_SHORT: = 2
const MENU_SEP: = 4
const MENU_HEADING_SHORT: = 52
const MENU_TOP: = 8.0


static func is_short(sz: Vector2) -> bool:
	return sz.x > sz.y and sz.y < SHORT_H




static func fit_menu(ui: Node, sz: Vector2) -> void :
	var panel: Control = ui.get("menu_panel")
	if panel == null:
		return
	var short: = is_short(sz)
	panel.add_theme_constant_override("separation", MENU_SEP_SHORT if short else MENU_SEP)
	var hint: Control = ui.get("menu_hint")
	if hint and hint.get_parent() == panel:
		var i: = hint.get_index() + 1
		if i < panel.get_child_count():
			var gap: Control = panel.get_child(i)
			if not (gap is Label or gap is Button or gap is Container):
				gap.custom_minimum_size.y = MENU_GAP_SHORT if short else MENU_GAP
	var heading: Label = ui.get("menu_heading")
	if heading and short:
		heading.add_theme_font_size_override("font_size", MENU_HEADING_SHORT)
	if not short and panel.has_meta("lp2_off"):
		var off: Vector2 = panel.get_meta("lp2_off")
		panel.remove_meta("lp2_off")
		panel.offset_top = off.x
		panel.offset_bottom = off.y
	if not short and panel.has_meta("lp2_grow"):
		panel.grow_vertical = panel.get_meta("lp2_grow")
		panel.remove_meta("lp2_grow")
	if short:

		if not panel.has_meta("lp2_grow"):
			panel.set_meta("lp2_grow", panel.grow_vertical)
		panel.grow_vertical = Control.GROW_DIRECTION_END
		_clamp_menu(panel, sz)
		_clamp_if_current.bind(ui, panel, sz).call_deferred()
		if not panel.has_meta("lp2_watch"):
			panel.set_meta("lp2_watch", true)
			panel.minimum_size_changed.connect(_on_menu_changed.bind(ui, panel))


static func _on_menu_changed(ui: Node, panel: Control) -> void :
	if not is_instance_valid(ui) or not is_instance_valid(panel):
		return
	var sz = ui.get("_menu_layout_size")
	if sz is Vector2 and is_short(sz):
		_clamp_if_current.bind(ui, panel, sz).call_deferred()


static func _clamp_if_current(ui: Node, panel: Control, sz: Vector2) -> void :
	if is_instance_valid(ui) and ui.get("_menu_layout_size") == sz:
		_clamp_menu(panel, sz)



static func _clamp_menu(panel: Control, sz: Vector2) -> void :
	if not is_instance_valid(panel) or not is_short(sz):
		return
	if panel.anchor_top < 0.4:
		return
	if not panel.has_meta("lp2_off"):
		panel.set_meta("lp2_off", Vector2(panel.offset_top, panel.offset_bottom))
	var h: = panel.get_combined_minimum_size().y
	var top: = maxf( - h * 0.5, MENU_TOP - sz.y * 0.5)
	panel.offset_top = top
	panel.offset_bottom = top + h
