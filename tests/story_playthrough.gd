extends SceneTree
# Plays the ten chapters, the school, the storm drain and the swamp, from a new game to the end. The driver only
# does what a player can do: walk, swing the bat, press the interact button, pick
# dialogue options, eat and heal. It never moves the player or edits the story.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --fixed-fps 60 --path . --script res://tests/story_playthrough.gd
# Add "-- --seed=N" to vary spawns and combat. "--from=N" is a shortcut for working
# on a later chapter: it starts chapter N (5 or higher) where chapter N-1 ended.
# --scavenge takes what fits from containers encountered on the campaign path.
# --invest runs two walking trips with a cash purchase between them, then stops.
# 11 starts after the last chapter, on the way to the school.

const LIMIT := 5400.0

class Driver extends DebugBot:
	const LAB_LIFT := [Vector2(1,7.29),Vector2(5.94,7.28)]
	# Dialogue choices that move the story on. Anything else is small talk.
	const FORWARD := ["Take the watch","I'll clear the camp.","I can take it from here.","Let's get you back.","Stay on this frequency.","Lookout","Ride to Burned Heights","Read roster","Read ledger","Open flood valve","Wade into the drain","Take the supplies","Take the note","Take the seal stone","Set the stone","Stay safe, Mara.","Descend to B2","Descend to B3","Return outside","Keep exploring"]
	var story:Node
	var reached_5000:=false
	var scavenge:=false
	var invest:=false
	var destination:LootMarker
	var stash:=false
	var stashes:=0
	var reclaimed:=0
	var overloaded_at:=""
	var caches_opened:={}
	var full_stops:=0
	var previous_search:={}
	var chapter := -1
	var chapter_at := 0.0
	var walked := 0.0
	var last := Vector3.INF
	var press := 0.0
	var best := INF
	var best_at := 0.0
	var goal := Vector3.INF
	var anchor := Vector3.INF
	var struck := []
	var side := 1.0
	var log_t := 0.0
	var failed := ""
	var times := {}
	var swamp := -1
	var snag_t := 8.0
	var snag_at := Vector3.INF

	func setup(main:Node,_days:int,_grant:=0) -> void:
		g=main

	func note(text:String) -> void:
		print("PLAY %5.0fs day %d %s hp=%d | %s" % [simulated,g.run.get("day",0),g.cycle.phase,g.run.get("hp",0),text])

	func tick(delta:float) -> void:
		if finished or g.run.is_empty(): return
		simulated+=delta
		dir=Vector2.ZERO
		if story==null: story=g.get_node_or_null("ForestStory")
		if story==null or g.mode!="play": return
		var st:Dictionary=ForestStory.ensure(g.run)
		if scavenge and overloaded_at.is_empty() and Carry.weight(g.run)>Carry.capacity(g.run):
			overloaded_at="chapter %d, swamp step %d, %d/%d at %.1fs"%[st.chapter+1,g.run.get("marsh",{}).get("step",-1)+1,Carry.weight(g.run),Carry.capacity(g.run),simulated]
			note("Unexpected overload in "+overloaded_at)
		if not reached_5000 and g.profile.coins>=5000:
			reached_5000=true
			note("Reached $5000 in chapter %d with $%d. Earnings %s"%[st.chapter+1,g.profile.coins,accounting.summary()])
		if st.chapter!=chapter:
			if chapter>=0:
				times[chapter]=simulated-chapter_at
				note("chapter %d done in %d s, walked %d m, deaths %d" % [chapter+1,times[chapter],walked,stats.deaths])
			chapter=st.chapter
			chapter_at=simulated
			walked=0
			best=INF
		if st.step=="complete" and st.get("demo_end_seen",false) and story._dialogue_kind=="":
			finished=true
			return
		if simulated>LIMIT: failed="ran out of time"
		if failed!="":
			finished=true
			return
		press-=delta
		if story._dialogue_kind!="":
			_talk()
			return
		if g.has_meta("forest_lock"): return
		if scavenge and is_instance_valid(g.loot.open_loot) and g.ui.loot_fit_btn.is_visible_in_tree():
			var marker:LootMarker=g.loot.open_loot
			var stamp:int=marker.get_instance_id()
			if simulated-float(previous_search.get(stamp,-1.0))<0.12:
				failed="Dismissed loot immediately reopened at %s"%marker.position
				return
			previous_search[stamp]=simulated
			var name:String=marker.cache_name
			if name!="":
				var location:=LootTable.key(marker.position)
				caches_opened[location]=name
				name+=" ["+location+"]"
			var balance:int=g.profile.coins
			if stash and name!="" and g.ui.storage_btn.is_visible_in_tree() and Carry.weight(g.run)>=Carry.capacity(g.run)-6:
				var before:=Carry.weight(g.run)
				g.ui.storage_btn.pressed.emit()
				var extras:int=g.loot.storage_keys.find(LootFlow.STORE_EXTRAS)
				if extras>=0:
					g.ui.loot_rows.get_child(extras).pressed.emit()
					stashes+=1
					reclaimed+=before-Carry.weight(g.run)
				if g.loot.storage_open:g.ui.storage_btn.pressed.emit()
			var weight:=Carry.weight(g.run)
			var requested:=""
			var prior:=0
			if invest and marker==destination and g.run.outings.get("index",false):
				requested=LootFlow.Outing.local_item(marker.cache_name)
				prior=g.loot._stock_count(requested)
			g.ui.loot_fit_btn.pressed.emit()
			if requested!="":
				var collected:int=g.loot._stock_count(requested)-prior
				note("Indexed pickup: %d %s"%[collected,requested])
				if collected<=0:
					failed="Second trip did not deliver the indexed supply"
					return
			if Carry.weight(g.run)>maxi(weight,Carry.capacity(g.run)):
				failed="Take what fits exceeded pack capacity"
				return
			if is_instance_valid(g.loot.open_loot):
				if marker.contents.any(func(f):return not f.get("stored",false)):full_stops+=1
				g.ui.loot_leave_btn.pressed.emit()
			if name!="" or balance!=g.profile.coins:
				note("Search %s +$%d, carrying %d/%d"%[name if name!="" else "drop",g.profile.coins-balance,Carry.weight(g.run),Carry.capacity(g.run)])
			return
		var at:Vector3=g.player.position
		if last!=Vector3.INF and last.distance_to(at)<3: walked+=last.distance_to(at)
		elif last!=Vector3.INF:
			# Waking at camp after a death is a fresh start, not being stuck.
			best=INF
			best_at=simulated
		last=at
		_survive()
		snag_t-=delta
		if snag_t<=0:
			if snag_at.distance_to(at)<2 and chapter!=6: _snag()
			snag_at=at
			snag_t=8
		log_t-=delta
		if log_t<=0:
			log_t=30
			note("ch %d.%d '%s' at %s, zombies near %d" % [st.chapter+1,st.count,StoryDirector.of(g)._tracker.text.replace("\n"," / "),(at-PineForestBase.MAP_OFFSET).round(),g.zombies.filter(func(z):return not z.dead and z.position.distance_to(at)<16).size()])
		if g.has_meta("jones_lab"):
			_lab(delta)
			return
		if g.has_meta("school_drain"):
			if story.drain.prompt()=="Wade out to the swamp" and press<=0:
				press=1
				note("press: Wade out to the swamp")
				g._interact()
			dir=Vector2(clampf(SchoolDrain.ORIGIN.x-at.x,-1,1),1)
			return
		if _brawl(delta): return
		if invest and not caches_opened.is_empty():
			_invest(delta)
			return
		var prompt:String=story._prompt()
		if prompt=="" and g.has_node("MarshStory"):
			prompt=g.get_node("MarshStory").prompt()
			var step:int=g.run.marsh.step
			if step!=swamp:
				note("swamp step %d of 7" % (step+1))
				swamp=step
		if prompt!="" and prompt not in ["Talk to Lusth","Enter food truck gun shop","Ride mine lift","Enter the storm drain","Talk to Mara"] and (prompt!="Enter abandoned school" or (st.step=="complete" and not g.run.get("school_passed",false))) and press<=0:
			if prompt!="Enter Jones’s lair" or g.run.get("lift_open",false):
				note("press: "+prompt)
				press=.6
				var truck:=prompt in ["Search supply truck","Search medical truck"]
				var within_limit:=truck and Carry.weight(g.run)<=Carry.capacity(g.run)
				g._interact()
				if truck:
					note("Truck supplies packed %d/%d"%[Carry.weight(g.run),Carry.capacity(g.run)])
					if within_limit and Carry.weight(g.run)>Carry.capacity(g.run):
						failed="Required truck supplies overloaded the player"
				return
		_walk(delta)

	func _invest(delta:float)->void:
		var trips:=int(g.run.get("outings",{}).get("completed",0))
		if trips==2:
			finished=true
			return
		if simulated>240:
			failed="Two trips exceeded four minutes"
			return
		if g.run.get("outings",{}).has("active"):
			_go(destination.position,delta)
			return
		var ui:GameUI=g.ui
		var flow:LootFlow=g.loot
		ui.bag_pressed.emit()
		ui.cache_toggle_btn.pressed.emit()
		ui.storage_btn.pressed.emit()
		if trips==1:
			var idx:=flow.route_actions.find_custom(func(a):return a.has("kits"))
			if idx<0:
				failed="Watch upgrades missing"
				return
			var balance:int=g.profile.coins
			for i in [idx,1,1]:ui.loot_rows.get_child(i).pressed.emit()
			if not g.run.outings.get("index",false) or g.profile.coins!=balance-90:
				failed="Cash installation failed"
				return
			note("Spent $90 on supply index")
		for i in flow.route_actions.size():
			var option:Dictionary=flow.route_actions[i]
			if not option.has("marker"):continue
			if trips==1 and not option.has("supply") and option.kind in ["Nearby","Uncharted","Expedition"]:continue
			destination=option.marker
			note("Following %s to %s"%[option.get("supply",option.kind),destination.cache_name])
			ui.loot_rows.get_child(i).pressed.emit()
			path_t=0
			return
		failed="Missing route for trip "+str(trips+1)

	func _talk() -> void:
		if press>0: return
		press=.5
		var options:Array=story.choice_box.get_children()
		for b in options:
			if b.text in FORWARD and not (b.text=="Return outside" and options.any(func(o):return o.text.begins_with("Descend") or o.text.begins_with("Read") or o.text.begins_with("Open flood") or o.text.begins_with("Wade"))):
				note("say: "+b.text)
				b.pressed.emit()
				return
		for b in options:
			if b.text=="Ask something else":
				b.pressed.emit()
				return
		failed="no way on from dialogue '%s'" % story._dialogue_kind

	func _survive() -> void:
		if g.run.hp<45 and g.run.medicine>0: g.loot._use_medicine()
		if g.run.hunger<40 and g.run.food>0: g.loot._eat()

	func _brawl(_delta:float) -> bool:
		var foe:Zombie=null
		var near:=INF
		for z in g.zombies:
			if z.dead: continue
			var d:float=z.position.distance_to(g.player.position)
			var seek:=22.0 if z.get_meta("forest_wave",-1) in [chapter,MarshStory.WAVE] else 5.0
			# Wading spawns repeat indefinitely. Defend at melee range and keep crossing.
			if z.has_meta("stirred"): seek=1.9
			if d<seek and d<near:
				near=d
				foe=z
		if foe==null: return false
		# A long fight is not being stuck, as long as blows land.
		if struck.size()==2 and is_same(struck[0],foe) and foe.hp<struck[1]: best_at=simulated
		struck=[foe,foe.hp]
		var away:=Vector2(g.player.position.x-foe.position.x,g.player.position.z-foe.position.z).normalized()
		var ready:bool=g.run.fire_cd<=0
		if foe.windup_t>0 and foe.windup_t<.45 and not (ready and foe.hp<=6):
			dir=away.rotated(.5)
		elif near<1.5+(.5 if foe.type=="boss" else 0.0):
			if ready:
				g._face(foe.position)
				g._fire_nearest()
		elif near>4:
			_go(foe.position,_delta)
		elif near>1.4:
			# Step around a tree when the enemy is on its far side.
			dir=-away
			_sidestep(_delta)
		return true

	func _walk(delta:float) -> void:
		var to:Vector3=story.route_goal
		if ForestStory.ensure(g.run).chapter==6 and g.player.position.distance_to(to)<4:
			# Holding the camp is not being stuck, so the clock starts when a fight pulls the player away.
			best=INF
			best_at=simulated
			return
		if to==Vector3.INF: return
		var flat:=Vector2(to.x-g.player.position.x,to.z-g.player.position.z).length()
		if flat<(1.0 if chapter not in [0,1,4,7,8] else 3.0): return
		if to!=goal:
			goal=to
			best=INF
			path_t=0
			path=PackedVector3Array()
		# A long route can first be answered with only its beginning, so its length alone does not
		# show progress. Covering ground does.
		if g.player.position.distance_to(anchor)>15:
			anchor=g.player.position
			best_at=simulated
		if _length()<best-1:
			best=_length()
			best_at=simulated
		if simulated-best_at>150:
			failed="stuck %d m short of %s" % [flat,(to-PineForestBase.MAP_OFFSET).round()]
		_go(to,delta)

	func _snag() -> void:
		var at:Vector3=g.player.position
		var foe=null
		for z in g.zombies:
			if not z.dead and (foe==null or z.position.distance_to(at)<foe.position.distance_to(at)): foe=z
		var hits:=[]
		for i in g.player.get_slide_collision_count():
			var c=g.player.get_slide_collision(i)
			hits.append("%s n=%s" % [c.get_collider(),c.get_normal().snapped(Vector3.ONE*.1)])
		note("SNAG at %s foe=%s path=%d next=%s hits=%s" % [(at-PineForestBase.MAP_OFFSET).snapped(Vector3.ONE*.1),"%s %s wave=%s d=%.1f dy=%.1f hp=%d" % [foe.type,"crawler" if foe.crawler else "",foe.get_meta("forest_wave",-1),foe.position.distance_to(at),foe.position.y-at.y,foe.hp] if foe else "none",path.size(),((path[mini(path_i,path.size()-1)] if path.size() else at)-at).snapped(Vector3.ONE*.1),hits])

	func _length() -> float:
		var total:=0.0
		for i in range(maxi(1,path_i),path.size()): total+=path[i].distance_to(path[i-1])
		return total if path.size()>1 else INF

	func _go(to:Vector3,delta:float) -> void:
		var at:Vector3=g.player.position
		path_t-=delta
		if path_t<=0:
			path_t=1.0
			path=PineForestBase.route(g.get_world_3d().navigation_map,at,g.world.on_terrain(to))
			path_i=1
		while path_i<path.size()-1 and Vector2(path[path_i].x-at.x,path[path_i].z-at.z).length()<.5: path_i+=1
		var next:Vector3=path[path_i] if path_i<path.size() else to
		dir=Vector2(next.x-at.x,next.z-at.z).normalized()
		_sidestep(delta)

	func _sidestep(delta:float) -> void:
		var at:Vector3=g.player.position
		stuck_t+=delta
		if stuck_t>1:
			if at.distance_to(stuck_from)<1.0:
				detour_t=.9
				side=-side
			stuck_from=at
			stuck_t=0
		if detour_t>0:
			detour_t-=delta
			dir=dir.rotated(1.3*side)

	func _lab(_delta:float) -> void:
		var lab=story.lab
		var p:Vector3=lab.local_pos()
		var prompt:String=lab.prompt()
		if not g.run.get("lift_open",false):
			if prompt=="Leave Jones’s lair" and press<=0:
				press=1
				g._interact()
			return
		if prompt in ["Use catwalk access","Lift controls"] and press<=0:
			press=1
			g._interact()
			return
		if lab.floor_index()>0: return
		var next:Vector2=LAB_LIFT[0] if p.x<.8 else LAB_LIFT[1]
		dir=(next-Vector2(p.x,p.z)).normalized()



