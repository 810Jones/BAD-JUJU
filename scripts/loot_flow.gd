class_name LootFlow
extends Node




var game: Node3D
var loot_rng: = RandomNumberGenerator.new()
var open_loot: LootMarker
# Marker -> spare capacity when nothing fit, or null for a normal dismissal.
var dismissed:Dictionary={}
var bag_open: = false
const TRUCK_PIN:="lusth_truck"
var journal_truck:=false
const Outing=preload("res://scripts/outing.gd")
var routes_open:=false
var route_actions:=[]
var journal_open:=false
var journal_entries:Array[LootMarker]=[]

var storage_open:=false
const TRAIL_RESERVE:={"food":2,"medicine":2,"water":3,"bandages":3}
const EXTRA_LABELS:={"food":"food","medicine":"meds","water":"water","bandages":"wraps"}
const STORE_EXTRAS:="@extras"
var offered_extras:={}

var storage_keys:Array[String]=[]
var bag_keys: Array = []
var nearby_drops:Array[LootMarker]=[]
var loot_area: = ""

func _loot_markers() -> Array:
	return get_tree().get_nodes_in_group("loot")


func _update_loot() -> void :
	var area: = "forest" if game.world.forest_only else MapLayout.area_at(game.player.position)
	if area != loot_area and not game.world.forest_only:
		print("loot: entered %s, cleared ground loot" % area)
		loot_area = area
		_clear_ground_loot()
	if open_loot and ( not is_instance_valid(open_loot) or open_loot.position.distance_to(game.player.position) > 2.5):
		_close_loot()
	# A small sidestep during combat should not reopen the same panel.
	# Leave named caches accessible through Bag while circling the site.
	for marker in dismissed.keys():
		if not is_instance_valid(marker):
			dismissed.erase(marker)
			continue
		var gap:float=marker.position.distance_to(game.player.position)
		if gap<=2.5:continue
		if gap<8.0 and dismissed[marker]!=null and not marker.is_full(game.run.day):
			if Carry.capacity(game.run)-Carry.weight(game.run)<=dismissed[marker]:continue
		dismissed.erase(marker)
	if bag_open or is_instance_valid(open_loot):return
	for m: LootMarker in _loot_markers():
		if m in dismissed or m.position.distance_to(game.player.position) > 1.6:
			continue
		if m.tier != "pile" and m.is_full(game.run.day):
			m.search_tier = LootTable.search_tier(m.tier, MapLayout.area_at(m.position), Difficulty.loot_tier_bonus(game.run))
			print("loot: searching %s (%s) as %s" % [m.theme, m.tier, m.search_tier])
			var finds: Array
			if m.has_method("roll_prop_contents"):
				finds = m.roll_prop_contents()
			else:
				finds = LootTable.roll(m.search_tier, loot_rng, {"pistol": game.run.pistol_owned, "melee": game.run.melee_owned}, m.theme, int(game.run.day))
			if game.get("world") != null and game.world.get("map_zones") != null:
				finds = game.world.map_zones.hazmat_bonus(m, finds, int(game.run.day))
			if m.theme=="forest" and m.tier=="common":
				if m.position.distance_to(game._woods_spawn())<8:
					finds.append(LootTable.find("wood",2,"common"))
					finds.append(LootTable.find("food",1,"common"))
					finds.append(LootTable.find("medicine",1,"uncommon"))
				if game.profile.add_xp(100): game._on_level_up()
			if not m.cache_name.is_empty():
				var new_site:bool=_can_plan() and not game.run.get("supply_sites",{}).has(m.cache_name)
				if Carry.discover(game.run,m.cache_name):
					game.ui.toast("Pack upgraded · Capacity %d (+%d)"%[Carry.capacity(game.run),Carry.PACK_GAIN])
				if game.run.has("forest_story"):game.run.forest_story.found_cache=true
				LootTable.provision_cache(finds,m.cache_name,m.searched_day<0,m.tier=="rare",new_site,_in_ravine(m))
			if not m.cache_name.is_empty():
				for stack in m.contents:
					if stack.get("stored",false):finds.append(stack)
			m.contents = finds
			m.set_searched(game.run.day)
			m.remember_cache(game.run)
			if m.tier != "drop" and m.tier != "boss":
				game.run.loot_searched[LootTable.key(m.position)] = game.run.day
			# Persist the first roll and its XP before the player can leave or reload.
			if m.cache_name!="" or (m.theme=="forest" and m.tier=="common"):
				game._save_run()
			if m.tier!="drop":game.audio.play("ui_click", null, -6, 0.05)
		elif m.contents.is_empty():
			continue
		if m.tier=="drop":
			# Preserve the actual roll and its prop. Avoid repeatedly opening
			# a panel with no safe pickup, or covering an active melee fight.
			if game.zombies.any(func(z):return is_instance_valid(z) and not z.dead and z.position.distance_squared_to(game.player.position)<25.):
				dismissed[m]=null
				continue
			if _pickup_plan(game.run,m.contents,true).picks.is_empty():
				dismissed[m]=Carry.capacity(game.run)-Carry.weight(game.run)
				continue
			game.audio.play("ui_click",null,-6,.05)
		open_loot = m
		_show_loot()
		return


func _show_loot() -> void :
	var w: = Carry.weight(game.run)
	var rows: = []
	for f in open_loot.contents:
		var fw: = Carry.find_weight(f)
		var hint:=ShopStock.trade_hint(game.run,f.item,int(f.amount))
		var detail:String=f.rarity.capitalize() if hint.is_empty() else hint
		var fits:=fitting_count(game.run,f)
		if f.get("stored",false) and fits<int(f.amount):
			detail="Room for %d of %d"%[fits,f.amount]
		elif fits<int(f.amount):detail+=" · overload"
		else:detail+=" · weight %d"%fw
		var title:=("Stored · " if f.get("stored",false) else "")+_find_name(f)
		rows.append({"text":title, "sub":detail,
			"color": LootTable.RARITY_COLORS[f.rarity]})
	var limit:=Carry.capacity(game.run)
	var order:=Outing.focus(game.run,open_loot)
	var safe:=_pickup_plan(game.run,open_loot.contents,true,order)
	var all:=_pickup_plan(game.run,open_loot.contents,false)
	var warn:bool=all.weight>limit and all.weight>w
	var label:="Pack %d/%d"%[w,limit]
	if warn:label+=" · Take all slows you"
	var note:String=LootTable.CACHE_NOTES.get(open_loot.cache_name,"")
	if order!="":
		var job:Dictionary=ShopStock.ORDERS[order]
		note="Take what fits prioritizes %d %s for Lusth · $%d"%[Outing.needed(game.run,order),LootTable.ITEMS[job.item].name,job.pay]
	game.ui.show_loot(_loot_title(open_loot, open_loot.search_tier), rows, label, warn or w>limit, false, note, "Store" if _can_store() else "")
	var button:Button=game.ui.loot_fit_btn
	var sub:=button.get_meta("sub") as Label
	sub.visible=true
	sub.text="Pack %d/%d"%[safe.weight,limit]
	if safe.cash>0:sub.text+=" · +$%d"%safe.cash
	button.disabled=safe.picks.is_empty()
	game.ui.loot_all_btn.disabled=all.picks.is_empty()
	if button.disabled:
		sub.text="Select stored items individually" if all.picks.is_empty() else ("Use Store to free space" if _can_store() else "Free space in your bag")


