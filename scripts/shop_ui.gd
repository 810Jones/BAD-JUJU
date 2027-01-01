class_name ShopUI
extends Control





signal leave_pressed
signal buy_pressed(id: String)
signal item_selected(id: String)
signal job_answered(accepted: bool)
signal craft_pressed(id: String)

var ui: GameUI
var profile: Profile
var run: Dictionary
var category: = "Handguns"
var selected: = ""
var locked_category: = ""
var at_truck := false
var show_craft: = false
var title_label: Label
var leave_btn: Button
var craft_box: VBoxContainer

var panel: PanelContainer
var cash_label: Label
var category_scroll:ScrollContainer
var item_scroll:ScrollContainer
var cat_box: VBoxContainer
var list_box: VBoxContainer
var name_label: Label
var desc_label: Label
var stats_label: Label
var price_label: Label
var buy_btn: Button
var job_panel: PanelContainer
var job_row: HBoxContainer


func setup(game_ui: GameUI) -> void :
	ui = game_ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	_build_job_panel()
	panel.visible = false
	job_panel.visible = false


func open(p: Profile, r: Dictionary, truck := false) -> void :
	at_truck=truck
	category_scroll.scroll_vertical=0
	if truck:category="Orders"
	elif category=="Orders":category="Handguns"
	profile = p
	run = r
	panel.visible = true
	_apply_tab_lock()
	if locked_category != "":
		category = locked_category
	_select_category(category)


func close() -> void :
	panel.visible = false
	job_panel.visible = false



func show_job(on: bool) -> void :
	job_panel.visible = on


func _build_job_panel() -> void :
	job_panel = PanelContainer.new()
	job_panel.add_theme_stylebox_override("panel", ui._box(Color(0.08, 0.07, 0.06, 0.9), GameUI.C_LINE, 8, 12))
	job_panel.anchor_left = 1
	job_panel.anchor_right = 1
	job_panel.anchor_top = 1
	job_panel.anchor_bottom = 1
	job_panel.offset_left = -340
	job_panel.offset_right = -16
	job_panel.offset_top = -80
	job_panel.offset_bottom = -16
	job_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(job_panel)
	var v: = VBoxContainer.new()
	job_panel.add_child(v)
	job_row = HBoxContainer.new()
	job_row.add_theme_constant_override("separation", 8)
	var take: = ui._primary("Take the job")
	take.custom_minimum_size = Vector2(170, 42)
	take.pressed.connect( func(): job_answered.emit(true))
	job_row.add_child(take)
	var later: = ui._button("Not now")
	later.custom_minimum_size = Vector2(130, 42)
	later.pressed.connect( func(): job_answered.emit(false))
	job_row.add_child(later)
	v.add_child(job_row)


func refresh() -> void :
	cash_label.text = GameUI.Progression.money(profile.coins)
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	var ids: = ShopStock.ids_in(category, run)
	if not ids.has(selected):
		selected=ids[0] if not ids.is_empty() else ""
		if selected!="":item_selected.emit(selected)
	if ids.is_empty():
		var empty_text: String = {"Upgrades": "Buy a gun to unlock upgrades.", "Sell": "Nothing to sell. Bring back valuables you find."}.get(category, "Nothing here.")
		var empty:=ui._label(empty_text,13,GameUI.C_MUTED)
		empty.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		list_box.add_child(empty)
	for id in ids:
		var reason: = ShopStock.why_not(profile, run, id)
		var b: = ui._button(ShopStock.item(id).name, _row_sub(id, reason))
		b.custom_minimum_size.y = 50
		b.toggle_mode = true
		b.button_pressed = id == selected
		ui._sub(b).text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		if reason == "Not enough cash":
			ui._sub(b).add_theme_color_override("font_color", Color("d9534a"))
		b.pressed.connect(_select_item.bind(id))
		list_box.add_child(b)
	_render_detail()


