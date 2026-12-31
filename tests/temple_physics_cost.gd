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
 var body:Player=game.player
 var original:Node3D=get_first_node_in_group("temple_colonnade")
 var started:=Time.get_ticks_usec()
 var hits:=0
 for repeat in 12:
  for x in range(-18,19):
   for z in range(-10,11):
    var xf:=body.global_transform
    xf.origin=original.global_position+Vector3(x*.5,.3,z*.5)
    for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
     if body.test_move(xf,direction*.35):hits+=1
 print("PHYSICS probes ",12*37*21*4," hits ",hits," ms ",(Time.get_ticks_usec()-started)/1000.)
 quit()
