extends AnimatableBody3D

@export var door_size: Vector2 = Vector2(4.0, 4.2)
@export var open_duration: float = .4

var is_open: bool = false
var closed_pos: Vector3 = Vector3.ZERO
var slide_offset: Vector3 = Vector3.ZERO
var tween: Tween

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
	closed_pos = position

	var box_shape: BoxShape3D = collision_shape.shape.duplicate()
	box_shape.size = Vector3(door_size.x, door_size.y, 0.4)
	collision_shape.shape = box_shape
	collision_shape.position.y = door_size.y * 0.5

	var box_mesh: BoxMesh = mesh_instance.mesh.duplicate()
	box_mesh.size = Vector3(door_size.x, door_size.y, 0.4)
	mesh_instance.mesh = box_mesh
	mesh_instance.position.y = door_size.y * 0.5

	slide_offset = Vector3(door_size.x + 0.1, 0, 0)

func interact(player: Node3D) -> void:
	is_open = not is_open
	var target_pos: Vector3 = closed_pos + slide_offset if is_open else closed_pos

	if tween and tween.is_valid():
		tween.kill()

	tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target_pos, open_duration)