func _loot_title(m: LootMarker, tier: = "common") -> String:
	if m.tier in ["drop", "boss", "pile"]:
		return {"drop": "Zombie drop", "boss": "Boss drop", "pile": "Dropped items"}[m.tier]
	if not m.cache_name.is_empty(): return m.cache_name
	if m.theme == "stash":
		return "Hidden stash"
	return "Search · hot zone" if tier == "rare" else "Search"


func leave_loot() -> void:
	if is_instance_valid(open_loot):
		dismissed[open_loot]=null
		if not open_loot.cache_name.is_empty() and not _is_ground_loot(open_loot) and not open_loot.contents.is_empty():
			var available:=open_loot.contents.any(func(stack):return not stack.get("stored",false) and fitting_count(game.run,stack)>0)
			if not available:
				dismissed[open_loot]=Carry.capacity(game.run)-Carry.weight(game.run)
	_close_loot()

func _close_loot() -> void :
	if is_instance_valid(open_loot) and open_loot.contents.is_empty() and _is_ground_loot(open_loot):
		open_loot.queue_free()
	open_loot = null
	storage_open=false
	storage_keys.clear()
	bag_open = false
	nearby_drops.clear()
	routes_open=false
	route_actions.clear()
	journal_open=false
	journal_entries.clear()
	game.ui.hide_loot()


func _is_ground_loot(m: LootMarker) -> bool:
	return m.tier in ["drop", "boss", "pile"]



func _clear_ground_loot() -> void :
	if open_loot:
		_close_loot()
	for m: LootMarker in _loot_markers():
		if _is_ground_loot(m):
			m.queue_free()
		else:
			m.contents = []


func _can_store()->bool:
	return is_instance_valid(open_loot) and not open_loot.cache_name.is_empty() and not _is_ground_loot(open_loot) and not (game.coop and game.coop.role==CoopSession.Role.CLIENT)

func _nearby_cache()->LootMarker:
	if game.coop and game.coop.role==CoopSession.Role.CLIENT:return null
	var closest:LootMarker
	var distance:=1.6
	for marker:LootMarker in _loot_markers():
		if marker.cache_name.is_empty() or marker.is_full(game.run.day) or _is_ground_loot(marker):continue
		var gap:=marker.position.distance_to(game.player.position)
		if gap<=distance:
			closest=marker
			distance=gap
	return closest

func toggle_storage()->void:
	if journal_open:
		if routes_open:
			routes_open=false
			journal_open=false
			toggle_journal()
		else:_show_routes()
		return
	if bag_open and not journal_open:
		var nearby:=_nearby_cache()
		if nearby==null:
			if _can_plan():
				journal_open=true
				_show_routes()
			else:_show_bag()
			return
		bag_open=false
		open_loot=nearby
	if not _can_store():return
	storage_open=not storage_open
	if storage_open:_show_storage()
	else:_show_loot()

func _extras()->Dictionary:
	var result:={}
	for key in TRAIL_RESERVE:
		var extra:=_stock_count(key)-int(TRAIL_RESERVE[key])
		if extra>0:result[key]=extra
	return result

func _show_storage()->void:
	storage_keys.clear()
	var rows:=[]
	offered_extras=_extras()
	var note:="Stored items survive refills. Select them individually to retrieve them."
	if not offered_extras.is_empty():
		var parts:=PackedStringArray()
		var freed:=0
		for key in offered_extras:
			parts.append("%d %s"%[offered_extras[key],EXTRA_LABELS[key]])
			freed+=int(offered_extras[key])*Carry.item_weight(key)
		storage_keys.append(STORE_EXTRAS)
		rows.append({"text":"Store extras · Free %d"%freed,"sub":" · ".join(parts),"color":Color("80d9de")})
		note="Keep up to 2 food, 2 meds, 3 water and 3 bandages. Store the rest here."
	for key in _storable_keys():
		var count:=_stock_count(key)
		storage_keys.append(key)
		rows.append({"text":"%s ×%d"%[LootTable.ITEMS[key].name,count],"sub":"Store one · weight %d"%Carry.item_weight(key),"color":Color.WHITE})
	if rows.is_empty():rows.append({"text":"No spare supplies","sub":"Equipment stays in your bag.","color":Color.WHITE})
	game.ui.show_loot(open_loot.cache_name,rows,"Carrying %d/%d"%[Carry.weight(game.run),Carry.capacity(game.run)],false,true,note,"Back")

func _stock_count(key:String)->int:
	return int(game.run[key]) if key in ["food","medicine"] else Carry.count(game.run,key)

func _storable_keys()->Array[String]:
	var keys:Array[String]=[]
	for key in Carry.droppable(game.run):
		if not LootTable.ITEMS.has(key) or LootTable.ITEMS[key].kind not in ["food","medicine","material","valuable"] or key=="cash":continue
		if _stock_count(key)>0:keys.append(key)
	return keys

func _deposit(cache:LootMarker,item:Dictionary)->void:
	item.stored=true
	for stack in cache.contents:
		if stack.get("stored",false) and stack.item==item.item:
			stack.amount+=item.amount
			return
	cache.contents.append(item)

