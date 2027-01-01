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
	if ui.difficulty_card:
		var portrait := sz.y > sz.x
		var pad := 12 if portrait or sz.y < 500 else 36
		for side in ["left", "right", "top", "bottom"]:
			ui.difficulty_safe.add_theme_constant_override("margin_" + side, pad)
		var width := minf(sz.x - 2 * pad, clampf(sz.x * 0.42, 380, 490))
		var compact := sz.y < 400
		ui.difficulty_card.custom_minimum_size = Vector2(width, 0)
		ui.difficulty_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if portrait else Control.SIZE_SHRINK_BEGIN
		ui.difficulty_box.add_theme_constant_override("separation", 5 if compact else 12)
		ui.difficulty_title.add_theme_font_size_override("font_size", 26 if compact else 38)
		ui.difficulty_row.columns = 1 if portrait or sz.y > 530 else 3
		for b in ui.difficulty_btns.values():
			b.custom_minimum_size = Vector2(0, 44 if compact else 50)
			b.get_meta("title").add_theme_font_size_override("font_size", 14 if width < 420 else 17)
		ui.difficulty_note_wrap.custom_minimum_size = Vector2(0, 76 if width < 380 else 68)
		ui.difficulty_note.add_theme_font_size_override("font_size", 14 if width < 420 else 16)
		ui.difficulty_note.add_theme_color_override("font_color", Color("d9ded7"))
		for button in [ui.difficulty_next_btn, ui.difficulty_back_btn]:
			button.get_meta("title").add_theme_font_size_override("font_size", 13 if width < 390 else 15)
	var online: Control = ui.get("online_confirm")
	if online:
		for c in online.get_children():
			if c is PanelContainer:
				(c as Control).custom_minimum_size.x = w
