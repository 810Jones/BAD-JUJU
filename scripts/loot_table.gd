class_name LootTable


const RARITIES: = ["common", "uncommon", "rare", "elite"]
const RARITY_COLORS: = {
	"common": Color("e8e4dc"), "uncommon": Color("6fd46a"), "rare": Color("5aa8ff"), "elite": Color("ffc93c"), 
}
const TIERS: = {
	"common": {"count": [3, 5], "weights": [60, 28, 11, 1]},
	"rare": {"count": [4, 7], "weights": [30, 38, 28, 4]},
	"drop": {"count": [1, 1], "weights": [55, 30, 14, 1]},
	"boss": {"count": [3, 5], "weights": [0, 30, 55, 15]},
}
const KINDS: = ["food", "medicine", "ammo", "weapon", "material", "valuable", "clothing"]



const ITEMS: = {
	"food": {"name": "Canned food", "kind": "food", "weight": 2, "value": 3}, 
	"water": {"name": "Water bottle", "kind": "food", "weight": 1, "value": 2}, 
	"medicine": {"name": "Medicine", "kind": "medicine", "weight": 1, "value": 8}, 
	"bandages": {"name": "Bandages", "kind": "medicine", "weight": 1, "value": 4}, 
	"ammo": {"name": "Ammo", "kind": "ammo", "weight": 1, "value": 0}, 
	"ammo_shotgun": {"name": "Shotgun shells", "kind": "ammo", "weight": 1, "value": 0}, 
	"ammo_smg": {"name": "SMG ammo", "kind": "ammo", "weight": 1, "value": 0}, 
	"ammo_rifle": {"name": "Rifle ammo", "kind": "ammo", "weight": 1, "value": 0}, 
	"wood": {"name": "Wood", "kind": "material", "weight": 2, "value": 2}, 
	"scrap": {"name": "Scrap metal", "kind": "material", "weight": 2, "value": 3}, 
	"nails": {"name": "Nails", "kind": "material", "weight": 1, "value": 2}, 

	"fuel": {"name": "Fuel can", "kind": "material", "weight": 3, "value": 6}, 


	"circuit_board": {"name": "Circuit board", "kind": "material", "weight": 1, "value": 40}, 
	"coil": {"name": "Generator coil", "kind": "material", "weight": 4, "value": 90}, 
	"cash": {"name": "Cash", "kind": "valuable", "weight": 0, "value": 1}, 
	"phone": {"name": "Old phone", "kind": "valuable", "weight": 1, "value": 12}, 
	"watch": {"name": "Wristwatch", "kind": "valuable", "weight": 1, "value": 25}, 
	"ring": {"name": "Gold ring", "kind": "valuable", "weight": 1, "value": 45}, 
	"necklace": {"name": "Pearl necklace", "kind": "valuable", "weight": 1, "value": 80}, 
	"gold_bar": {"name": "Gold bar", "kind": "valuable", "weight": 3, "value": 160}, 
	"wool_hat": {"name": "Wool hat", "kind": "clothing", "weight": 1, "value": 5, "warmth": 1}, 
	"scarf": {"name": "Scarf", "kind": "clothing", "weight": 1, "value": 4, "warmth": 1}, 
	"gloves": {"name": "Work gloves", "kind": "clothing", "weight": 1, "value": 6, "warmth": 1}, 
	"hoodie": {"name": "Hoodie", "kind": "clothing", "weight": 2, "value": 10, "warmth": 2}, 
	"winter_coat": {"name": "Winter coat", "kind": "clothing", "weight": 4, "value": 30, "warmth": 4}, 

	# Base wear recolors the clothes the survivor starts in. The rest are fitted pieces from the wardrobe.
	"base_top_red": {"name": "Red base top", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_top_blue": {"name": "Blue base top", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_top_green": {"name": "Green base top", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_top_coal": {"name": "Coal base top", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_top_gold": {"name": "Gold base top", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_pants_coal": {"name": "Coal base pants", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_pants_khaki": {"name": "Khaki base pants", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"base_pants_wine": {"name": "Wine base pants", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},
	"bucket_hat": {"name": "Bucket hat", "kind": "clothing", "weight": 1, "value": 6, "warmth": 0},
	"fedora": {"name": "Fedora", "kind": "clothing", "weight": 1, "value": 9, "warmth": 0},
	"santa_hat": {"name": "Santa hat", "kind": "clothing", "weight": 1, "value": 5, "warmth": 1},
	"black_frames": {"name": "Black frames", "kind": "clothing", "weight": 1, "value": 7, "warmth": 0},
	"round_shades": {"name": "Round shades", "kind": "clothing", "weight": 1, "value": 8, "warmth": 0},
	"short_gloves": {"name": "Short gloves", "kind": "clothing", "weight": 1, "value": 5, "warmth": 0},
	"medical_mask": {"name": "Medical mask", "kind": "clothing", "weight": 1, "value": 4, "warmth": 0},

	"hazmat_suit": {"name": "Hazmat suit", "kind": "clothing", "weight": 5, "value": 45, "warmth": 1}, 
	"bat": {"name": "Baseball bat", "kind": "weapon", "weight": 5, "value": 5}, 
	"crowbar": {"name": "Crowbar", "kind": "weapon", "weight": 4, "value": 4}, 
	"kitchen_knife": {"name": "Kitchen knife", "kind": "weapon", "weight": 1, "value": 3}, 
	"hockey_stick": {"name": "Hockey stick", "kind": "weapon", "weight": 3, "value": 3}, 
	"shovel": {"name": "Shovel", "kind": "weapon", "weight": 6, "value": 5}, 
	"spiked_bat": {"name": "Spiked bat", "kind": "weapon", "weight": 6, "value": 15}, 
	"machete": {"name": "Machete", "kind": "weapon", "weight": 5, "value": 30}, 
	"axe": {"name": "Axe", "kind": "weapon", "weight": 8, "value": 45}, 
	"sledgehammer": {"name": "Sledgehammer", "kind": "weapon", "weight": 12, "value": 70}, 
	"pistol": {"name": "Pistol", "kind": "weapon", "weight": 5, "value": 20}, 
	"revolver": {"name": "Revolver", "kind": "weapon", "weight": 6, "value": 45}, 
	"shotgun": {"name": "Pump shotgun", "kind": "weapon", "weight": 8, "value": 75}, 
	"smg": {"name": "SMG", "kind": "weapon", "weight": 7, "value": 11250}, 
	"rifle": {"name": "Assault rifle", "kind": "weapon", "weight": 10, "value": 18750}, 
	"hunting_rifle": {"name": "Hunting rifle", "kind": "weapon", "weight": 10, "value": 130}, 
	"grenade": {"name": "Grenade", "kind": "weapon", "weight": 1, "value": 12}, 
	"molotov": {"name": "Molotov", "kind": "weapon", "weight": 2, "value": 10}, 
	"scope": {"name": "Gun scope", "kind": "material", "weight": 2, "value": 25}, 
	"light": {"name": "Weapon light", "kind": "material", "weight": 1, "value": 15}, 
	"smoke_bomb": {"name": "Smoke bomb", "kind": "material", "weight": 1, "value": 8}, 
	"cover": {"name": "Deployable cover", "kind": "material", "weight": 6, "value": 12}, 
}

const POOLS: = {
	"common": [["cash", 8, 20], ["cash", 8, 20], ["food", 1, 1], ["water", 1, 2], ["ammo", 6, 12], ["ammo", 6, 12], 
		["bandages", 1, 1], ["wood", 1, 2], ["scrap", 1, 1], ["nails", 1, 3], ["fuel", 1, 1], ["phone", 1, 1], ["watch", 1, 1], 
		["wool_hat", 1, 1], ["scarf", 1, 1], ["base_wear", 1, 1], ["accessory", 1, 1], ["crowbar", 1, 1], ["kitchen_knife", 1, 1], ["hockey_stick", 1, 1], 
		["shovel", 1, 1]], 
	"uncommon": [["scrap", 1, 2], ["wood", 2, 3], ["fuel", 1, 2], ["medicine", 1, 1], ["bandages", 1, 2], ["water", 2, 3], ["cash", 20, 35], 
		["spiked_bat", 1, 1], ["machete", 1, 1], ["watch", 1, 1], ["gloves", 1, 1], ["accessory", 1, 1], ["base_wear", 1, 1], ["ammo", 10, 16], 
		["smoke_bomb", 1, 1], ["cover", 1, 1]], 
	"rare": [["pistol", 1, 1], ["ammo", 12, 24], ["scrap", 2, 3], ["nails", 3, 5], ["circuit_board", 1, 1], ["medicine", 1, 2], ["axe", 1, 1], 
		["ring", 1, 1], ["hoodie", 1, 1], ["winter_coat", 1, 1], ["scope", 1, 1], ["light", 1, 1]], 
	"elite": [["sledgehammer", 1, 1], ["cash", 50, 100], ["scrap", 3, 5], ["circuit_board", 1, 2], ["necklace", 1, 1], ["gold_bar", 1, 1], 
		["winter_coat", 1, 1]], 
}

# One pool entry each, so the new pieces do not crowd out warm clothes. roll() picks which one it is.
const GROUPS: = {
	"base_wear": ["base_top_red", "base_top_blue", "base_top_green", "base_top_coal", "base_top_gold", "base_pants_coal", "base_pants_khaki", "base_pants_wine"],
	"accessory": ["bucket_hat", "fedora", "santa_hat", "black_frames", "round_shades", "short_gloves", "medical_mask"],
}

const ELITE_DAY: = 2
const MELEE_DROPS: = ["crowbar", "kitchen_knife", "hockey_stick", "shovel", "spiked_bat", "machete", "axe", "sledgehammer"]

const THEMES: = {
	"fridge": {"food": 1}, 
	"cabinet": {"medicine": 5, "valuable": 1}, 
	"dresser": {"clothing": 3, "valuable": 2}, 
	"desk": {"valuable": 4, "ammo": 1, "medicine": 1}, 
	"toolbox": {"material": 5, "weapon": 1}, 
	"gun_locker": {"ammo": 3, "weapon": 2}, 
	"shelf": {"food": 1, "medicine": 1, "ammo": 1, "weapon": 1, "material": 1, "valuable": 1, "clothing": 1}, 
	"stash": {"food": 1, "medicine": 1, "ammo": 1, "weapon": 1, "material": 1, "valuable": 1, "clothing": 1}, 


	"forest": {"valuable": 3, "food": 3, "ammo": 2, "medicine": 2, "material": 2, "weapon": 1, "clothing": 1},
}


const THEME_ITEMS: = {
	"forest": ["cash", "food", "water", "ammo", "bandages", "medicine", "wood", "scrap", "nails", "fuel", "phone", "watch", "wool_hat", "scarf", "gloves", "base_wear", "accessory", "hoodie", "winter_coat", "pistol", "circuit_board", "ring", "necklace", "gold_bar"],
}




const LADDER: = ["common", "rare"]



const ZONE_DANGER: = {"radiation": 1}






static func search_tier(base: String, zone: = "", bonus: = 0) -> String:
	var level: = LADDER.find(base)
	if level < 0:
		return base
	level = maxi(level, int(ZONE_DANGER.get(zone, 0)))
	return LADDER[mini(level + bonus, LADDER.size() - 1)]


static func find(item: String, amount: int, rarity: String) -> Dictionary:
	return {"item": item, "kind": ITEMS[item].kind, "amount": amount, "rarity": rarity}







static func roll(tier: String, rng: RandomNumberGenerator, owned: Dictionary, theme: = "shelf", day: = ELITE_DAY) -> Array:
	var t: Dictionary = TIERS[tier]
	if not THEMES.has(theme):
		push_error("LootTable.roll: unknown container theme '%s', rolling as a shelf" % theme)
		theme = "shelf"
	var weights: Dictionary = THEMES[theme]
	var have: = {"pistol": owned.pistol, "melee": owned.melee.duplicate()}
	var finds: = []
	var count: = rng.randi_range(t.count[0], t.count[1])
	for i in count:
		var rarity: = _pick_rarity(t.weights, rng)
		if rarity == "elite" and day < ELITE_DAY:
			rarity = "rare"
		var allow: Array = THEME_ITEMS.get(theme, [])
		var options: = _options(POOLS[rarity], weights, have, allow)

		while options.is_empty():
			rarity = RARITIES[RARITIES.find(rarity) - 1]
			options = _options(POOLS[rarity], weights, have, allow)
		var kind: = _pick_kind(options, weights, rng)
		var e: Array = options[kind][rng.randi() % options[kind].size()]
		var id: String = e[0]
		if GROUPS.has(id):
			id = GROUPS[id][rng.randi() % GROUPS[id].size()]
		if kind == "weapon":
			if _owns(have, id):
				finds.append(find("cash", 15 * (RARITIES.find(rarity) + 1), rarity))
				continue
			if id == "pistol":
				have.pistol = true
			else:
				have.melee.append(id)
		finds.append(find(id, rng.randi_range(e[1], e[2]), rarity))
	return finds


static func _owns(have: Dictionary, id: String) -> bool:
	return have.pistol if id == "pistol" else have.melee.has(id)



static func _options(pool: Array, weights: Dictionary, have: Dictionary, allow: Array = []) -> Dictionary:
	var out: = {}
	for e in pool:
		if not allow.is_empty() and not allow.has(e[0]):
			continue
		var kind: String = "clothing" if GROUPS.has(e[0]) else ITEMS[e[0]].kind
		if kind == "weapon" and e[0] != "pistol":
			continue
		if weights.get(kind, 0) <= 0:
			continue
		if kind == "weapon" and _owns(have, e[0]) and not weights.has("valuable"):
			continue
		if not out.has(kind):
			out[kind] = []
		out[kind].append(e)
	return out


static func _pick_kind(options: Dictionary, weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total: = 0
	for k in options:
		total += int(weights[k])
	var r: = rng.randi() % total
	for k in options:
		r -= int(weights[k])
		if r < 0:
			return k
	return options.keys()[0]


static func _pick_rarity(weights: Array, rng: RandomNumberGenerator) -> String:
	var r: = rng.randi() % 100
	for i in weights.size():
		r -= weights[i]
		if r < 0:
			return RARITIES[i]
	return RARITIES[0]


static func key(pos: Vector3) -> String:
	return "%d,%d" % [roundi(pos.x), roundi(pos.z)]



static func migrate_keys(searched: Dictionary, keys: Array) -> Dictionary:
	var out: = {}
	for k in searched:
		if str(k).is_valid_int():
			var i: = int(k)
			if i < keys.size():
				out[keys[i]] = searched[k]
		else:
			out[k] = searched[k]
	return out




static func migrate_run(run: Dictionary) -> void :
	var items: Dictionary = run.get("items", {})
	for id in items:
		items[id] = maxi(0, int(items[id]))
	if run.has("materials"):
		var n: = int(run.materials)
		if n > 0:
			items.scrap = int(items.get("scrap", 0)) + n
		run.erase("materials")
	run.items = items

# Guarantee a useful local supply in addition to the randomized search.
const CACHE_NOTES := {
	"Camp first aid":"Head west to the windmill. Look for nails by the workbench.",
	"Campsite":"Look for the red outhouse. The first aid kit is beside it.",
	"Wreck supplies":"Ammo in the pickup crate farther down the ravine.",
	"Supply convoy":"Look for the radio mast. Evac left food there.",
	"Evacuation kit":"Medical supplies by the next wreck, toward the cave.",
	"Field hospital":"The bunker entrance is just beyond this truck.",
	"Ranger Station":"Check the vehicles east of here for spare fuel.",
	"Road's End":"Rangers kept medicine west of the parking lot.",
	"Old Logging Camp":"Campers left food southeast of the logging camp.",
	"Flower Meadow":"Check the boathouse to the east for clean water.",
	"Mirror Lake":"Leave the water by the low bank south of the pier. Bandages are in the meadow west of here.",
	"The Broken Walls":"The temple northwest of here still holds valuables."
}

# Only directions actually given by a note can reveal another supply site.
const CACHE_LEADS := {
	"Camp first aid":"Old Logging Camp",
	"Campsite":"Camp first aid",
	"Wreck supplies":"Supply convoy", "Supply convoy":"Evacuation kit",
	"Evacuation kit":"Field hospital", "Ranger Station":"Road's End",
	"Road's End":"Ranger Station", "Old Logging Camp":"Campsite",
	"Flower Meadow":"Mirror Lake", "Mirror Lake":"Flower Meadow",
	"The Broken Walls":"Temple of Seven Rings"
}

const LOCAL_SUPPLIES := {
	"Camp first aid":["bandages",3],
	"Wreck supplies":["bandages",2], "Supply convoy":["ammo",8],
	"Evacuation kit":["food",2], "Field hospital":["medicine",2],
	"The Ravine":["water",2], "Burned Heights":["fuel",1],
	"Harim":["gloves",1], "The Jungle":["medicine",1],
	"Mine Shaft":["scrap",3], "The Fallen Bird":["circuit_board",1],
	"Gun Trailer":["ammo",10], "The Overlook":["water",2],
	"The Great Falls":["water",2], "Rope Bridge":["nails",3],
	"Clan of the Mother Tree":["food",2], "Foggy Pass":["scarf",1],
	"Fallen Log":["wood",2], "Pine Forest":["bandages",2],
	"Ranger Station":["medicine",2], "Road's End":["fuel",1],
	"Temple of Seven Rings":["necklace",1], "The Broken Walls":["ring",1],
	"Old Logging Camp":["nails",5], "Mirror Lake":["water",3],
	"Flower Meadow":["bandages",3], "Campsite":["food",2],
	"Stilt Village":["medicine",2], "The Drowned End":["circuit_board",1],
	"The Swamp":["bandages",3], "Abandoned School":["medicine",2]
}

# One large pocket of cash per named location. Repeated crates at a
# campsite retain their smaller first-open roll. No refill pays it again.
static func first_pay(rare:bool,new_site:bool,ravine:bool)->int:
	if not new_site:return 100 if rare else 40
	if ravine:return 180 if rare else 125
	return 600 if rare else 480

static func provision_cache(finds:Array,site:String,first:bool,rare:bool,new_site:=false,ravine:=false)->void:
	var supply:Array=LOCAL_SUPPLIES.get(site,["bandages",2])
	var valuable:bool=ITEMS[supply[0]].value>=40
	finds.append(find(supply[0],supply[1],"rare" if valuable else "uncommon"))
	if first:
		finds.push_front(find("cash",first_pay(rare,new_site,ravine),"rare" if rare else "uncommon"))
