extends PanelContainer

const GOLD := Color("efac53")
const PAPER := Color("f8ecd5")
const FIELDS := [
	[["body", "Build"], ["tone", "Skin tone"]],
	[["wear:top", "Top"], ["shirt_color", "Top color"], ["dye:top", "Top color"], ["wear:bottom", "Bottoms"], ["pants_color", "Bottoms color"], ["dye:bottom", "Bottoms color"], ["wear:shoes", "Shoes"], ["dye:shoes", "Shoe color"], ["wear:gloves", "Gloves"], ["dye:gloves", "Glove color"]],
	[["wear:hair", "Hair"], ["hair_color", "Hair color"], ["wear:beard", "Facial hair"]],
	[["wear:hat", "Hat"], ["dye:hat", "Hat color"], ["wear:glasses", "Glasses"], ["dye:glasses", "Frame color"], ["wear:mask", "Mask"]]
]
const TABS := ["Body", "Clothes", "Hair", "Extras"]
# Pages where the camera moves in on the face.
const CLOSE_PAGES := [2, 3]
const COLORS := {
	"tone": ["Porcelain", "Sand", "Honey", "Bronze", "Umber", "Espresso"],
	"shirt_color": ["White", "Red", "Blue", "Green", "Coal", "Gold"],
	"pants_color": ["Denim", "Coal", "Khaki", "Wine"],
	"hair_color": ["Black", "Chestnut", "Brown", "Blond", "Auburn", "Silver"],
}
var ui: Node
var draft: Dictionary
var original: Dictionary
var original_name: String
var tabs: Array[Button] = []
var choices := {}
var pages: Array[VBoxContainer] = []
var scroll: ScrollContainer
var header: Label
var close_up := false

func _style(fill: Color, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.bg_color = fill
	plate.border_color = edge
	plate.set_border_width_all(width)
	plate.set_corner_radius_all(3)
	plate.set_content_margin_all(3)
	return plate

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 38
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_stylebox_override("normal", _style(Color("202c2d")))
	b.add_theme_stylebox_override("hover", _style(Color("394442")))
	b.add_theme_stylebox_override("pressed", _style(GOLD))
	b.add_theme_color_override("font_pressed_color", Color("151714"))
	b.add_theme_color_override("font_hover_pressed_color", Color("151714"))
	b.add_theme_stylebox_override("hover_pressed", _style(GOLD))
	b.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, PAPER, 1))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	return row

