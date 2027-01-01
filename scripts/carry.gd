class_name Carry



const ROUNDS_PER_WEIGHT: = 20
const LIMIT: = 30

const PACK_MILESTONES := [1,3,6,10,15]
const PACK_GAIN := 6

static func capacity(run:Dictionary)->int:
	var sites:int=run.get("supply_sites",{}).size()
	# The two mandatory truck searches grant storage for their rewards.
	# Derive it from progress so reloads and older saves receive it exactly once.
	var story:Dictionary=run.get("forest_story",{})
	var chapter:=int(story.get("chapter",0))
	var limit:=LIMIT
	if chapter>2:limit+=10
	elif chapter==2 and int(story.get("count",0))>0:limit+=6
	# Mandatory rewards come with matching pockets, even in existing saves.
	# Use the maximum increase in ammo weight across all partial stacks.
	var granted:Array=run.get("level_rewards_granted",[])
	if "field_kit" in granted:limit+=item_weight("medicine")
	if "spare_fuel" in granted:limit+=item_weight("fuel")
	if "resupply" in granted:limit+=ceili(12.0/ROUNDS_PER_WEIGHT)
	var marsh_step:=int(run.get("marsh",{}).get("step",0))
	if marsh_step>=1:limit+=2*item_weight("food")+ceili(24.0/ROUNDS_PER_WEIGHT)
	if marsh_step>=3:limit+=2*item_weight("medicine")
	for target in PACK_MILESTONES:
		if sites<target:break
		limit+=PACK_GAIN
	return limit

static func discover(run:Dictionary,site:String)->bool:
	if site.is_empty():return false
	if not run.has("supply_sites"):run.supply_sites={}
	if run.supply_sites.has(site):return false
	run.supply_sites[site]=true
	return run.supply_sites.size() in PACK_MILESTONES

static func pack_progress(run:Dictionary)->String:
	var sites:int=run.get("supply_sites",{}).size()
	for target in PACK_MILESTONES:
		if sites<target:return "Supply locations %d/%d · Next pack +%d"%[sites,target,PACK_GAIN]
	return "Pack fully upgraded · Capacity %d"%capacity(run)


const OVERLOAD_SPEED: = 0.25


static func weight(run: Dictionary) -> int:
	var w: int = run.food * item_weight("food") + run.medicine * item_weight("medicine")
	w += int(run.get("grenades", 0)) * item_weight("grenade") + int(run.get("molotovs", 0)) * item_weight("molotov")
	w += int(run.get("smoke_bombs", 0)) * item_weight("smoke_bomb")
	var items: Dictionary = run.get("items", {})
	for id in items:
		w += int(items[id]) * item_weight(id)
	var worn: Dictionary = run.get("worn", {})
	for slot in worn:
		w += item_weight(worn[slot])
	var rounds: int = run.ammo_reserve
	for t in run.get("ammo", {}):
		rounds += int(run.ammo[t])
	w += ceili(rounds / float(ROUNDS_PER_WEIGHT))
	for m in run.melee_owned:
		w += item_weight(m)
	if run.pistol_owned:
		w += item_weight("pistol")
	for g in run.get("guns", []):
		if g != "pistol":
			w += item_weight(g)
	return w



static func item_weight(id: String) -> int:
	return LootTable.ITEMS[id].weight if LootTable.ITEMS.has(id) else 5


static func speed_factor(w: int, limit:int=LIMIT) -> float:
	return 1.0 if w <= limit else OVERLOAD_SPEED



static func find_weight(f: Dictionary) -> int:
	if f.kind == "ammo":
		return ceili(f.amount / float(ROUNDS_PER_WEIGHT))
	return item_weight(f.item) * f.amount



static func droppable(run: Dictionary) -> Array:
	var out: = []
	for k in ["food", "medicine"]:
		if run[k] > 0:
			out.append(k)
	var items: Dictionary = run.get("items", {})
	for id in items:
		if items[id] > 0:
			out.append(id)
	if run.ammo_reserve > 0:
		out.append("ammo")
	for type in run.get("ammo", {}):
		if int(run.ammo[type]) > 0 and type in ["shotgun", "smg", "rifle"]:
			out.append("ammo_" + type)
	if run.pistol_owned:
		out.append("pistol")
	for gun in run.get("guns", []):
		if ShopStock.GUNS.has(gun) and not out.has(gun):
			out.append(gun)
	if run.melee_owned.size() > 1:
		out.append_array(run.melee_owned)
	return out



static func take_out(run: Dictionary, key: String) -> Dictionary:
	if ShopStock.GUNS.has(key):
		return _take_gun(run, key)
	if key.begins_with("ammo_"):
		var type: = key.trim_prefix("ammo_")
		var amount: = mini(ROUNDS_PER_WEIGHT, int(run.get("ammo", {}).get(type, 0)))
		if amount <= 0 or not LootTable.ITEMS.has(key):
			return {}
		run.ammo[type] -= amount
		return LootTable.find(key, amount, "common")
	match key:
		"food", "medicine":
			run[key] -= 1
			return LootTable.find(key, 1, "common")
		"ammo":
			var n: int = mini(ROUNDS_PER_WEIGHT, run.ammo_reserve)
			run.ammo_reserve -= n
			return LootTable.find("ammo", n, "common")
	var items: Dictionary = run.get("items", {})
	if items.has(key):
		items[key] -= 1
		if items[key] <= 0:
			items.erase(key)
		return LootTable.find(key, 1, "common")
	run.melee_owned.erase(key)
	if run.melee == key:
		run.melee = run.melee_owned[0]
	return LootTable.find(key, 1, "common")



static func _take_gun(run: Dictionary, key: String) -> Dictionary:
	var guns: Array = run.get("guns", [])
	if (key == "pistol" and not run.get("pistol_owned", false)) or (key != "pistol" and not guns.has(key)):
		return {}
	var find: = LootTable.find(key, 1, "rare")
	if key == "pistol":
		find.clip = int(run.get("ammo_clip", 0))
		run.ammo_clip = 0
		run.pistol_owned = false
	else:
		find.clip = int(run.get("clips", {}).get(key, 0))
	guns.erase(key)
	if run.has("clips"):
		run.clips.erase(key)
	var owned: = []
	if run.get("pistol_owned", false):
		owned.append("pistol")
	owned.append_array(guns)
	if not owned.has(run.get("gun", "pistol")):
		run.gun = owned[0] if not owned.is_empty() else "pistol"
		run.reloading = 0.0
	if owned.is_empty():
		run.weapon = "melee"
	return find

static func count(run: Dictionary, id: String) -> int:
	return int(run.get("items", {}).get(id, 0))



static func add_item(run: Dictionary, id: String, n: int) -> void :
	if id in ["food", "medicine"]:
		run[id] += n
		return
	if not run.has("items"):
		run.items = {}
	run.items[id] = int(run.items.get(id, 0)) + n