func _initialize() -> void:
	# This test starts a campaign and writes a save. Require isolated Linux storage.
	if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
		printerr("Run with XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)")
		quit(2)
		return
	play.call_deferred()

func play() -> void:
	var rng_seed:=1
	var from:=1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from=int(a.substr(7))
		if a.begins_with("--seed="): rng_seed=int(a.substr(7))
	seed(rng_seed)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	game._push_into_forest()
	await create_timer(1.1).timeout
	game._start_from_difficulty()
	await game._start_from_menu()
	if from>=5: _skip_to(game,from-1)
	var opening_balance:int=game.profile.coins
	var driver:=Driver.new()
	game.add_child(driver)
	driver.setup(game,0)
	driver.invest=OS.get_cmdline_user_args().has("--invest")
	driver.stash=driver.invest or OS.get_cmdline_user_args().has("--stash")
	driver.scavenge=driver.stash or OS.get_cmdline_user_args().has("--scavenge")
	# The day clock follows real time. Tie it to simulated frames instead.
	game.cycle.now_usec_source=func(): return 1+int(driver.simulated*1000000)
	game.bot=driver
	var started:=Time.get_ticks_msec()
	while not driver.finished: await process_frame
	print("simulated %d s in %d s" % [driver.simulated,(Time.get_ticks_msec()-started)/1000])
	if driver.failed!="":
		printerr("FAIL chapter %d: %s" % [driver.chapter+1,driver.failed])
		quit(1)
		return
	print("Wallet $%d. Accounting %s"%[game.profile.coins,driver.accounting.summary()])
	if opening_balance+int(driver.accounting.summary().net)!=game.profile.coins:
		printerr("FAIL final wallet disagrees with earnings and spending")
		quit(1)
		return
	if driver.invest:
		if driver.accounting.summary().spending!=90 or game.run.outings.completed!=2 or not driver.overloaded_at.is_empty():
			quit(5)
			return
		print("PASS two walking trips with a cash-funded supply index")
		quit()
		return
	if driver.stash:
		print("Stashes ",driver.stashes," freed ",driver.reclaimed," weight")
		if driver.stashes<1 or driver.reclaimed<=0:quit(4);return
	if driver.scavenge:
		print("Scavenging: %d distinct caches, %d partial or full-pack stops, $%d loot cash"%[driver.caches_opened.size(),driver.full_stops,driver.accounting.income.get("loot",0)])
		if not driver.overloaded_at.is_empty():
			printerr("FAIL campaign overloaded safe pickup player in "+driver.overloaded_at)
			quit(1)
			return
		if driver.caches_opened.is_empty() or driver.accounting.income.get("loot",0)<=0:
			printerr("FAIL no cache or no cash collected")
			quit(1)
			return
	if from==1 and not driver.reached_5000:
		printerr("FAIL campaign never reached $5000")
		quit(1)
		return
	print("PASS story played from "+("the ravine" if from<5 else "chapter %d" % from)+" to the end of the swamp, %d deaths" % driver.stats.deaths)
	quit()

func _skip_to(game:Node,chapter:int) -> void:
	var story=game.get_node("ForestStory")
	StoryState.give_watch(game.run)
	story._close_dialogue()
	game.run.lift_open=true
	game.run.below=false
	game.run.forest_story={"step":"campaign","chapter":chapter,"count":0,"jones_departed":true}
	game._show_region(false)
	var ended:Vector3=[ForestStory.GATE,ForestStory.PACK,ForestStory.GEN,ForestStory.CAMP,ForestStory.HELI,ForestStory.NEST,ForestStory.REPAIR_AT][chapter-4]
	game.player.position=game._free_forest_point(ended)
	if chapter==10: game.run.forest_story.step="complete"
