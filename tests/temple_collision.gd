extends SceneTree
func _initialize()->void:
 if not OS.get_user_data_dir().begins_with("/tmp/bj-ravine-"):
  quit(2)
  return
 check.call_deferred()
func check()->void:
 var game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 while not game._town_ready:await process_frame
 game.set_process(false)
 game.set_physics_process(false)
 var original:Node3D=get_first_node_in_group("temple_colonnade")
 var installed:=get_nodes_in_group("temple_collision")
 var index:=0
 for body in get_nodes_in_group("temple_collision"):body.collision_layer=256
 for mesh:MeshInstance3D in original.find_children("*","MeshInstance3D",true,false):
  var body:=StaticBody3D.new()
  body.collision_layer=128
  body.collision_mask=0
  var col:=CollisionShape3D.new()
  var shape:=ConcavePolygonShape3D.new()
  shape.set_faces(original.get_parent()._local(mesh)*mesh.mesh.get_faces())
  if index>=installed.size() or installed[index].transform!=Transform3D.IDENTITY or installed[index].get_child(0).shape.get_faces()!=shape.get_faces():
   printerr("FAIL installed collision differs from scan ",index)
   quit(1)
   return
  index+=1
  col.shape=shape
  body.add_child(col)
  original.get_parent().add_child(body)
 if index!=installed.size() or index==0:
  quit(1)
  return
 print("MATCH intact mesh bodies ",index)
 await physics_frame
 var samples:=0
 var bad:=0
 var largest:=0.0
 for x in range(-16,17):
  for z in range(-8,9):
   var at:=original.global_position+Vector3(x*.5+.037,8,z*.5+.019)
   var space=root.get_world_3d().direct_space_state
   var a=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*12,128))
   if a.is_empty() or a.normal.y<.7:continue
   samples+=1
   var b=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*12,256))
   if b.is_empty():bad+=1;continue
   var gap:float=absf(a.position.y-b.position.y)
   largest=maxf(largest,gap)
   if gap>.12:
    bad+=1
    print("GAP ",x*.5," ",z*.5," high ",a.position.y," low ",b.position.y," collider ",b.collider.get_path())
 if samples<200:
  printerr("FAIL insufficient temple surface coverage")
  quit(1)
  return
 print("COLLISION samples ",samples," gaps ",bad," max ",largest)
 quit(1 if bad>0 else 0)