func build(owner_ui: Node) -> void:
	ui = owner_ui
	var panel := _style(Color("081113f5"))
	panel.set_content_margin_all(14)
	panel.border_color = GOLD
	panel.border_width_top = 2
	add_theme_stylebox_override("panel", panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	add_child(column)
	header = ui._label("YOUR SURVIVOR", 26, PAPER)
	header.add_theme_font_override("font", preload("res://assets/fonts/ProtestRevolution-Regular.ttf"))
	column.add_child(header)
	ui.name_edit = LineEdit.new()
	ui.name_edit.placeholder_text = "Survivor name"
	ui.name_edit.max_length = 16
	ui.name_edit.custom_minimum_size.y = 38
	ui.name_edit.add_theme_stylebox_override("normal", _style(Color("182223"), Color("435354"), 1))
	ui.name_edit.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, GOLD, 1))
	ui.name_edit.text_submitted.connect(func(_t): ui.name_edit.release_focus())
	column.add_child(ui.name_edit)
	var nav := _row(column)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	for i in FIELDS.size():
		var tab := _button(nav, TABS[i], select_page.bind(i))
		tab.toggle_mode = true
		tabs.append(tab)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 6)
		pages.append(page)
		scroll.add_child(page)
		for spec in FIELDS[i]:
			if spec[0].begins_with("wear:"):
				_stepper(page, spec[0], spec[1])
			else:
				_field(page, spec[0], spec[1])
	var tools := _row(column)
	_button(tools, "Randomize", randomize_look)
	_button(tools, "Reset", reset)
	var footer := _row(column)
	_button(footer, "Cancel", func(): ui.back_to_menu_pressed.emit())
	ui.look_save = ui._button("Save")
	ui.look_save.custom_minimum_size = Vector2(0, 44)
	ui.look_save.add_theme_stylebox_override("normal", _style(GOLD))
	ui.look_save.add_theme_stylebox_override("hover", _style(PAPER))
	var title: Label = ui.look_save.get_meta("title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("101714"))
	ui.look_save.pressed.connect(func(): ui.start_pressed.emit())
	footer.add_child(ui.look_save)

func _field(page: Control, field: String, caption: String) -> void:
	var label: Label = ui._label(caption, 14, PAPER)
	page.add_child(label)
	var dye := field.begins_with("dye:")
	var row: Container
	if dye:
		# Two rows, so each swatch stays wide enough for a thumb.
		row = GridContainer.new()
		row.columns = 6
		row.add_theme_constant_override("h_separation", 4)
		row.add_theme_constant_override("v_separation", 4)
		page.add_child(row)
	else:
		row = _row(page)
	var buttons: Array[Button] = []
	for i in (WardrobeItems.DYES.size() + 1 if dye else Wardrobe.COUNTS[field]):
		var sample := Wardrobe.default_look()
		var swatch = null
		if dye:
			swatch = WardrobeItems.DYES[i - 1] if i > 0 else null
		else:
			sample[field] = i
			swatch = Wardrobe.swatch(sample, field)
		var plain: String = ("Original" if dye else Wardrobe.value_text(sample, field)) if swatch == null else ""
		var b := _button(row, plain, choose.bind(field, i))
		b.toggle_mode = true
		if swatch != null:
			b.tooltip_text = _color_name(field, i)
			b.accessibility_name = caption + " " + b.tooltip_text
			b.add_theme_stylebox_override("normal", _style(swatch, Color("ffffff33"), 1))
			b.add_theme_stylebox_override("hover", _style(swatch, PAPER, 2))
			for state in ["pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(state, _style(swatch, GOLD, 3))
		buttons.append(b)
	choices[field] = {"buttons": buttons, "label": label, "caption": caption}

func _stepper(page: Control, field: String, caption: String) -> void:
	var label: Label = ui._label(caption, 14, PAPER)
	page.add_child(label)
	var row := _row(page)
	var back := _button(row, "<", step.bind(field, -1))
	var name_plate: Label = ui._label("", 15, PAPER)
	name_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_plate.size_flags_stretch_ratio = 3.0
	row.add_child(name_plate)
	var next := _button(row, ">", step.bind(field, 1))
	back.accessibility_name = "Previous " + caption.to_lower()
	next.accessibility_name = "Next " + caption.to_lower()
	choices[field] = {"buttons": [back, next], "label": label, "caption": caption, "plate": name_plate}

func _color_name(field: String, i: int) -> String:
	if field.begins_with("dye:"):
		return "Original" if i == 0 else WardrobeItems.DYE_NAMES[i - 1]
	return COLORS[field][i]

func step(field: String, dir: int) -> void:
	var slot := field.trim_prefix("wear:")
	var options := WardrobeItems.options(slot, draft.body)
	_wear(slot, options[posmod(options.find(draft.wear[slot]) + dir, options.size())])
	refresh()

func _wear(slot: String, id: String) -> void:
	# The saved look keeps its own copy, so Cancel and Reset still work.
	draft.wear = draft.wear.duplicate()
	draft.wear[slot] = id
	draft.dye = draft.dye.duplicate()
	draft.dye[slot] = 0

func _shown(field: String) -> bool:
	var full := WardrobeItems.is_full(draft.wear.top)
	if field.begins_with("dye:"):
		var slot := field.trim_prefix("dye:")
		return WardrobeItems.can_dye(draft.wear[slot]) and not (full and slot == "bottom")
	match field:
		"shirt_color":
			return draft.wear.top == ""
		"pants_color":
			return draft.wear.bottom == "" and draft.body == 0 and not full
		"wear:bottom":
			return not full
		"hair_color":
			return not draft.wear.hair in ["", "none"] or draft.wear.beard != "" or (draft.body == 1 and draft.wear.hair == "")
	return true

func begin(profile: Profile) -> void:
	original = Wardrobe.normalize(profile.look)
	original_name = profile.player_name
	ui.name_edit.text = original_name
	draft = original.duplicate()
	select_page(0)
	refresh()

func select_page(index: int) -> void:
	close_up = index in CLOSE_PAGES
	for i in pages.size():
		pages[i].visible = index == i
		tabs[i].set_pressed_no_signal(index == i)
	scroll.scroll_vertical = 0
	var game := ui.get_parent()
	if game.mode == "create":
		game.player.rotation.y = 0.36
		game._frame_camera("create")

func choose(field: String, value: int) -> void:
	if field.begins_with("dye:"):
		draft.dye = draft.dye.duplicate()
		draft.dye[field.trim_prefix("dye:")] = value
	else:
		draft[field] = value
		if field == "body":
			draft = Wardrobe.normalize(draft)
	if field == "shirt_color":
		draft.erase("shirt_tint")
	refresh()

func randomize_look() -> void:
	for field in choices:
		if Wardrobe.COUNTS.has(field):
			draft[field] = randi_range(0, Wardrobe.COUNTS[field] - 1)
	for slot in WardrobeItems.SLOTS:
		var options := WardrobeItems.options(slot, draft.body)
		# Everyone gets clothes and hair; extras only now and then.
		var bare: bool = slot in ["hat", "glasses", "gloves", "mask", "beard"] and randf() < 0.7
		_wear(slot, "" if bare else options.pick_random())
		if randf() < 0.5:
			draft.dye[slot] = randi_range(1, WardrobeItems.DYES.size())
	draft.erase("shirt_tint")
	refresh()

func reset() -> void:
	ui.name_edit.text = original_name
	draft = original.duplicate()
	refresh()

func refresh() -> void:
	for field in choices:
		var entry: Dictionary = choices[field]
		var available := _shown(field)
		entry.label.visible = available
		entry.buttons[0].get_parent().visible = available
		if not available:
			continue
		if entry.has("plate"):
			var slot: String = field.trim_prefix("wear:")
			var options := WardrobeItems.options(slot, draft.body)
			entry.plate.text = WardrobeItems.title(slot, draft.wear[slot], draft.body)
			entry.label.text = "%s   /   %d of %d" % [entry.caption, options.find(draft.wear[slot]) + 1, options.size()]
			continue
		var value: int = draft.dye[field.trim_prefix("dye:")] if field.begins_with("dye:") else draft[field]
		entry.label.text = entry.caption
		if COLORS.has(field) or field.begins_with("dye:"):
			entry.label.text += "   /   " + _color_name(field, value)
		for i in entry.buttons.size():
			var b: Button = entry.buttons[i]
			b.set_pressed_no_signal(i == value)
	ui.get_parent().player.apply_look(draft)
	if close_up:
		ui.get_parent()._frame_camera("create")

func layout(view: Vector2) -> void:
	var portrait := view.y > view.x
	header.visible = view.y > 560
	var width := minf(400, view.x * 0.46) if not portrait else view.x - 20
	var height := minf(view.y * 0.59, 496) if portrait else minf(532, view.y - 20)
	size = Vector2(width, height)
	position = Vector2(view.x - width - 10, view.y - height - 10 if portrait else (view.y - height) * 0.5).round()