# Only loose supplies qualify. Never transfer a different stack from the
# one the player reviewed, even if inventory changed with the panel open.
func _store_extras()->void:
	if offered_extras.is_empty() or _extras()!=offered_extras:
		_show_storage()
		return
	for id in offered_extras:
		var amount:=int(offered_extras[id])
		Carry.add_item(game.run,id,-amount)
		_deposit(open_loot,LootTable.find(id,amount,"common"))
	offered_extras.clear()
	_remember(open_loot)
	game._save_run()
	game._update_hud()
	storage_open=false
	_show_loot()

func _store_one(i:int)->void:
	if not _can_store() or i<0 or i>=storage_keys.size():return
	var key:=storage_keys[i]
	if key==STORE_EXTRAS:
		_store_extras()
		return
	if key not in Carry.droppable(game.run):return
	var item:=Carry.take_out(game.run,key)
	if item.is_empty():return
	_deposit(open_loot,item)
	_remember(open_loot)
	game._save_run()
	game._update_hud()
	_show_storage()

func select_row(i:int)->void:
	if routes_open:
		_route_action(i)
		return
	if storage_open:
		_store_one(i)
		return
	if journal_open:
		if journal_truck:
			if i==0:
				if game.run.get("supply_pin","")==TRUCK_PIN:
					_clear_pin()
				elif game.ui.minimap.below:
					game.ui.toast("Take the lift to the park")
					return
				else:
					game.run.supply_pin=TRUCK_PIN
					game.ui.minimap.supply_target=_truck_counter()
				game._save_run()
				_close_loot()
				return
			i-=1
		if i<0 or i>=journal_entries.size():return
		var m:=journal_entries[i]
		if not is_instance_valid(m):return
		var key:=LootTable.key(m.position)
		if game.run.get("supply_pin","")==key:
			_clear_pin()
		elif not _same_region(m):
			game.ui.toast("Return to the ravine" if _in_ravine(m) else "Take the lift to the park")
			return
		else:
			game.run.supply_pin=key
			game.ui.minimap.supply_target=m.position
		game._save_run()
		_close_loot()
	elif bag_open:
		if i<0:return
		if i>=nearby_drops.size():
			_drop_item(i-nearby_drops.size())
			return
		var drop:=nearby_drops[i]
		if not _in_reach(drop):
			_show_bag()
			return
		_close_loot()
		dismissed.erase(drop)
		open_loot=drop
		_show_loot()
	else:_take_loot(i)

func _in_ravine(m:LootMarker)->bool:
	return Minimap.cache_below(m.position)

func _same_region(m:LootMarker)->bool:
	return _in_ravine(m)==game.ui.minimap.below

func _clear_pin()->void:
	game.run.erase("supply_pin")
	game.ui.minimap.supply_target=Vector3.INF

func _remember(m:LootMarker)->void:
	m.remember_cache(game.run)
	if m.contents.is_empty() and not m.cache_name.is_empty() and game.run.get("supply_pin","")==LootTable.key(m.position):
		_clear_pin()

func _truck_counter()->Vector3:
	return game.world.on_terrain(ForestStory.FOOD_TRUCK+Vector3(-2,0,2))

func _truck_known()->bool:
	return game.world.forest_only and game.run.get("forest_story",{}).get("food_truck_known",false)

func _truck_row(origin:Vector3)->Dictionary:
	var offers:=PackedStringArray()
	var payout:=0
	for id in ShopStock.available_orders(game.run):
		var order:Dictionary=ShopStock.ORDERS[id]
		if int(game.run.get("deliveries",{}).get(id,-1))==int(game.run.day):continue
		var count:=Carry.count(game.run,order.item)
		if count>=order.qty:payout+=order.pay
		offers.append("%s %d/%d"%[LootTable.ITEMS[order.item].name,mini(count,order.qty),order.qty])
	var title:="Lusth’s truck · %d m"%roundi(origin.distance_to(_truck_counter()))
	if game.run.get("supply_pin","")==TRUCK_PIN:title="★ "+title
	if payout>0:title+=" · +$%d"%payout
	return {"text":title,"sub":"All delivered · New orders tomorrow" if offers.is_empty() else "  /  ".join(offers),"color":Color("ffcb79")}

# One destination per clue. Choose the crate closest to the source of the
# note, not the player, so the same lead remains stable while travelling.
func _cache_leads(markers:Array)->Array[LootMarker]:
	var searched:={}
	var by_site:={}
	var pin:String=game.run.get("supply_pin","")
	var leads:Array[LootMarker]=[]
	for m:LootMarker in markers:
		if m.cache_name.is_empty():continue
		if not by_site.has(m.cache_name):by_site[m.cache_name]=[]
		by_site[m.cache_name].append(m)
		if m.searched_day>=0:searched[m.cache_name]=true
	for source in LootTable.CACHE_LEADS:
		var site:String=LootTable.CACHE_LEADS[source]
		if not searched.has(source) or not by_site.has(site):continue
		var nearest:LootMarker
		var best:=INF
		for origin:LootMarker in by_site[source]:
			if origin.searched_day<0:continue
			for candidate:LootMarker in by_site[site]:
				if candidate.searched_day>=0 or _in_ravine(origin)!=_in_ravine(candidate):continue
				# A second crate at either end must never strand an active pin.
				if pin==LootTable.key(candidate.position):
					nearest=candidate
					best=-1.
					break
				if searched.has(site):continue
				var gap:=origin.position.distance_squared_to(candidate.position)
				if gap<best:
					best=gap
					nearest=candidate
		if nearest:leads.append(nearest)
	return leads

func _can_plan()->bool:
	return game.world.forest_only and not (game.coop and game.coop.role==CoopSession.Role.CLIENT)