func _row_sub(id: String, reason: String) -> String:
	if reason in ["Owned", "Maxed", "Armor is full"]:
		return reason
	var it: = ShopStock.item(id)
	var extra: = ""
	match it.kind:
		"order":
			if reason=="Delivered today":return reason
			return "+$%d   ·   %d/%d packed"%[it.pay,Carry.count(run,it.item),it.qty]
		"bulk":
			return "+$%d   ·   Sell together"%ShopStock.price(run,id)
		"sell":
			extra = " · have %d" % int(run.items.get(it.item, 0))
		"ammo":
			extra = " · have %d" % _ammo_have(it.ammo)
		"throwable":
			extra = " · have %d" % int(run.get(id + "s", 0))
		"upgrade":
			extra = " · tier %d/%d" % [ShopStock.upgrade_tier(run, it.gun, it.stat), ShopStock.UPGRADES[it.stat].max]
	return "$%d%s" % [ShopStock.price(run, id), extra]


func _ammo_have(ammo_type: String) -> int:

	if ammo_type == "pistol":
		return int(run.get("ammo_reserve", 0))
	return int(run.ammo.get(ammo_type, 0))


func _render_detail() -> void :
	var has: = selected != ""
	buy_btn.visible = has
	if not has:
		name_label.text = ""
		desc_label.text = ""
		stats_label.text = ""
		price_label.text = ""
		return
	var it: = ShopStock.item(selected)
	name_label.text = it.name
	desc_label.text = it.desc
	stats_label.text = _stats_text(it)
	stats_label.visible=not stats_label.text.is_empty()
	var reason: = ShopStock.why_not(profile, run, selected)
	var payout:bool=it.kind in ["sell","order","bulk"]
	price_label.text = ("+$%d" if payout else "$%d") % ShopStock.price(run, selected)
	price_label.add_theme_color_override("font_color", Color("d9534a") if reason == "Not enough cash" else GameUI.C_TEXT)
	(buy_btn.get_meta("title") as Label).text = reason if reason != "" else {"upgrade":"Upgrade","sell":"Sell one","bulk":"Sell all valuables","order":"Deliver supplies"}.get(it.kind, "Buy")

	ui._set_primary(buy_btn, reason == "")
	ui._enable(buy_btn, reason == "")
	buy_btn.modulate.a = 1.0 if reason == "" else 0.85


func _stats_text(it: Dictionary) -> String:
	var gun: = ""
	if it.kind == "gun":
		gun = selected
	elif it.kind == "upgrade":
		gun = it.gun
	if gun == "":
		return ""
	var g: Dictionary = ShopStock.GUNS[gun]
	var dmg: = ShopStock.gun_stat(run, gun, "dmg")
	var dmg_text: = ("%.1f × %d" % [dmg, g.pellets]) if g.pellets > 1 else "%.1f" % dmg
	return "Damage %s   Fire rate %.1f/s   Mag %d   Reload %.1fs" % [
		dmg_text, 1.0 / g.cd, int(ShopStock.gun_stat(run, gun, "clip")), ShopStock.gun_stat(run, gun, "reload")]


static func allows_tab(locked: String, requested: String) -> bool:
	return locked == "" or requested == locked


func _select_category(c: String) -> void :
	if not allows_tab(locked_category, c) or (c=="Orders" and not at_truck):
		_apply_tab_lock()
		return
	category = c
	item_scroll.scroll_vertical=0
	selected = ""
	for b in cat_box.get_children():
		(b as Button).button_pressed = b.get_meta("category") == c
	refresh()


func _apply_tab_lock() -> void :
	if title_label:
		title_label.text = "Workbench" if locked_category == WorkbenchStation.OPEN_CATEGORY else ("Lusth’s Trading Post" if at_truck else "Gun store")
	if leave_btn:
		var leave_text: = "Leave bench" if locked_category != "" else "Leave store"
		if leave_btn.has_meta("title") and leave_btn.get_meta("title") is Label:
			(leave_btn.get_meta("title") as Label).text = leave_text
		else:
			leave_btn.text = leave_text
	if cat_box:
		for b in cat_box.get_children():
			var cat: = str(b.get_meta("category", ""))
			b.visible = allows_tab(locked_category, cat) and (cat!="Orders" or at_truck)
			(b as Button).disabled = not b.visible
	if craft_box:
		craft_box.visible = show_craft and locked_category == WorkbenchStation.OPEN_CATEGORY
		_refresh_craft()


func _select_item(id: String) -> void :
	selected = id
	item_selected.emit(id)
	refresh()


