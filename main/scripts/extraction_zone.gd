extends Area3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	
	var manager: Node = get_tree().get_first_node_in_group("level_manager")
	if manager and manager.can_extract():
		print("CLOCKED OUT! Level Complete!")
		var win_screen: Node = get_tree().get_first_node_in_group("win_screen")
		if win_screen:
			win_screen.show_win()
	else:
		print("Not enough milk yet!")