func _show_routes(kits:=false)->void:
	if not _can_plan():return
	routes_open=true
	route_actions.clear()
	var data:=Outing.state(game.run)
	var rows:=[]
	var active:Dictionary=data.get("active",{})
	var markers:=_loot_markers()
	var note:="Pick a destination. Take fresh loot there to secure the trip."
	if not kits and not active.is_empty():
		note="Active · "+str(active.site)+". A new trip replaces this one."
		for m:LootMarker in markers:
			if LootTable.key(m.position)==active.key and m.cache_name==active.site:
				var job:=Outing.focus(game.run,m)
				var resume:={"marker":m}
				var hint:="Pin again on your watch"
				if job!="":
					resume.order=job
					hint="Priority · %d %s"%[Outing.needed(game.run,job),LootTable.ITEMS[ShopStock.ORDERS[job].item].name]
				route_actions.append(resume)
				rows.append({"text":"Resume · "+m.cache_name,"sub":hint,"color":Color("80d9de")})
				if _dispatch_allowed(m):
					route_actions.append({"dispatch":m})
					rows.append({"text":"Send supplies ahead","sub":"Radio courier · $%d per stack"%DELIVERY_FEE,"color":Color("ffcb79")})
				break
	elif data.has("last"):
		note="Last trip · "+str(data.last)+". Take fresh loot at your next stop."
	var upgrade:=""
	for id in Outing.KITS:
		if Outing.eligible(game.run,id):upgrade=id
	if kits and upgrade!="":
		var id:=upgrade
		var kit:Dictionary=Outing.KITS[id]
		var label:="Find specific supplies" if id=="index" else "Locate rare crates"
		for cash in [false,true]:
			var cost:="$%d"%kit.cost if cash else "%d %s"%[kit.qty,LootTable.ITEMS[kit.item].name]
			route_actions.append({"kit":id,"cash":cash})
			rows.append({"text":kit.name+" · "+cost,"sub":label+" · Permanent","color":Color("ffcb79")})
	var options:=Outing.options(game.run,markers,game.player.position,game.ui.minimap.below)
	if kits:
		note="Install once for this campaign. Choose a payment method."
		options.clear()
		route_actions.append({"cancel":true})
		rows.append({"text":"Back to routes","sub":"Keep supplies","color":Color.WHITE})
	for option in options:
		var m:LootMarker=option.marker
		if active.get("key","")==LootTable.key(m.position):continue
		var kind:String=option.get("supply",option.kind)
		if option.get("rare",false):kind="Rare · "+kind
		var text:="%s · %d m"%[kind,roundi(option.distance)]
		var sub:String=m.cache_name
		if not m.is_full(game.run.day):sub+=" · Partial"
		elif m.searched_day<0 and not game.run.get("supply_sites",{}).has(m.cache_name):
			sub+=" · $%d"%LootTable.first_pay(m.tier=="rare",true,_in_ravine(m))
		if option.has("order"):
			var order:Dictionary=ShopStock.ORDERS[option.order]
			text="Order · %d %s · $%d"%[Outing.needed(game.run,option.order),LootTable.ITEMS[order.item].name,order.pay]
			sub="%s · %d m"%[m.cache_name,roundi(option.distance)]
		route_actions.append(option)
		rows.append({"text":text,"sub":sub,"color":Color("80d9de")})
	if not kits and upgrade!="":
		route_actions.insert(mini(1,route_actions.size()),{"kits":true})
		rows.insert(mini(1,rows.size()),{"text":"Watch upgrades","sub":Outing.KITS[upgrade].name,"color":Color("ffcb79")})
	if rows.is_empty():note="No stocked trips nearby. Check the supply journal for refill days."
	var trips:=int(data.get("completed",0))
	var summary:="%d %s · $%d · %d scrap · %d boards"%[trips,"trip" if trips==1 else "trips",game.profile.coins,Carry.count(game.run,"scrap"),Carry.count(game.run,"circuit_board")]
	game.ui.show_loot("Routes",rows,summary,false,true,note,"Journal")

const DELIVERY_FEE:=65

func _dispatch_allowed(m:LootMarker)->bool:
	if not is_instance_valid(m) or not _can_plan():return false
	if not game.run.get("forest_story",{}).get("radio_unlocked",false):return false
	var active:Dictionary=Outing.state(game.run).get("active",{})
	return active.get("key","")==LootTable.key(m.position) and active.get("site","")==m.cache_name and m.position.distance_to(game.player.position)>=10. and Outing.available(game.run,m,game.ui.minimap.below)

func _dispatch(action:Dictionary)->void:
	var m:LootMarker=action.dispatch
	if not _dispatch_allowed(m):
		_show_routes()
		return
	var key:String=action.get("item","")
	var rows:=[{"text":"Back to routes","sub":"Keep my supplies","color":Color.WHITE}]
	route_actions=[{"cancel":true}]
	var note:="Store one stack at "+m.cache_name+". Collect it there by hand."
	if key.is_empty():
		for id in _storable_keys():
			var qty:=_stock_count(id)
			rows.append({"text":"%s ×%d"%[LootTable.ITEMS[id].name,qty],"sub":"Free %d pack weight"%(qty*Carry.item_weight(id)),"color":Color.WHITE})
			route_actions.append({"dispatch":m,"item":id,"amount":qty})
		if rows.size()==1:note="No loose supplies in your bag."
	elif not key in _storable_keys() or _stock_count(key)!=int(action.amount):
		note="Inventory changed. Select a stack again."
	elif not action.get("confirmed",false):
		rows.append({"text":"Pay $%d and send"%DELIVERY_FEE,"sub":"%s ×%d"%[LootTable.ITEMS[key].name,action.amount],"color":Color.GOLD})
		route_actions.append({"dispatch":m,"item":key,"amount":action.amount,"confirmed":true})
	elif game.profile.coins<DELIVERY_FEE:
		note="Insufficient cash. Nearby storage is free."
	else:
		var item:=Carry.take_out(game.run,key)
		if item.is_empty():
			_show_routes()
			return
		for i in range(1,int(action.amount)):Carry.take_out(game.run,key)
		item.amount=int(action.amount)
		_deposit(m,item)
		_remember(m)
		game.profile.coins-=DELIVERY_FEE
		if game.bot:game.bot.record("shop",-DELIVERY_FEE)
		game._save_run()
		game._update_hud()
		_show_routes()
		game.ui.toast("Stored at "+m.cache_name)
		return
	game.ui.show_loot("Radio courier",rows,"$%d · $%d per stack"%[game.profile.coins,DELIVERY_FEE],false,true,note,"Journal")

