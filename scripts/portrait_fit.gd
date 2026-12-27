class_name PortraitFit
extends RefCounted



static func max_panel(sz: Vector2) -> float:
	return minf(360.0, maxf(160.0, sz.x - 32.0))



static func story_px(sz: Vector2) -> int:
	if sz.x < 2.0:
		return 17
	if minf(sz.x, sz.y) < 520.0 or sz.x < 1100.0:
		return int(clampf(round(sz.x * 17.0 / 412.0), 16.0, 18.0))
	return int(clampf(round(sz.x * 20.0 / 1280.0), 18.0, 22.0))


static func story_width(sz: Vector2) -> float:
	return minf(640.0, maxf(200.0, sz.x - 48.0))


static func fit_wrapped(label: Label, sz: Vector2, width: float) -> void :
	if label == null:
		return
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.custom_minimum_size = Vector2(width, 0)
	label.add_theme_font_size_override("font_size", story_px(sz))


static func apply(ui: Node, sz: Vector2) -> void :
	if sz.x < 2.0 or sz.y < 2.0:
		return
	fit_loading(ui, sz)
	fit_menu(ui, sz)
	fit_difficulty(ui, sz)
	fit_hud(ui, sz)


static func fit_loading(ui: Node, sz: Vector2) -> void :
	var w: = story_width(sz)
	var box: Control = ui.get("loading_box")
	var tip: Label = ui.get("loading_tip")
	var bar: Control = ui.get("loading_bar")
	if tip:
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fit_wrapped(tip, sz, w)
	var place: Label = ui.get("loading_place")
	if place:
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fit_wrapped(place, sz, w)
	var inside: Label = ui.get("loading_place_inside")
	if inside:
		inside.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fit_wrapped(inside, sz, w)
	if bar:
		bar.custom_minimum_size = Vector2(w, 8)
	if box:
		box.set_anchors_preset(Control.PRESET_CENTER)
		box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		box.grow_vertical = Control.GROW_DIRECTION_BOTH
		box.custom_minimum_size = Vector2(w, 0)
		box.offset_left = - w * 0.5
		box.offset_right = w * 0.5
		box.offset_top = -140.0
		box.offset_bottom = 140.0


static func fit_menu(ui: Node, sz: Vector2) -> void:
	var panel: Control = ui.menu_panel
	if not panel or not ui.main_box:
		return
	if ui.menu_screen == "menu":
		preload("res://scripts/menu/front.gd").layout(ui, sz)
	elif ui.menu_screen == "leaderboard":
		var width := minf(sz.x - 24.0, 720.0)
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel.custom_minimum_size = Vector2(width, 0)
		panel.position = Vector2((sz.x - width) * 0.5, 16.0)
		panel.size = Vector2(width, sz.y - 32.0)


static func fit_difficulty(ui: Node, sz: Vector2) -> void :
	var w: = max_panel(sz)
	var card: Control = ui.get("difficulty_card")
	if card:
		card.custom_minimum_size = Vector2(w, 0)
	var row: GridContainer = ui.get("difficulty_row")
	if row:
		row.columns = 1 if sz.x < 520.0 else 3
	var note: Label = ui.get("difficulty_note")
	if note:
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = maxf(120.0, w - 24.0)
	var wrap: Control = ui.get("difficulty_note_wrap")
	if wrap:
		wrap.custom_minimum_size = Vector2(maxf(120.0, w - 24.0), 72.0)
	var title: Label = ui.get("difficulty_title")
	if title:
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size.x = maxf(120.0, w - 24.0)
		title.add_theme_font_size_override("font_size", 22)
	var btn_w: = w - 28.0 if sz.x < 520.0 else maxf(72.0, (w - 40.0) / 3.0)
	var btns: Dictionary = ui.get("difficulty_btns") if ui.get("difficulty_btns") != null else {}
	for k in btns:
		var b: Control = btns[k]
		if b:
			b.custom_minimum_size = Vector2(btn_w, 48.0)
	for key in ["difficulty_next_btn", "difficulty_back_btn"]:
		var act: Control = ui.get(key)
		if act:
			act.custom_minimum_size = Vector2(maxf(80.0, (w - 40.0) / 2.0), 48.0)
	var online: Control = ui.get("online_confirm")
	if online:
		for c in online.get_children():
			if c is PanelContainer:
				(c as Control).custom_minimum_size.x = w


static func fit_hud(ui: Node, sz: Vector2) -> void :
	var portrait: = sz.y > sz.x or sz.x < 520.0
	var toast: Label = ui.get("toast_label")
	if toast:
		var tw: = max_panel(sz)
		toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
		toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
		toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		toast.custom_minimum_size.x = tw
		toast.offset_left = - tw * 0.5
		toast.offset_right = tw * 0.5
		toast.offset_top = 168.0 if portrait else 36.0
		toast.offset_bottom = toast.offset_top
	if not portrait or str(ui.get("current")) != "play":
		return
	var gap: = 8.0
	var bw: = 96.0
	var bh: = 52.0
	var margin: = 12.0
	var grid_w: = bw * 2.0 + gap
	var x0: = sz.x - margin - grid_w
	var y_fire: = sz.y - margin - 60.0
	var y_row: = y_fire - gap - bh
	var bar: Control = ui.get("weapon_bar")
	if bar:
		bar.visible = false
	_place(ui, ui.get("melee_btn"), Vector2(x0, y_row), Vector2(bw, bh))
	_place(ui, ui.get("jump_btn"), Vector2(x0 + bw + gap, y_row), Vector2(bw, bh))
	_place(ui, ui.get("fire_btn"), Vector2(x0, y_fire), Vector2(grid_w, 60.0))
	_place(ui, ui.get("more_btn"), Vector2(margin, sz.y - 210.0), Vector2(88.0, 44.0))
	var map: Control = ui.get("minimap")
	if map:
		map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		map.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		map.custom_minimum_size = Vector2(104, 104)
		map.offset_right = - margin
		map.offset_left = - margin
		map.offset_top = margin
	var watch: Node = ui.get("watch_hud")
	if watch and watch.has_method("place_name_under_map"):
		watch.call("place_name_under_map", sz)


static func _place(ui: Node, c: Control, pos: Vector2, size: Vector2) -> void :
	if c == null:
		return
	var root: Node = ui.get("root")
	if root and c.get_parent() != root:
		if c.get_parent():
			c.get_parent().remove_child(c)
		root.add_child(c)
	c.visible = true
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.grow_horizontal = Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_END
	c.custom_minimum_size = size
	c.position = pos
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y
	c.size = size
	c.scale = Vector2.ONE
