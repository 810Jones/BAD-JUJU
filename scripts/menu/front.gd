extends RefCounted

const IVORY := Color("f8ecd5")
const AMBER := Color("efac53")

static func _plate(fill:Color, edge:Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.border_width_left = 3
	return box

static func _action(button: Button, primary: bool, height: float) -> void:
	button.custom_minimum_size = Vector2(0, height)
	var base := AMBER if primary else Color("0c171adb")
	var edge := IVORY if primary else Color("91887680")
	button.add_theme_stylebox_override("normal", _plate(base, edge))
	button.add_theme_stylebox_override("hover", _plate(IVORY if primary else Color("39423e"), AMBER))
	button.add_theme_stylebox_override("pressed", _plate(Color("ca8334") if primary else Color("24312c"), IVORY))
	var focus := _plate(Color.TRANSPARENT, IVORY)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	var title: Label = button.get_meta("title")
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_color_override("font_color", Color("141612") if primary else IVORY)
	title.add_theme_constant_override("outline_size", 0)
	title.add_theme_font_size_override("font_size", clampi(roundi(height * 0.34), 12, 23))
	var padding: MarginContainer = button.get_child(0)
	padding.add_theme_constant_override("margin_left", 16)
	padding.add_theme_constant_override("margin_top", 0)
	padding.add_theme_constant_override("margin_bottom", 0)

static func layout(ui: Node, size: Vector2) -> void:
	var portrait := size.y > size.x
	var panel: VBoxContainer = ui.menu_panel
	var width := minf(size.x - 36, 390 if portrait else clampf(size.x * 0.34, 256, 420))
	var height := clampf(size.y * 0.084, 32, 56)
	var gap := clampi(int(size.y / 88), 3, 10)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_constant_override("separation", gap)
	ui.main_box.add_theme_constant_override("separation", gap)
	panel.get_node("MenuGap").custom_minimum_size.y = gap
	ui.menu_heading.visible = true
	ui.menu_blurb.visible = true
	for label in [ui.menu_heading, ui.menu_blurb, ui.best_label]:
		label.custom_minimum_size.x = 0
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_constant_override("outline_size", 0)
		label.add_theme_color_override("font_shadow_color", Color("000000cc"))
		label.add_theme_constant_override("shadow_offset_y", 2)
	ui.menu_heading.add_theme_font_override("font", preload("res://assets/fonts/ProtestRevolution-Regular.ttf"))
	ui.menu_heading.add_theme_color_override("font_color", IVORY)
	ui.menu_heading.add_theme_font_size_override("font_size", int(minf(width * 0.215, size.y * 0.147)))
	ui.menu_blurb.add_theme_color_override("font_color", AMBER)
	ui.menu_blurb.add_theme_font_size_override("font_size", int(width * 0.05))
	ui.best_label.add_theme_font_size_override("font_size", int(width * 0.042))
	ui.best_label.add_theme_color_override("font_color", IVORY)
	for button in [ui.resume_btn, ui.play_btn, ui.journal_btn, ui.customize_btn, ui.leaderboard_btn]:
		var primary: bool = button == (ui.resume_btn if ui._has_save else ui.play_btn)
		_action(button, primary, height * (1.22 if primary else 1.0))
	var progress: Control = panel.get_node("MenuGap")
	if not progress.has_meta("track"):
		progress.set_meta("track", true)
		progress.draw.connect(func():
			if ui._has_save:
				var step := progress.size.x / 10.0
				for index in 10:
					var tint := AMBER if index < ui.chapter_progress else Color("eee5d342")
					progress.draw_rect(Rect2(index * step, 0, step - 3, 3), tint)
		)
	progress.queue_redraw()
	panel.reset_size()
	var safe: Rect2 = ui._content_safe(size)
	var x := (size.x - width) * 0.5 if portrait else maxf(safe.position.x + 16, size.x * 0.067)
	var y := minf(size.y, safe.end.y) - panel.size.y - 68 if portrait else (size.y - panel.size.y) * 0.5
	panel.position = Vector2(x, maxf(safe.position.y + 6, y)).round()
