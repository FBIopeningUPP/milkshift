extends AnimatableBody3D

@export var slide_offset: Vector3 = Vector3(1.6, 0, 0)
@export var open_duration: float = .4

var is_open: bool = false
var closed_pos: Vector3 = Vector3.ZERO
var tween: Tween

func _ready() -> void:
	closed_pos = position
	
func interact(player: Node3D) -> void:
	is_open = not is_open
	var target_pos: Vector3 = closed_pos + slide_offset if is_open else closed_pos
	
	if tween and tween.is_valid():
		tween.kill()
		
	tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target_pos, open_duration)
