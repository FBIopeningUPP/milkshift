
extends Node3D

@export var required_milk: int = 2
@export var milk_bottle_scene: PackedScene
@export var level_number: int = 1
var milk_extracted: int = 0

var spawn_position: Vector3
var player: CharacterBody3D
var guard_positions: Dictionary = {}


func _ready() -> void:
	add_to_group("level_manager")

	player = get_tree().get_first_node_in_group("player")

	if player:
		spawn_position = player.global_position

	for guard in get_tree().get_nodes_in_group("guards"):
		guard_positions[guard] = guard.global_position

		if not guard.player_caught.is_connected(_on_player_caught):
			guard.player_caught.connect(_on_player_caught)

	for bottle in get_tree().get_nodes_in_group("milk"):
		connect_bottle(bottle)

	update_milk_hud()

	print("Objective: Extract %d milk bottles!" % required_milk)


func connect_bottle(bottle: Node) -> void:
	if not bottle.collected.is_connected(_on_milk_collected):
		bottle.collected.connect(_on_milk_collected)


func _on_milk_collected() -> void:
	update_milk_hud()


func spawn_dropped_bottle(drop_position: Vector3) -> void:
	if not milk_bottle_scene:
		push_error("Milk bottle scene is not assigned!")
		return

	var bottle = milk_bottle_scene.instantiate()
	bottle.position = to_local(drop_position)
	add_child(bottle)

	connect_bottle(bottle)


func update_milk_hud() -> void:
	var hud = get_tree().get_first_node_in_group("hud")

	if hud and player:
		hud.update_milk(
			player.carried_milk,
			player.max_carry,
			milk_extracted,
			required_milk
		)


func can_extract() -> bool:
	return milk_extracted >= required_milk


func deliver_milk(player_node: Node) -> void:
	if player_node.carried_milk <= 0:
		return

	milk_extracted += player_node.carried_milk
	player_node.carried_milk = 0

	print("Milk extracted: %d / %d" % [milk_extracted, required_milk])

	update_milk_hud()

	if can_extract():
		GameData.unlock_level(level_number + 1)

		var win_screen = get_tree().get_first_node_in_group("win_screen")

		if win_screen:
			win_screen.show_win()


func _on_player_caught() -> void:
	print("Player caught! Respawning...")

	if player:
		player.respawn(spawn_position)

	for guard in guard_positions:
		if not is_instance_valid(guard):
			continue

		guard.global_position = guard_positions[guard]
		guard.velocity = Vector3.ZERO
		guard.suspicion = 0.0
		guard.player_visible = false
		guard.last_known_pos = Vector3.ZERO
		guard.current_state = guard.State.PATROL
		guard.patrol_index = 0

		if "nav_target_set" in guard:
			guard.nav_target_set = false

	update_milk_hud()

	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_status("Caught! Try again!")
