extends Area3D

func _ready() -> void:
	body_entered.connect(func(b): if b.is_in_group("player"): b.on_ladder = true)
	body_exited.connect(func(b): if b.is_in_group("player"): b.on_ladder = false)