func _route_action(i:int)->void:
	if not _can_plan() or i<0 or i>=route_actions.size():return
	var action:Dictionary=route_actions[i]
	if action.has("dispatch"):
		_dispatch(action)
		return
	if action.has("kits"):
		_show_routes(true)
		return
	if action.has("kit"):
		if not action.get("confirmed",false):
			var kit:Dictionary=Outing.KITS[action.kit]
			var cost:="$%d"%kit.cost if action.cash else "%d %s"%[kit.qty,LootTable.ITEMS[kit.item].name]
			route_actions=[{"cancel":true},{"kit":action.kit,"cash":action.cash,"confirmed":true}]
			game.ui.show_loot("Install kit?",[{"color":Color.WHITE,"text":"Cancel","sub":"Keep supplies"},{"color":Color.GOLD,"text":"Spend "+cost,"sub":kit.name}],"Permanent for this campaign",false,true,"Choose how to proceed.","Journal")
			return
		if not Outing.install(game.run,game.profile,action.kit,action.cash):
			game.ui.toast("Insufficient supplies or cash")
			return
		if game.bot and action.cash:game.bot.record("shop",-Outing.KITS[action.kit].cost)
		game._update_hud()
		game._save_run()
		_show_routes()
		return
	if action.has("cancel"):
		_show_routes()
		return
	var m:LootMarker=action.marker
	if not is_instance_valid(m) or not Outing.available(game.run,m,game.ui.minimap.below):
		game.ui.toast("Check the region or refill day")
		return
	var job:String=action.get("order","")
	if job!="" and (Outing.needed(game.run,job)==0 or Outing.supply_count(game.run,m,ShopStock.ORDERS[job].item)<Outing.needed(game.run,job)):
		_show_routes()
		game.ui.toast("Order changed · Routes refreshed")
		return
	Outing.begin(game.run,m,job)
	game.run.supply_pin=LootTable.key(m.position)
	game.ui.minimap.supply_target=m.position
	game._save_run()
	_close_loot()
	game.ui.toast("Follow the cyan ring · "+m.cache_name)

func toggle_journal()->void:
	if not bag_open:return
	if journal_open:
		_show_bag()
		return
	journal_open=true
	journal_entries.clear()
	var origin:Vector3=game.player.position
	var markers:=_loot_markers()
	for m:LootMarker in markers:
		if m.cache_name.is_empty():continue
		# A remote delivery needs a recoverable pin even if the trip changes
		# before the player reaches this location for the first time.
		if m.searched_day>=0 or m.contents.any(func(f):return f.get("stored",false)):
			journal_entries.append(m)
	journal_entries.sort_custom(func(a,b):
		if _same_region(a)!=_same_region(b):return _same_region(a)
		return origin.distance_squared_to(a.position)<origin.distance_squared_to(b.position))
	var rows:=[]
	var available:=0
	for m in journal_entries:
		var ready:=m.is_full(game.run.day)
		var pinned:bool=game.run.get("supply_pin","")==LootTable.key(m.position)
		var text:=m.cache_name+" · %d m"%roundi(origin.distance_to(m.position))
		var sub:="Refills on day %d"%(m.searched_day+LootMarker.REFILL_DAYS)
		var color:=Color("adada6")
		if ready:
			sub="Delivered" if m.searched_day<0 else "Restocked"
			color=Color("8fd694")
		elif not m.contents.is_empty():
			var best:Dictionary=m.contents[0]
			for f in m.contents:
				if LootTable.RARITIES.find(f.rarity)>LootTable.RARITIES.find(best.rarity):best=f
			sub=_find_name(best)
			if m.contents.size()>1:sub+=" · %d more"%(m.contents.size()-1)
			color=LootTable.RARITY_COLORS[best.rarity]
		if ready or not m.contents.is_empty():available+=1
		var stored:=0
		for stack in m.contents:
			if stack.get("stored",false):stored+=int(stack.amount)
		if stored>0:sub="Stored ×%d · "%stored+sub
		if pinned:text="★ "+text
		if not _same_region(m):sub=("Ravine" if _in_ravine(m) else "Upper park")+(" · Stored ×%d"%stored if stored>0 else "")
		rows.append({"text":text,"sub":sub,"color":color})
	var discovered:=journal_entries.filter(func(m):return m.searched_day>=0).size()
	var leads:=_cache_leads(markers).filter(func(m):return m not in journal_entries)
	for m:LootMarker in leads:
		var title:="Lead · "+m.cache_name+" · %d m"%roundi(origin.distance_to(m.position))
		if game.run.get("supply_pin","")==LootTable.key(m.position):title="★ "+title
		var sub:String=LootTable.CACHE_NOTES[LootTable.CACHE_LEADS.find_key(m.cache_name)]
		if not _same_region(m):sub="Ravine" if _in_ravine(m) else "Upper park"
		rows.append({"text":title,"sub":sub,"color":Color("80d9de")})
		journal_entries.append(m)
	var note:="Tap a cache to mark it on your watch. Tap it again to unpin."
	if rows.is_empty():note="Search a crate to record its location and supplies here."
	journal_truck=_truck_known()
	if journal_truck:
		rows.push_front(_truck_row(origin))
		note="Tap the truck or a cache to mark it on your watch. Tap again to unpin."
	var summary:="%d discovered · %d stocked"%[discovered,available]
	if leads.size()>0:summary+=" · 1 lead" if leads.size()==1 else " · %d leads"%leads.size()
	if _can_plan():
		var trip:Dictionary=Outing.state(game.run).get("active",{})
		note="Choose Routes to earn cash at new locations."
		if not trip.is_empty():
			note="Trip · "+str(trip.site)+". Resume in Routes."
			if game.run.get("forest_story",{}).get("radio_unlocked",false):
				note="Trip · "+str(trip.site)+". Send supplies ahead in Routes."
		elif int(Outing.state(game.run).get("completed",0))>0:
			note="Choose Routes to plan another trip or upgrade your watch."
	game.ui.show_loot("Supply journal",rows,summary,false,true,note,"Routes" if _can_plan() else "")

func _in_reach(drop:LootMarker)->bool:
	return is_instance_valid(drop) and not drop.is_queued_for_deletion() and drop.tier=="drop" and not drop.contents.is_empty() and drop.position.distance_to(game.player.position)<=1.6

