extends SceneTree

# Clothes come only from the two stores and from loot. Walks to both stores, tries
# clothes on, buys, saves and loads, and wears looted pieces.
var failed := 0
var game

func _initialize():
	check.call_deferred()

func expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func body_of() -> Node:
	return game.player.avatar.find_children("*", "Skeleton3D", true, false)[0]

func worn_piece(slot: String) -> bool:
	return body_of().get_node_or_null("Wear_" + slot) != null

func check():
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready:
		await process_frame
	var editor = game.ui.create_panel
	var clothing := []
	for field in editor.choices:
		if field.get_slice(":", 1) in WardrobeItems.CLOTHING or field in ["shirt_color", "pants_color"]:
			clothing.append(field)
	expect(clothing.is_empty(), "no clothes on the character screen %s" % str(clothing))
	expect(editor.choices.has("tone") and editor.choices.has("wear:hair") and editor.choices.has("wear:beard"), "skin tone, hair and beard are on it")
	# A look saved before this change had clothes in it.
	var old := {"body": 0, "tone": 3, "shirt_color": 2, "wear": {"hair": "afro", "top": "jacket"}}
	expect(Wardrobe.undressed(old).wear.top == "" and Wardrobe.undressed(old).wear.hair == "afro", "clothes chosen before this change are gone, hair stays")

	for body in 2:
		await stores(body)
	loot()
	await walk()
	print("PASS clothing stores" if failed == 0 else "FAIL %d checks" % failed)
	quit(1 if failed else 0)

func start(body: int) -> void:
	game.mode = "menu"
	game.profile.look = Wardrobe.normalize({"body": body})
	game._on_start()
	while game.mode != "play":
		if game.mode == "intro":
			for n in game.get_children():
				if n is OmjIntro:
					n.queue_free()
		game.mode = "play"
		await process_frame
	game.run.lift_open = true
	game.run.below = false
	game.run.look_chosen = true
	game._show_region(false)
	game.ui.show_screen("play")

func at_store(id: String) -> void:
	game._clear_zombies()
	# Jones introduces himself on a new run. That is not what is tested here.
	game.get_node("ForestStory")._take_watch()
	game.player.position = game.world.on_terrain(WestValley.spot(WestValley.STORES[id].stand))
	await physics_frame
	await physics_frame

func safe(id: String) -> void:
	var hp: float = game.run.hp
	for i in 90:
		await process_frame
	expect(not game.player.in_dead_zone and game.run.hp >= hp and not game.ui.rad_rect.visible, "no radiation at the %s" % id)

func stores(body: int) -> void:
	var who: String = ["man", "woman"][body]
	await start(body)
	var shop = game.ui.clothing_store
	expect(Clothing.dressed(game.profile.look, game.run).wear.top == "", who + " starts in plain clothes")
	await at_store("clan")
	await safe("clan")
	expect(game._interact_text() == WestValley.STORES.clan.prompt, who + " is offered the clan's clothes: " + game._interact_text())
	game.profile.coins = 50
	game._interact()
	expect(game.mode == "outfit" and shop.visible, who + " opens the clan store")
	expect(shop.buy.disabled, "nothing chosen, nothing to buy")
	expect(not "jacket" in shop._options("top") and "polo" in shop._options("top"), "the clan sells its own stock")
	shop._wear("top", "polo")
	shop.choose("dye:top", 7)
	expect(shop.total() == 40 and worn_piece("top"), "trying on shows the polo and its price")
	shop._wear("shoes", "boots")
	shop.refresh()
	expect(shop.buy.disabled and shop.buy.text == "Need $60 more", "too expensive together: " + shop.buy.text)
	shop.confirm()
	expect(game.mode == "outfit" and game.profile.coins == 50, "cannot buy without the cash")
	shop.cancel()
	expect(game.mode == "play" and not worn_piece("top") and game.profile.coins == 50, "leaving puts the old clothes back")
	game._interact()
	shop._wear("top", "polo")
	shop.choose("dye:top", 7)
	shop.confirm()
	expect(game.profile.coins == 10 and worn_piece("top") and game.run.closet == ["polo"], "bought and worn for $40")
	# The save file holds the outfit.
	game.run = JSON.parse_string(JSON.stringify(game.run))
	var look := Clothing.dressed(game.profile.look, game.run)
	expect(look.wear.top == "polo" and look.dye.top == 7, "outfit survives saving")
	await at_store("gate")
	await safe("gate")
	expect(game._interact_text() == WestValley.STORES.gate.prompt, who + " is offered the Gate House clothes")
	game.profile.coins = 60
	game._interact()
	expect("polo" in shop._options("top") and "jacket" in shop._options("top") and not "tee" in shop._options("top"), "own clothes and new stock at the Gate House")
	shop._wear("bottom", "jeans")
	shop.choose("dye:top", 3)
	expect(shop.total() == 60, "recoloring owned clothes is free")
	shop.confirm()
	look = Clothing.dressed(game.profile.look, game.run)
	expect(look.wear.top == "polo" and look.dye.top == 3 and look.wear.bottom == "jeans" and game.profile.coins == 0, "full outfit from both stores")
	# Loot over a bought outfit.
	Carry.add_item(game.run, "base_top_red", 1)
	Clothing.wear(game.run, "base_top_red")
	look = Clothing.dressed(game.profile.look, game.run)
	expect(look.wear.top == "" and look.shirt_color == 1 and look.wear.bottom == "jeans", "a looted base top goes on instead of the polo")
	game._interact()
	shop.step("wear:top", 1)
	while shop.draft.wear.top != "polo":
		shop.step("wear:top", 1)
	expect(shop.total() == 0, "putting the polo back on is free")
	shop.confirm()
	expect(game.run.worn.is_empty() and Carry.count(game.run, "base_top_red") == 1 and Clothing.dressed(game.profile.look, game.run).wear.top == "polo", "the looted top goes back in the bag")
	expect(game.profile.look.wear.top == "", "the character's own look has no clothes in it")

