extends Area3D

func _ready() -> void:
	body_entered.connect(func(b):
		if b.is_in_group("player"):
			b.is_disguised = true
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.show_status("Disguised as Milkman!")
			queue_free()
	)