func _show_bag() -> void :
	routes_open=false
	route_actions.clear()
	journal_open=false
	journal_entries.clear()
	if open_loot:
		_close_loot()
	bag_open = true
	bag_keys = _bag_keys(game.run)
	var w: = Carry.weight(game.run)
	var rows: = []
	nearby_drops.clear()
	if not (game.coop and game.coop.role==CoopSession.Role.CLIENT):
		for drop:LootMarker in _loot_markers():
			if not _in_reach(drop):continue
			nearby_drops.append(drop)
			var detail:="Inspect · "+_find_name(drop.contents[0])
			if drop.contents.size()>1:detail+=" +%d"%(drop.contents.size()-1)
			rows.append({"text":"Nearby zombie drop","sub":detail,"color":Color("80d9de")})
	for k in bag_keys:
		if k.begins_with("off:"):
			var worn_id: String = game.run.worn[k.substr(4)]
			rows.append({"text": LootTable.ITEMS[worn_id].name + " (worn)", "color": Color("9fd8ff"), 
				"sub": "Tap to take off" + _warm(worn_id)})
			continue
		if k.begins_with("wear:"):
			var wear_id: String = k.substr(5)
			rows.append({"text": "Wear " + LootTable.ITEMS[wear_id].name.to_lower(), "color": Color("9fd8ff"), 
				"sub": "Tap to put on" + _warm(wear_id)})
			continue
		var text: String
		var item_name: String = LootTable.ITEMS[k].name
		var kw: = Carry.item_weight(k)
		match k:
			"food", "medicine":
				text = "%s x%d" % [item_name, game.run[k]]
			"ammo":
				text = "Ammo x%d" % game.run.ammo_reserve
			"pistol":
				text = item_name
			_:
				if game.run.items.has(k):
					text = "%s x%d" % [item_name, game.run.items[k]]
				else:
					text = item_name + (" (equipped)" if game.run.melee == k else "")
		if ShopStock.GUNS.has(k):
			text = item_name + (" (equipped)" if game.run.weapon == "pistol" and game.run.get("gun", "pistol") == k else "")
		if k.begins_with("ammo_"):
			text = "%s x%d" % [item_name, game.run.ammo.get(k.trim_prefix("ammo_"), 0)]
		var hint:=ShopStock.trade_hint(game.run,k,int(game.run.items.get(k,1)))
		var detail:="weight %d"%kw if hint.is_empty() else hint
		rows.append({"text":text,"sub":"Tap to drop · "+detail,"color":Color.WHITE})
	if rows.is_empty():
		rows.append({"text": "Nothing to drop", "sub": "", "color": Color("a39785")})
	game.ui.show_loot("Bag", rows, "Carrying %d/%d · warmth %d/%d" % [w, Carry.capacity(game.run), Clothing.warmth(game.run), Clothing.max_warmth()],
		w > Carry.capacity(game.run), true, Carry.pack_progress(game.run), "Store" if _nearby_cache()!=null else ("Routes" if _can_plan() else ""))



func _warm(id: String) -> String:
	var warmth: int = LootTable.ITEMS[id].warmth
	return " · warmth %d" % warmth if warmth > 0 else ""


func _bag_keys(run: Dictionary) -> Array:
	var keys: = []
	for slot in Clothing.SLOTS:
		if run.get("worn", {}).has(slot):
			keys.append("off:" + slot)
	for id in run.get("items", {}):
		if Clothing.PIECES.has(id) and run.items[id] > 0:
			keys.append("wear:" + id)
	keys.append_array(Carry.droppable(run))
	return keys


func _drop_item(i: int) -> void :
	if i < 0 or i >= bag_keys.size():
		return
	if game.coop and game.coop.role == CoopSession.Role.CLIENT:
		game.ui.toast("The host holds the bag")
		_show_bag()
		return
	var key: String = bag_keys[i]
	if key.begins_with("off:") or key.begins_with("wear:"):
		_change_clothes(key)
		return
	var f: = Carry.take_out(game.run, key)
	if f.is_empty():
		_show_bag()
		return
	var pile: = _pile_near_player()
	pile.contents.append(f)
	print("loot: dropped %s at %s" % [_find_name(f), pile.position])
	game._update_hud()
	_show_bag()


func _change_clothes(key: String) -> void :
	if game.coop and game.coop.role == CoopSession.Role.CLIENT:
		game.ui.toast("The host holds the bag")
		_show_bag()
		return
	if key.begins_with("off:"):
		Clothing.take_off(game.run, key.substr(4))
	else:
		var reason: = Clothing.wear(game.run, key.substr(5))
		if reason != "":
			game.ui.toast(reason)
			return
	game.player.apply_look(Clothing.dressed(game.profile.look, game.run))
	print("loot: %s, warmth %d" % [key, Clothing.warmth(game.run)])
	game.audio.play("rummage", null, -6)
	game._update_hud()
	_show_bag()



static func gear_crate() -> Node3D:
	var crate: Node3D = preload("res://assets/cc0/models/wooden_crate_01/wooden_crate_01_1k.gltf").instantiate()
	crate.set_meta("full_scale", crate.scale.x)
	return crate


func _pile_near_player() -> LootMarker:
	var back: Vector3 = game.player.position - Vector3(sin(game.player.rotation.y), 0, cos(game.player.rotation.y)) * 2.0
	for m: LootMarker in _loot_markers():
		if m.tier == "pile" and m.position.distance_to(back) < 1.5:
			return m
	var box := gear_crate()
	box.position = game.world.on_terrain(back, 0.0)
	game.world.add_child(box)
	var m: = LootMarker.new()
	m.tier = "pile"
	m.prop = box
	m.position = box.position
	m.tree_exiting.connect(box.queue_free)
	game.world.add_child(m)
	return m


func _take_loot(i: int) -> void :
	if not is_instance_valid(open_loot) or i < 0 or i >= open_loot.contents.size():
		return
	var f:Dictionary=open_loot.contents[i]
	var amount:=fitting_count(game.run,f) if f.get("stored",false) else int(f.amount)
	if amount<=0:
		game.ui.toast("Store something first to make room.")
		return
	if amount<int(f.amount):
		f.amount-=amount
		f=f.duplicate()
		f.amount=amount
	else:open_loot.contents.remove_at(i)
	_apply_find(f)
	var receipt:=Outing.secure(game.run,open_loot,f)
	_remember(open_loot)
	if game.player and game.player.get("avatar"):
		game.player.avatar.pickup_anim()
	game.ui.toast(receipt if receipt!="" else _find_name(f), LootTable.RARITY_COLORS[f.rarity])
	if f.rarity in ["rare", "elite"] and game.get("audio") != null:
		game.audio.play("rare_find", null, -6 if f.rarity == "rare" else -2)
	print("loot: took %s [%s] at %s" % [_find_name(f), f.rarity, game.player.position])
	game._save_run()
	game._update_hud()
	if open_loot.contents.is_empty():
		_close_loot()
	else:
		_show_loot()


