class_name LootMarker
extends Marker3D

const REFILL_DAYS: = 3

@export var tier: = "common"

@export var theme: = "shelf"
var cache_name := ""
var searched_day: = -1
var prop: Node3D

var contents: Array = []

var search_tier: = "common"
var glow: OmniLight3D


func _ready() -> void :
	add_to_group("loot")

	if tier == "pile" or theme == "stash":
		return

	glow = OmniLight3D.new()
	glow.light_color = {"rare": LootTable.RARITY_COLORS.rare, "boss": LootTable.RARITY_COLORS.elite}.get(tier, LootTable.RARITY_COLORS.uncommon)
	glow.light_energy = 2.0 if tier in ["drop", "boss"] else 1.5
	glow.omni_range = 1.5 if tier == "drop" else 2.5
	glow.position.y = 0.8
	glow.shadow_enabled = false
	add_child(glow)



func is_full(day: int) -> bool:
	if theme == "stash" or tier in ["drop", "boss", "pile"]:
		return searched_day < 0
	return searched_day < 0 or day - searched_day >= REFILL_DAYS


func set_theme(t: String) -> void :
	theme = t
	if theme == "stash" and glow:
		glow.queue_free()
		glow = null


func set_searched(day: int) -> void :
	searched_day = day
	_refresh(day)


func _refresh(day: int) -> void :
	if glow:
		glow.visible = is_full(day) or (cache_name != "" and not contents.is_empty())
	if prop:
		prop.scale = Vector3.ONE * prop.get_meta("full_scale") * (1.0 if is_full(day) else 0.7)

# Only fixed park crates retain their unclaimed rolls. Loose drops stay transient.
func remember_cache(run:Dictionary) -> void:
	if cache_name.is_empty(): return
	if not run.has("park_caches"): run.park_caches={}
	var key:=LootTable.key(position)
	if contents.is_empty():
		run.park_caches.erase(key)
	else:
		run.park_caches[key]={"tier":search_tier,"day":searched_day,"items":contents.duplicate(true)}
	_refresh(int(run.day))

func restore_cache(run:Dictionary) -> void:
	contents=[]
	if cache_name.is_empty(): return
	var entry:Dictionary=run.get("park_caches",{}).get(LootTable.key(position),{})
	if int(entry.get("day",-1))!=searched_day:return
	search_tier=str(entry.get("tier",tier))
	for item in entry.get("items",[]):
		if is_full(int(run.day)) and not (item is Dictionary and item.get("stored",false)):continue
		if item is Dictionary and LootTable.ITEMS.has(item.get("item","")) and item.get("rarity","") in LootTable.RARITIES:
			var f:Dictionary=item.duplicate(true)
			f.amount=int(f.get("amount",1))
			f.kind=LootTable.ITEMS[f.item].kind
			contents.append(f)
