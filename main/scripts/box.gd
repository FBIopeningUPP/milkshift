extends StaticBody3D

signal pressed

@export var target_node: Node3D

func interact(player: Node3D) -> void:
	pressed.emit()
	if target_node and target_node.has_method("interact"):
		target_node.interact(player)