func _take_all_loot() -> void:
	_collect(false)

func take_what_fits() -> void:
	_collect(true)

# Preview just the inventory. Never grant profile money or mutate a nested
# array on the live run while testing how much of a stack fits.
static func _inventory_copy(run:Dictionary)->Dictionary:
	var preview:=run.duplicate()
	for key in ["items","ammo","attachments","guns","clips","melee_owned"]:
		if run.has(key):preview[key]=run[key].duplicate()
	return preview

static func _fits(run:Dictionary,f:Dictionary,quantity:int)->bool:
	var preview:=_inventory_copy(run)
	var part:=f.duplicate()
	part.amount=quantity
	_store_item(preview,part)
	return Carry.weight(preview)<=maxi(Carry.capacity(run),Carry.weight(run))

static func fitting_count(run:Dictionary,f:Dictionary)->int:
	if f.item=="cash":return int(f.amount)
	var low:=0
	var high:=int(f.amount)
	while low<high:
		var mid:=(low+high+1)>>1
		if _fits(run,f,mid):low=mid
		else:high=mid-1
	return low

static func _priority(f:Dictionary)->int:
	return 4 if f.item=="cash" else LootTable.RARITIES.find(f.rarity)

# Calculate the whole pickup in order. Two stacks may fit separately but
# compete for the last slot, and duplicate guns can turn into ammunition.
static func _pickup_plan(run:Dictionary,contents:Array,limited:bool,order:="")->Dictionary:
	var preview:=_inventory_copy(run)
	var picks:=[]
	var cash:=0
	var pending:=contents.filter(func(stack):return not stack.get("stored",false))
	var reserved:={}
	if limited:
		pending.sort_custom(func(a,b):return _priority(a)>_priority(b))
		# Keep only the missing order quantity ahead of higher-rarity finds.
		# Remember each source index so the same stack can never be taken twice.
		var need:=Outing.needed(run,order) if order!="" else 0
		for i in pending.size():
			if need<=0:break
			var stack:Dictionary=pending[i]
			if stack.item!=ShopStock.ORDERS[order].item:continue
			var n:=mini(need,fitting_count(preview,stack))
			if n<=0:break
			var part:=stack.duplicate()
			part.amount=n
			_store_item(preview,part)
			reserved[i]=part
			picks.append({"stack":stack,"find":part})
			need-=n
	for i in pending.size():
		var stack:Dictionary=pending[i]
		var amount:=fitting_count(preview,stack) if limited else int(stack.amount)
		if reserved.has(i):
			var n:=mini(amount,int(stack.amount)-int(reserved[i].amount))
			if n>0:
				reserved[i].amount+=n
				Carry.add_item(preview,stack.item,n)
			continue
		if amount<=0:continue
		var f:Dictionary=stack.duplicate()
		f.amount=amount
		if f.item=="cash":cash+=amount
		else:_store_item(preview,f)
		picks.append({"stack":stack,"find":f})
	return {"picks":picks,"weight":Carry.weight(preview),"cash":cash,"stored_only":pending.is_empty()}

func _collect(limited:bool) -> void:
	if storage_open or not is_instance_valid(open_loot) or open_loot.contents.is_empty():return
	var order:=Outing.focus(game.run,open_loot)
	var plan:=_pickup_plan(game.run,open_loot.contents,limited,order)
	var count:=0
	var best:=0
	var cash:int=plan.cash
	if plan.stored_only:
		game.ui.toast("Select a stored item to retrieve it.")
		return
	for pick in plan.picks:
		var stack:Dictionary=pick.stack
		var f:Dictionary=pick["find"]
		var amount:=int(f.amount)
		if amount==int(stack.amount):open_loot.contents.erase(stack)
		else:stack.amount-=amount
		_apply_find(f)
		count+=1
		best=maxi(best,LootTable.RARITIES.find(f.rarity))
	if count==0:
		game.ui.toast("No room. Drop an item from your bag.")
		return
	var receipt:=Outing.secure(game.run,open_loot,plan.picks[0]["find"])
	_remember(open_loot)
	if open_loot.contents.is_empty():_close_loot()
	else:_show_loot()
	if game.player and game.player.get("avatar"):game.player.avatar.pickup_anim()
	if best>=2 and game.get("audio")!=null:game.audio.play("rare_find",null,-6 if best==2 else -2)
	var summary:="%d finds" % count if count>1 else "1 find"
	if cash>0:summary+=" · +$%d" % cash
	if receipt!="":summary=receipt+" · "+summary
	if order!="" and Outing.needed(game.run,order)==0:
		summary="Order ready · Pin Lusth in Supplies"
		game.run.outings.erase("order")
	game.ui.toast(summary,LootTable.RARITY_COLORS[LootTable.RARITIES[best]])
	game._save_run()
	game._update_hud()


func _find_name(f: Dictionary) -> String:
	var item_name: String = LootTable.ITEMS[f.item].name
	return item_name if f.kind == "weapon" else "+%d %s" % [f.amount, item_name]


func _apply_find(f: Dictionary) -> void :
	if f.item=="cash":
		game.profile.coins+=int(f.amount)
		if game.bot:game.bot.record("loot",f.amount)
		return
	_store_item(game.run,f)

static func _store_item(run:Dictionary,f:Dictionary)->void:
	if f.item.begins_with("ammo_") and f.kind == "ammo":
		var type: String = f.item.trim_prefix("ammo_")
		run.ammo[type] = int(run.ammo.get(type, 0)) + int(f.amount)
		return
	if ShopStock.GUNS.has(f.item):
		_apply_gun_find(run,f)
		return
	match f.item:
		"ammo":
			run.ammo_reserve += f.amount
		"scope", "light":
			if not run.has("attachments"):
				run.attachments = {}
			run.attachments[f.item] = true
		"smoke_bomb":
			run.smoke_bombs = int(run.get("smoke_bombs", 0)) + maxi(1, int(f.amount))
		"cover":
			Carry.add_item(run, "cover", maxi(1, int(f.amount)))
		_:
			if f.kind == "weapon":

				run.melee_owned.append(f.item)
			else:
				Carry.add_item(run, f.item, f.amount)



