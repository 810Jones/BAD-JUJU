class_name PineForestBase
extends Node3D

# Poly Haven Pine Forest scene, CC0: https://polyhaven.com/collections/pine_forest
# This is the replacement level root. Gameplay landmarks can be attached to Anchors.
const TERRAIN = preload("res://assets/env/pine_forest/terrain.obj")
const PLACEMENTS = "res://assets/env/pine_forest/placements.txt"
const MODELS = {
	"pine": "res://assets/env/polyhaven/glb/pine_a_lod2.glb",
	"fir": "res://assets/env/polyhaven/glb/fir_a_lod2.glb",
	"fern": "res://assets/env/polyhaven/glb/fern_lod1.glb",
	"rock": "res://assets/env/polyhaven/glb/rock_a_lod1.glb",
	"dead": "res://assets/env/polyhaven/glb/dead_tree_lod1.glb",
}

func _ready() -> void:
	name = "PineForestBase"
	var land := MeshInstance3D.new()
	land.name = "Terrain"
	land.mesh = TERRAIN
	var surface := StandardMaterial3D.new()
	surface.albedo_texture = load("res://assets/env/polyhaven/textures/terrain_forest_ground_04_diff.jpg")
	surface.uv1_triplanar = true
	surface.uv1_world_triplanar = true
	surface.uv1_scale = Vector3.ONE / 8.0
	land.material_override = surface
	add_child(land)
	var body := StaticBody3D.new()
	body.name = "TerrainCollision"
	var collision := CollisionShape3D.new()
	collision.shape = TERRAIN.create_trimesh_shape()
	body.add_child(collision)
	body.add_to_group("nav_source")
	add_child(body)
	var positions: Dictionary = {}
	for key in MODELS:
		positions[key] = []
	var file := FileAccess.open(PLACEMENTS, FileAccess.READ)
	if file == null:
		push_error("Pine Forest placements missing: " + PLACEMENTS)
		return
	while file != null and not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 5 or not positions.has(row[0]):
			continue
		var s := float(row[4])
		positions[row[0]].append(Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(float(row[1]), float(row[2]), float(row[3]))))
	for key in MODELS:
		var scene: PackedScene = load(MODELS[key])
		var instance := scene.instantiate()
		var mesh := _first_mesh(instance)
		if mesh == null:
			instance.free()
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = positions[key].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, positions[key][i])
		var visual := MultiMeshInstance3D.new()
		visual.name = key.capitalize() + "Instances"
		visual.multimesh = multi
		add_child(visual)
		instance.free()
	var anchors := Node3D.new()
	anchors.name = "Anchors"
	add_child(anchors)

func _first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and node.mesh != null:
		return node.mesh
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null
