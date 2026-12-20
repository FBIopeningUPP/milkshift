extends RigidBody3D

@export var noise_radius: float = 16

var triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(_body: Node) -> void:
	if triggered:
		return
	triggered = true
	
	for guard in get_tree().get_nodes_in_group("guards"):
		if is_instance_valid(guard) and global_position.distance_to(guard.global_position) <= noise_radius:
			if guard.has_method("alert_to_position"):
				guard.alert_to_position(global_position)
	queue_free()
