extends StaticBody3D

@onready var hide_point: Marker3D = $HidePoint
@onready var exit_point: Marker3D = $ExitPoint

func interact(player: Node3D) -> void:
	player.is_hidden = not player.is_hidden
	
	if player.is_hidden:
		player.collision_shape.disabled = true
		player.global_position = hide_point.global_position
		player.current_hiding_spot = self
	else:
		player.global_position = exit_point.global_position
		player.collision_shape.disabled = false
		player.current_hiding_spot = null
