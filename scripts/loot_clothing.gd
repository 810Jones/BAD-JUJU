class_name Clothing




const SLOTS: = ["head", "neck", "hands", "torso", "eyes", "face", "top", "bottom"]

const PIECES: = {
	"wool_hat": {"slot": "head"}, 
	"scarf": {"slot": "neck"}, 
	"gloves": {"slot": "hands"}, 
	"hoodie": {"slot": "torso", "color": Color("5d636b")}, 
	"winter_coat": {"slot": "torso", "color": Color("7a3b2a")}, 
	"hazmat_suit": {"slot": "torso", "color": Color("d9c22e")}, 
	"base_top_red": {"slot": "top", "base": 1},
	"base_top_blue": {"slot": "top", "base": 2},
	"base_top_green": {"slot": "top", "base": 3},
	"base_top_coal": {"slot": "top", "base": 4},
	"base_top_gold": {"slot": "top", "base": 5},
	"base_pants_coal": {"slot": "bottom", "base": 1},
	"base_pants_khaki": {"slot": "bottom", "base": 2},
	"base_pants_wine": {"slot": "bottom", "base": 3},
	"bucket_hat": {"slot": "head", "item": "bucket"},
	"fedora": {"slot": "head", "item": "fedora"},
	"santa_hat": {"slot": "head", "item": "santa"},
	"black_frames": {"slot": "eyes", "item": "frames"},
	"round_shades": {"slot": "eyes", "item": "round"},
	"short_gloves": {"slot": "hands", "item": "gloves"},
	"medical_mask": {"slot": "face", "item": "medmask"},
}



static func warmth(run: Dictionary) -> int:
	var total: = 0
	for slot in run.get("worn", {}):
		total += int(LootTable.ITEMS[run.worn[slot]].get("warmth", 0))
	return total



static func max_warmth() -> int:
	var best: = {}
	for id in PIECES:
		var slot: String = PIECES[id].slot
		best[slot] = maxi(int(best.get(slot, 0)), int(LootTable.ITEMS[id].warmth))
	var total: = 0
	for slot in best:
		total += best[slot]
	return total




static func wear(run: Dictionary, id: String) -> String:
	if not PIECES.has(id):
		return "Not clothing"
	if Carry.count(run, id) <= 0:
		return "Not carried"
	var slot: String = PIECES[id].slot
	if not run.has("worn"):
		run.worn = {}
	if run.worn.has(slot):
		take_off(run, slot)
	run.items[id] -= 1
	if run.items[id] <= 0:
		run.items.erase(id)
	run.worn[slot] = id
	return ""


static func take_off(run: Dictionary, slot: String) -> void :
	var id: String = run.get("worn", {}).get(slot, "")
	if id == "":
		return
	run.worn.erase(slot)
	Carry.add_item(run, id, 1)



## What the survivor has on right now: their own body and hair, the outfit from a clothing store, then
## whatever they are wearing out of the bag on top of it.
static func dressed(look: Dictionary, run: Dictionary) -> Dictionary:
	var out: = Wardrobe.undressed(look)
	var outfit: Dictionary = run.get("outfit", {})
	var fits: = WardrobeItems.normalize_wear(outfit, out.body)
	for slot in WardrobeItems.CLOTHING:
		out.wear[slot] = fits[slot]
		out.dye[slot] = int(outfit.get("dye", {}).get(slot, 0))
	var worn: Dictionary = run.get("worn", {})
	for slot in worn:
		var piece: Dictionary = PIECES.get(worn[slot], {})
		if piece.has("item"):
			var target: = WardrobeItems.slot_of(piece.item)
			out.wear[target] = piece.item
			out.dye[target] = 0
		elif piece.has("base") and slot == "top":
			out.wear.top = ""
			out.shirt_color = piece.base
		elif piece.has("base"):
			# Overalls cover both halves, so putting on pants takes them off.
			if WardrobeItems.is_full(out.wear.top):
				out.wear.top = ""
			out.wear.bottom = ""
			out.pants_color = piece.base
			# Her starting pants cannot be recolored, so she gets the jeans in that color.
			if out.body == 1:
				out.wear.bottom = "jeans"
				out.dye.bottom = [0, 2, 10, 4][piece.base]
		elif slot == "head":
			out.wear.hat = ""
		elif slot == "hands":
			out.wear.gloves = ""
	var torso: String = worn.get("torso", "")
	if torso != "":
		out.shirt_tint = PIECES[torso].color
	return out
