extends SceneTree
# Every wardrobe item, on the man and the woman, one at a time:
#   godot --headless --path . --script res://tests/wardrobe.gd
# Checks the item loads, is skinned to bones the live skeleton has, sits on the body, follows a bent
# arm, leg and head, hides what it should, and comes off cleanly.

var failed := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		push_error("FAIL " + what)


func triangles(mi: MeshInstance3D) -> int:
	var n := 0
	for s in mi.mesh.get_surface_count():
		n += mi.mesh.surface_get_array_index_len(s) / 3
	return n


func skinned(mi: MeshInstance3D, sk: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var pose: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		pose.append(sk.get_bone_global_pose(sk.find_bone(mi.skin.get_bind_name(b))) * mi.skin.get_bind_pose(b))
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		for v in range(0, a[Mesh.ARRAY_VERTEX].size(), 7):
			var p := Vector3.ZERO
			for k in per:
				p += pose[a[Mesh.ARRAY_BONES][v * per + k]] * a[Mesh.ARRAY_VERTEX][v] * a[Mesh.ARRAY_WEIGHTS][v * per + k]
			out.append(p)
	return out


func run() -> void:
	var count := 0
	for body in 2:
		var who: String = ["man", "woman"][body]
		var c := GameCharacter.new()
		root.add_child(c)
		c.setup()
		var look := Wardrobe.default_look()
		look.body = body
		c.apply_look(look)
		c.body.anim.stop()
		var sk := c.body.skeleton
		var skin_mesh: MeshInstance3D = sk.get_node(["Ch01_Body", "Ch02_Body"][body])
		var whole := triangles(skin_mesh)
		for slot in WardrobeItems.SLOTS:
			for id in WardrobeItems.options(slot, body):
				if id == "" or id == "none":
					continue
				count += 1
				var label := "%s %s" % [who, id]
				look.wear = {slot: id}
				c.apply_look(look)
				var worn: MeshInstance3D = sk.get_node_or_null("Wear_" + slot)
				check(worn != null and triangles(worn) > 60, label + " is not on the body")
				if worn == null:
					continue
				for b in worn.skin.get_bind_count():
					check(sk.find_bone(worn.skin.get_bind_name(b)) >= 0, label + " bone " + worn.skin.get_bind_name(b))
				sk.reset_bone_poses()
				var rest := skinned(worn, sk)
				var box := AABB(rest[0], Vector3.ZERO)
				for p in rest:
					box = box.expand(p)
				var zone: Vector2 = {"top": Vector2(0.6, 1.6), "bottom": Vector2(0.05, 1.2), "shoes": Vector2(-0.03, 0.4), "gloves": Vector2(1.3, 1.5)}.get(slot, Vector2(0.8, 1.9))
				if WardrobeItems.is_full(id):
					zone.x = 0.05
				check(box.position.y > zone.x and box.end.y < zone.y, "%s height %.2f to %.2f" % [label, box.position.y, box.end.y])
				check(absf(box.get_center().x) < 0.05, label + " is off centre")
				# Bend the joint this item lives on and make sure it goes along without tearing away.
				var joint: String = {"top": "LeftUpperArm", "bottom": "LeftUpperLeg", "shoes": "LeftLowerLeg", "gloves": "LeftLowerArm"}.get(slot, "Head")
				var bone := sk.find_bone(joint)
				var pivot := sk.get_bone_global_pose(bone).origin
				sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, 0.9))
				var bent := skinned(worn, sk)
				var moved := 0.0
				for i in rest.size():
					moved = maxf(moved, rest[i].distance_to(bent[i]))
					check(absf(rest[i].distance_to(pivot) - bent[i].distance_to(pivot)) < 0.14, label + " tears when bent")
				check(moved > 0.01, label + " does not follow " + joint)
				sk.reset_bone_poses()
				print("ok   %-22s %5d triangles  %.2f to %.2f m" % [label, triangles(worn), box.position.y, box.end.y])
		look.wear = {}
		c.apply_look(look)
		check(sk.find_children("Wear_*", "", false, false).is_empty(), who + " still wears something")
		check(triangles(skin_mesh) == whole, who + " body was not restored")
		# Saved looks survive a round trip through the save file, and junk in one is ignored.
		look.wear = {"top": "jacket", "hat": "no_such_hat"}
		look.dye = {"top": 3.0}
		var back := Wardrobe.normalize(JSON.parse_string(JSON.stringify(Wardrobe.normalize(look))))
		check(back.wear.top == "jacket" and back.dye.top == 3 and back.wear.hat == "", who + " save round trip")
		c.queue_free()
	check(Wardrobe.normalize({"body": 0, "wear": {"top": "tank"}}).wear.top == "", "woman's cut offered to the man")
	print("%s: %d items checked, %d problems" % ["PASS" if failed == 0 else "FAIL", count, failed])
	quit(1 if failed else 0)
