extends "res://scripts/menu/survivor_editor.gd"

const Progression := preload("res://scripts/progression.gd")

# Clothes for sale, tried on live. Bought pieces belong to the run and can be put
# back on, or recolored, at either store for free.
const STOCK := {
	"clan": {
		"tee": 25, "polo": 40, "sweater": 60, "tank": 25, "cami": 25, "mail": 180, "overalls": 90,
		"canvas": 45, "wool": 55, "shorts": 30, "leggings": 35, "boots": 70, "brown_shoes": 45,
		"bucket": 30, "gloves": 25, "long_gloves": 35, "medmask": 15,
	},
	"gate": {
		"stripe": 45, "jacket": 140, "blazer": 160, "jeans": 60, "cargo": 75,
		"black_shoes": 80, "trainers": 65, "blue_shoes": 50, "camo_shoes": 55,
		"fedora": 60, "m1": 90, "moto": 120, "santa": 20, "frames": 35, "round": 45,
	},
}
# The bag's clothing slot for each thing sold here.
const BAG_SLOT := {"top": "top", "bottom": "bottom", "hat": "head", "glasses": "eyes", "gloves": "hands", "mask": "face"}

var store := ""
var run: Dictionary
var profile: Profile
var cash: Label
var buy: Button

func _init() -> void:
	mode = "outfit"
	fields = [
		[["wear:top", "Top"], ["dye:top", "Top color"], ["wear:bottom", "Bottoms"], ["dye:bottom", "Bottoms color"], ["wear:shoes", "Shoes"], ["dye:shoes", "Shoe color"]],
		[["wear:hat", "Hat"], ["dye:hat", "Hat color"], ["wear:glasses", "Glasses"], ["dye:glasses", "Frame color"], ["wear:gloves", "Gloves"], ["dye:gloves", "Glove color"], ["wear:mask", "Mask"]],
	]
	tab_names = ["Clothes", "Extras"]
	close_pages = [1]

func _top(column: Control) -> void:
	cash = ui._label("", 15, GOLD)
	column.add_child(cash)

func _bottom(column: Control) -> void:
	var footer := _row(column)
	_button(footer, "Leave", cancel)
	buy = _button(footer, "Wear", confirm)
	buy.size_flags_stretch_ratio = 2.0
	buy.custom_minimum_size.y = 44
	buy.add_theme_font_size_override("font_size", 16)
	buy.add_theme_color_override("font_color", Color("101714"))
	buy.add_theme_color_override("font_hover_color", Color("101714"))
	buy.add_theme_stylebox_override("normal", _style(GOLD))
	buy.add_theme_stylebox_override("hover", _style(PAPER))
	buy.add_theme_stylebox_override("disabled", _style(Color("202c2d")))
	buy.add_theme_color_override("font_disabled_color", Color("9a948a"))

func open(id: String, who: Profile, current: Dictionary) -> void:
	store = id
	profile = who
	run = current
	header.text = WestValley.STORES[id].title.to_upper()
	original = Clothing.dressed(profile.look, run)
	draft = original.duplicate(true)
	select_page(0)
	refresh()

func _options(slot: String) -> Array:
	return WardrobeItems.options(slot, draft.body).filter(func(id): return id == "" or STOCK[store].has(id) or owned(id) or id == original.wear[slot])

func owned(id: String) -> bool:
	return id in run.get("closet", [])

# Clothes found as loot already sit in this slot.
func _from_bag(slot: String) -> bool:
	return BAG_SLOT.has(slot) and run.get("worn", {}).has(BAG_SLOT[slot]) and draft.wear[slot] == original.wear[slot]

func _shown(field: String) -> bool:
	if field.begins_with("dye:") and _from_bag(field.trim_prefix("dye:")):
		return false
	return super(field)

func _wear(slot: String, id: String) -> void:
	super(slot, id)
	# A looted base color or coat tints the starting clothes only.
	if slot == "top" and id == original.wear.top:
		draft.shirt_color = original.shirt_color
	elif slot == "top":
		draft.shirt_color = 0
	if slot == "bottom":
		draft.pants_color = original.pants_color if id == original.wear.bottom else 0
	if id == original.wear[slot]:
		draft.dye[slot] = original.dye[slot]

func price_of(id: String) -> int:
	return STOCK[store].get(id, 0)

func changed() -> Array:
	var out := []
	for slot in WardrobeItems.CLOTHING:
		if slot == "bottom" and WardrobeItems.is_full(draft.wear.top):
			continue
		if draft.wear[slot] != original.wear[slot] or draft.dye[slot] != original.dye[slot]:
			out.append(slot)
	return out

func cart() -> Array:
	return changed().map(func(slot): return draft.wear[slot]).filter(func(id): return id != "" and not id in original.wear.values() and not owned(id))

func total() -> int:
	return cart().reduce(func(sum, id): return sum + price_of(id), 0)

func refresh() -> void:
	super()
	for field in choices:
		var slot: String = field.trim_prefix("wear:")
		if not choices[field].has("plate") or draft.wear[slot] == "" or draft.wear[slot] == original.wear[slot]:
			continue
		var id: String = draft.wear[slot]
		choices[field].plate.text += "   owned" if owned(id) else "   " + Progression.money(price_of(id))
	var cost := total()
	cash.text = "You have " + Progression.money(profile.coins)
	buy.disabled = changed().is_empty() or cost > profile.coins
	if cost > profile.coins:
		buy.text = "Need %s more" % Progression.money(cost - profile.coins)
	elif cost > 0:
		buy.text = "Buy and wear   " + Progression.money(cost)
	else:
		buy.text = "Wear"

func cancel() -> void:
	ui.get_parent()._leave_clothing_store()

func confirm() -> void:
	var cost := total()
	var slots := changed()
	if slots.is_empty() or cost > profile.coins:
		return
	var bought := cart()
	profile.coins -= cost
	run.closet = run.get("closet", []) + bought
	var outfit: Dictionary = run.get("outfit", {"wear": {}, "dye": {}})
	for slot in slots:
		outfit.wear[slot] = draft.wear[slot]
		outfit.dye[slot] = draft.dye[slot]
		if BAG_SLOT.has(slot):
			Clothing.take_off(run, BAG_SLOT[slot])
	if WardrobeItems.is_full(draft.wear.top):
		Clothing.take_off(run, "bottom")
	run.outfit = outfit
	profile.save()
	if ui.audio and cost > 0:
		ui.audio.play("cash", null, -4, 0.02)
	cancel()
	ui.toast("New clothes on" if cost == 0 else "Bought for " + Progression.money(cost))
