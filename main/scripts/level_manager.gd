extends Node3D

@export var required_milk: int = 2

var milk_collected: int = 0

func _ready() -> void:
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.update_milk(milk_collected, required_milk)
	add_to_group("level_manager")
	for bottle in get_tree().get_nodes_in_group("milk"):
		bottle.collected.connect(_on_milk_collected)
	print("Objective: Collect %d milk bottles!" % required_milk)

func _on_milk_collected() -> void:
	milk_collected += 1
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.update_milk(milk_collected, required_milk)
		if can_extract():
			hud.show_status("All milk collected! Head to the Extraction Zone!")
	print("Milk collected: %d / %d" % [milk_collected, required_milk])
	if can_extract():
		print("All milk collected! Head to the Extraction Zone!")

func can_extract() -> bool:
	return milk_collected >= required_milk 