static func _apply_gun_find(run: Dictionary, f: Dictionary) -> void :
	var id: String = f.item
	if not run.has("guns"):
		run.guns = []
	if not run.has("clips"):
		run.clips = {}
	if not run.has("ammo"):
		run.ammo = {}
	var owned: bool = run.get("pistol_owned", false) if id == "pistol" else run.guns.has(id)
	var rounds: = maxi(0, int(f.get("clip", ShopStock.gun_stat(run, id, "clip"))))
	var ammo: String = ShopStock.GUNS[id].ammo
	if owned:
		if ammo == "pistol":
			run.ammo_reserve += rounds
		else:
			run.ammo[ammo] = int(run.ammo.get(ammo, 0)) + rounds
	elif id == "pistol":
		run.pistol_owned = true
		run.ammo_clip = rounds
	else:
		run.guns.append(id)
		run.clips[id] = rounds

	if id == "pistol" and not f.has("clip"):
		run.ammo_reserve += 12
	if run.get("gun", "pistol") != id:
		run.reloading = 0.0
	run.gun = id
	run.weapon = "pistol"


func _maybe_drop_loot(pos: Vector3, boss: = false) -> void :
	if not boss and loot_rng.randf()>.35:
		return
	var box := gear_crate()
	box.position = game.world.on_terrain(pos, 0.0)
	game.world.add_child(box)
	var m: = LootMarker.new()
	m.tier = "boss" if boss else "drop"
	m.prop = box
	m.position = box.position
	m.tree_exiting.connect(box.queue_free)
	game.world.add_child(m)
	print("loot drop at %s" % pos)



static func edible_count(run: Dictionary) -> int:
	return int(run.food) + Carry.count(run, "water")



func _eat() -> void :
	if game.mode != "play":
		return
	if float(game.run.get("hunger", 0.0)) >= 100.0:
		return
	if game.has_method("_coop_consume_ready") and not game._coop_consume_ready():
		return
	var drank: = int(game.run.food) <= 0
	if not _use_one("food", "water"):
		return
	AnimHooks.consumed(game, "drink" if drank else "eat")
	if game.has_method("_coop_arm_consume"):
		game._coop_arm_consume()
	game.audio.play("eat", null, -6)
	game.run.hunger = minf(100, game.run.hunger + 35)
	game.ui.toast("Ate. +35 hunger")
	game._update_hud()


func _use_medicine() -> void :
	if game.mode != "play":
		return
	if float(game.run.get("hp", 0.0)) >= game._max_hp():
		return
	if game.has_method("_coop_consume_ready") and not game._coop_consume_ready():
		return
	if not _use_one("medicine", "bandages"):
		return
	AnimHooks.consumed(game, "med")
	if game.has_method("_coop_arm_consume"):
		game._coop_arm_consume()
	game.run.hp = minf(game._max_hp(), game.run.hp + 40)
	game.ui.toast("Used medicine. +40 health")
	game._update_hud()


func _use_one(field: String, spare: String) -> bool:
	if game.run[field] > 0:
		game.run[field] -= 1
		return true
	if Carry.count(game.run, spare) > 0:
		Carry.take_out(game.run, spare)
		return true
	return false




const REPAIR_RANGE: = 5.0


func _update_barricade(delta: float) -> void :
	var pieces: Array = game.world.barricade_pieces
	var before: = BaseRepair.pieces_standing(BaseRepair.hp(game.run), pieces.size())
	var alive: Array = game.zombies.filter( func(z): return not z.dead)
	BaseRepair.wear(game.run, alive.map( func(z): return z.position), pieces, delta)
	AnimHooks.barricade_bang(game, pieces)
	if BaseRepair.pieces_standing(BaseRepair.hp(game.run), pieces.size()) != before:
		BaseRepair.show_pieces(pieces, BaseRepair.hp(game.run))
		game.audio.play("barricade_break", pieces[0].position, -2)
		print("barricade: %.0f hp" % BaseRepair.hp(game.run))


func _near_barricade() -> bool:
	for p: Node3D in game.world.barricade_pieces:
		if p.position.distance_to(game.player.position) < REPAIR_RANGE:
			return true
	return false



func _barricade_hint() -> String:
	if BaseRepair.hp(game.run) >= BaseRepair.MAX_HP or not _near_barricade():
		return ""
	return "Repair barricade %d/%d" % [roundi(BaseRepair.hp(game.run)), roundi(BaseRepair.MAX_HP)]


func _repair_barricade() -> void :
	var reason: = BaseRepair.repair(game.run)
	if reason != "":
		game.audio.play("denied", null, -4)
		game.ui.toast(reason)
		return
	BaseRepair.show_pieces(game.world.barricade_pieces, BaseRepair.hp(game.run))
	AnimHooks.repaired(game)
	game.audio.play("barricade_hit", game.player.position, -4)
	game.ui.toast("Barricade repaired · %d/%d" % [roundi(BaseRepair.hp(game.run)), roundi(BaseRepair.MAX_HP)])
	print("barricade: repaired to %.0f, items %s" % [BaseRepair.hp(game.run), game.run.items])
	game._update_hud()


func _restore_loot_state() -> void :
	dismissed.clear()
	if open_loot or bag_open:
		_close_loot()
	game.ui.minimap.supply_target=Vector3.INF
	if _truck_known() and game.run.get("supply_pin","")==TRUCK_PIN:
		game.ui.minimap.supply_target=_truck_counter()
	for m: LootMarker in _loot_markers():
		if _is_ground_loot(m):
			m.queue_free()
	var markers: = _loot_markers().filter( func(m): return not _is_ground_loot(m))
	game.run.loot_searched = LootTable.migrate_keys(game.run.loot_searched, markers.map( func(m): return LootTable.key(m.position)))
	game.player.apply_look(Clothing.dressed(game.profile.look, game.run))
	BaseRepair.show_pieces(game.world.barricade_pieces, BaseRepair.hp(game.run))
	for m: LootMarker in markers:
		m.searched_day = int(game.run.loot_searched.get(LootTable.key(m.position), -1))
		if m.searched_day>=0:Carry.discover(game.run,m.cache_name)
		m.restore_cache(game.run)
		if m.cache_name!="" and game.run.get("supply_pin","")==LootTable.key(m.position):
			game.ui.minimap.supply_target=m.position
		m._refresh(game.run.day)
