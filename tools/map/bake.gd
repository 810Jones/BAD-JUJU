extends SceneTree
# Makes way/map/paths.res, the mesh people and infected walk on. Run it after the ground,
# the trees or any solid prop changes:
#   XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://tools/map/bake.gd -- --bake-map
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	while not game._town_ready: await process_frame
	var mesh:NavigationMesh = game.world.nav_region.navigation_mesh
	print("polygons ",mesh.get_polygon_count()," points ",mesh.get_vertices().size())
	print("saved ",ResourceSaver.save(mesh,World.MAP_PATHS,ResourceSaver.FLAG_COMPRESS))
	quit()