func loot() -> void:
	var seen := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 4000:
		for find in LootTable.roll(LootTable.TIERS.keys()[i % LootTable.TIERS.size()], rng, {"pistol": false, "melee": []}, "forest"):
			seen[find.item] = int(seen.get(find.item, 0)) + 1
	print("loot rolls: ", seen)
	for group in LootTable.GROUPS:
		for id in LootTable.GROUPS[group]:
			expect(seen.has(id), "%s turns up as loot" % id)
	for body in 2:
		for id in Clothing.PIECES:
			var piece: Dictionary = Clothing.PIECES[id]
			if not (piece.has("item") or piece.has("base")):
				continue
			var run := {"items": {id: 1}, "worn": {}}
			var before := Clothing.dressed({"body": body}, run)
			var said := Clothing.wear(run, id)
			var after := Clothing.dressed({"body": body}, run)
			expect(said == "" and before.hash() != after.hash(), "%s changes the %s" % [id, ["man", "woman"][body]])

func walk() -> void:
	var nav: RID = game.get_world_3d().navigation_map
	game.set_process(false)
	var body := Player.new()
	root.add_child(body)
	body.floor_max_angle = .95
	body.floor_snap_length = .55
	body.position = game.world.on_terrain(game.world.get_spawn_point())
	for i in 30:
		await physics_frame
	# Every way off the edge is held.
	for at in [WestValley.CLAN, Vector2(140, 231), Vector2(60, 120), WestValley.GATE]:
		for turn in 16:
			var from := WestValley.spot(at)
			var step := Vector3(cos(turn * TAU / 16), 0, sin(turn * TAU / 16)) * .5
			for i in 160:
				var to := from + step
				from = to if PineForestBase.contains(to) else WestValley.hold(from, to)
				if WestValley.plan(from).x > 173:
					break
			if not PineForestBase.contains(from):
				expect(false, "the edge near %s does not hold" % str(at))
	for id in ["clan", "gate", "park"]:
		var to: Vector3 = game.world.get_spawn_point() if id == "park" else WestValley.spot(WestValley.STORES[id].stand)
		to = game.world.on_terrain(to)
		var path := PineForestBase.route(nav, body.position, to)
		if path.is_empty() or path[-1].distance_to(to) > 2:
			expect(false, "route to the %s ends at %s" % [id, str(path[-1] - PineForestBase.MAP_OFFSET) if path.size() else "nothing"])
			return
		for target in path:
			for i in 900:
				var v := target - body.position
				var d := Vector2(v.x, v.z)
				if d.length() < .5:
					break
				var heading := d.normalized()
				if i > 75 and i % 90 < 35:
					heading = heading.rotated(1.35)
				var before := body.position
				body.move(heading, 1. / 60)
				if not PineForestBase.contains(body.position):
					# The game holds the player at the edge in the same way.
					if WestValley.contains(before):
						body.position = WestValley.hold(before, body.position)
					else:
						body.position.x = maxf(body.position.x, PineForestBase.MAP_OFFSET.x + PineForestBase.BOUNDS.position.x)
				if i % 20 == 0:
					await physics_frame
				if i == 899:
					expect(false, "blocked at %s on the way to the %s" % [str(body.position - PineForestBase.MAP_OFFSET), id])
					return
		expect(body.position.distance_to(to) < 2, "walked to the %s" % id)