func fit_safe(sz: Vector2, safe: Rect2) -> void :
	if panel == null:
		return
	var left: = maxf(12.0, safe.position.x + 8.0)
	var top: = maxf(12.0, safe.position.y + 8.0)
	var bottom: = maxf(12.0, sz.y - safe.end.y + 8.0)
	var right: = maxf(12.0, sz.x - safe.end.x + 8.0)
	var compact:=sz.x-left-right<480.
	category_scroll.custom_minimum_size.x=106 if compact else 148
	cat_box.custom_minimum_size.x=92 if compact else 128
	title_label.add_theme_font_size_override("font_size",17 if compact else 23)
	cash_label.add_theme_font_size_override("font_size",15 if compact else 18)
	leave_btn.custom_minimum_size.y=46 if sz.y<500 else 56
	panel.offset_left = left
	panel.offset_top = top
	panel.offset_bottom = - bottom
	panel.offset_right = left + minf(600.0, maxf(240.0, sz.x - left - right))


func _build_panel() -> void :
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",ui._box(GameUI.C_PANEL,GameUI.C_LINE,10,10))
	panel.anchor_top = 0
	panel.anchor_bottom = 1
	panel.offset_left = 16
	panel.offset_top = 16
	panel.offset_bottom = -16
	panel.offset_right = 16 + 600
	add_child(panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	panel.add_child(v)

	var top: = HBoxContainer.new()
	var title: = ui._label("Gun store", 26)
	title_label = title
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	cash_label = ui._label("Cash: 0", 18, GameUI.C_ACCENT)
	top.add_child(cash_label)
	v.add_child(top)

	var body: = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	v.add_child(body)

	cat_box = VBoxContainer.new()
	cat_box.custom_minimum_size.x = 132
	cat_box.add_theme_constant_override("separation", 4)
	for c in ShopStock.categories():
		var b: = ui._button(c)
		b.custom_minimum_size.y = 44
		b.toggle_mode = true
		b.set_meta("category", c)
		b.pressed.connect(_select_category.bind(c))
		cat_box.add_child(b)
	category_scroll=ScrollContainer.new()
	category_scroll.custom_minimum_size.x=148
	category_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	category_scroll.add_child(cat_box)
	body.add_child(category_scroll)

	var right: = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	var scroll: = ScrollContainer.new()
	item_scroll=scroll
	scroll.custom_minimum_size.y=54
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)
	right.add_child(scroll)

	var detail: = PanelContainer.new()
	detail.add_theme_stylebox_override("panel", ui._box(GameUI.C_BTN, GameUI.C_LINE, 6, 8))
	var dv: = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	detail.add_child(dv)
	var name_row: = HBoxContainer.new()
	name_label = ui._label("", 18)
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	price_label = ui._label("", 18)
	name_row.add_child(price_label)
	dv.add_child(name_row)
	desc_label = ui._label("", 13, GameUI.C_MUTED)
	desc_label.custom_minimum_size.x=110
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(desc_label)
	stats_label = ui._label("", 12, GameUI.C_TEXT)
	stats_label.custom_minimum_size.x=110
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(stats_label)
	buy_btn = ui._primary("Buy")
	buy_btn.custom_minimum_size.y = 46
	buy_btn.pressed.connect( func():
		if selected != "":
			buy_pressed.emit(selected))
	dv.add_child(buy_btn)
	right.add_child(detail)

	craft_box = VBoxContainer.new()
	craft_box.add_theme_constant_override("separation", 4)
	craft_box.visible = false
	v.add_child(craft_box)

	var leave: = ui._button("Leave store")
	leave_btn = leave
	leave.custom_minimum_size.y = 58
	leave.pressed.connect( func(): leave_pressed.emit())
	v.add_child(leave)

func _refresh_craft() -> void :
	if craft_box == null:
		return
	for c in craft_box.get_children():
		c.queue_free()
	if not show_craft:
		return
	craft_box.add_child(ui._label("Craft", 16, GameUI.C_ACCENT))
	for output in Crafting.OUTPUTS:
		var rec: Dictionary = Crafting.recipe(output)
		var reason: = Crafting.why_not(run, output) if run else "No run"
		var label: = "%s" % rec.get("name", output)
		var b: = ui._button(label, reason if reason != "" else "Craft at the bench")
		b.custom_minimum_size.y = 40
		b.disabled = reason != ""
		var out_id: = str(output)
		b.pressed.connect( func(): craft_pressed.emit(out_id))
		craft_box.add_child(b)
