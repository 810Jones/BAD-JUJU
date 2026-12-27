extends Node3D

var game: Node
var jones: Player
var campsite: Node3D
var was_visible := false

func build(g: Node) -> void:
	game = g
	campsite = game.world.get_node_or_null("ScoutDressing/area_camp_big")
	jones = Player.new()
	jones.set_meta("agent_jones", true)
	jones.collision_layer = 0
	jones.collision_mask = 0
	add_child(jones)
	jones.setup()
	jones.play("idle")
	jones.avatar.hold("gun", "pistol", false)
	var origin := Vector3(game.menu_eye.x, 0, game.menu_eye.z)
	jones.position = origin + game.menu_fwd * (game.RUNNER_DEPTH + 3.2) + game.menu_right * 3.8
	jones.position = game.world.on_terrain(jones.position,0.0)
	jones.face(origin - game.menu_right * 3.0)
	var rim := OmniLight3D.new()
	rim.position = jones.position + Vector3.UP * 1.9 - game.menu_fwd + game.menu_right
	rim.light_color = Color("ffd5a3")
	rim.light_energy = 1.65
	rim.omni_range = 4
	add_child(rim)
	refresh(0)

func refresh(completed: int) -> void:
	jones.visible = completed < 3
	if campsite and not was_visible:
		was_visible = campsite.visible
		campsite.hide()

func _process(_delta: float) -> void:
	visible = game.mode == "menu" and game.menu_push_t < 0
	if not visible and was_visible and campsite:
		campsite.show()
		was_visible = false
