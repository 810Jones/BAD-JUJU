extends RefCounted
# Campaign-local progression. Route destinations use the same stable keys as
# saved crates. No inventory, cash or random roll is duplicated here.
const KITS := {
	"index":{"name":"Supply index","item":"scrap","qty":2,"cost":90},
	"scanner":{"name":"Rare cache scanner","item":"circuit_board","qty":1,"cost":180}
}

static func state(run:Dictionary)->Dictionary:
	if not run.get("outings") is Dictionary:run.outings={}
	return run.outings

static func eligible(run:Dictionary,id:String)->bool:
	if not KITS.has(id):return false
	var data:=state(run)
	if data.get(id,false):return false
	if id=="index":return int(data.get("completed",0))>=1
	return data.get("index",false) and run.get("forest_story",{}).get("radio_unlocked",false)

static func install(run:Dictionary,profile:Profile,id:String,pay_cash:bool)->bool:
	if not eligible(run,id):return false
	var kit:Dictionary=KITS[id]
	if pay_cash:
		if profile.coins<int(kit.cost):return false
		profile.coins-=int(kit.cost)
	else:
		var count:=Carry.count(run,kit.item)
		if count<int(kit.qty):return false
		if count==int(kit.qty):run.items.erase(kit.item)
		else:run.items[kit.item]=count-int(kit.qty)
	state(run)[id]=true
	return true

static func local_item(site:String)->String:
	return LootTable.LOCAL_SUPPLIES.get(site,["bandages",2])[0]

static func available(run:Dictionary,m:LootMarker,below:bool)->bool:
	if m.cache_name.is_empty() or m.tier in ["drop","boss","pile"]:return false
	if Minimap.cache_below(m.position)!=below:return false
	if not below and not run.get("school_passed",false):
		if Marsh.contains(m.position) or m.cache_name in ["The Swamp","Stilt Village","The Drowned End"]:return false
	if m.cache_name=="Abandoned School" and not run.get("forest_story",{}).get("school_known",false):return false
	if m.cache_name=="Gun Trailer" and not run.get("forest_story",{}).get("food_truck_known",false):return false
	if m.is_full(int(run.day)):return true
	if int(state(run).get("claimed",{}).get(LootTable.key(m.position),-1))>=m.searched_day:return false
	return m.contents.any(func(f):return not f.get("stored",false))

static func options(run:Dictionary,markers:Array,origin:Vector3,below:bool)->Array:
	var data:=state(run)
	var choices:={}
	var history:Dictionary=run.get("supply_sites",{})
	for m:LootMarker in markers:
		if not available(run,m,below):continue
		var distance:=m.position.distance_to(origin)
		if distance<10.:continue
		var kinds:=["Nearby"]
		if not history.has(m.cache_name):
			kinds.append("Uncharted")
			if not choices.has("Expedition") or distance>choices.Expedition.distance:
				choices.Expedition={"kind":"Expedition","distance":distance,"marker":m}
		if data.get("index",false):
			var item:=local_item(m.cache_name)
			if m.is_full(int(run.day)) or m.contents.any(func(f):return f.item==item and not f.get("stored",false)):
				kinds.append(str(LootTable.ITEMS[item].name))
		if data.get("scanner",false) and m.tier=="rare" and m.is_full(int(run.day)):kinds.append("Rare")
		for kind in kinds:
			if not choices.has(kind) or distance<choices[kind].distance:
				choices[kind]={"kind":kind,"distance":distance,"marker":m}
	var rows:=[]
	var by_marker:={}
	for row in choices.values():
		var marker:LootMarker=row.marker
		if by_marker.has(marker):
			var existing:Dictionary=by_marker[marker]
			if row.kind=="Uncharted":existing.kind="Uncharted"
			elif row.kind in ["Nearby","Expedition"]:continue
			elif row.kind=="Rare":existing.rare=true
			else:existing.supply=row.kind
		else:
			by_marker[marker]=row
			rows.append(row)
	rows.sort_custom(func(a,b):return a.distance<b.distance)
	return rows

static func begin(run:Dictionary,m:LootMarker)->void:
	var data:=state(run)
	data.active={"key":LootTable.key(m.position),"site":m.cache_name,"day":int(run.day)}

# Opening, previewing, storing and withdrawing never count. A second pickup
# from the same roll cannot advance progress even if the player pins it again.
static func secure(run:Dictionary,m:LootMarker,stack:Dictionary)->String:
	if stack.get("stored",false) or m.cache_name.is_empty():return ""
	var data:=state(run)
	var key:=LootTable.key(m.position)
	if data.get("active",{}).get("key","")!=key:return ""
	data.erase("active")
	if not data.has("claimed"):data.claimed={}
	if int(data.claimed.get(key,-1))>=m.searched_day:return ""
	data.claimed[key]=m.searched_day
	data.completed=int(data.get("completed",0))+1
	data.last=m.cache_name
	return "Trip %d secured · %s"%[data.completed,"Index available" if data.completed==1 else m.cache_name]
