extends StaticBody3D

@export var lights_to_toggle: Array[Light3D] = []
@export var dark_vision_range: float = 6

var lights_on: bool = true

func interact(_player: Node3D) -> void:
	lights_on = not lights_on
	for light in lights_to_toggle:
		if is_instance_valid(light):
			light.visible = lights_on
	for guard in get_tree().get_nodes_in_group("guards"):
		if is_instance_valid(guard):
			guard.vision_range = 12 if lights_on else dark_vision_range
