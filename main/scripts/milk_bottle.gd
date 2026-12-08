extends Area3D

signal collected

@export var bob_speed: float = 2.6
@export var bob_height: float = .1
@export var rotate_speed: float = 1.5

var start_y: float = 0
var time_passed: float = 0

func _ready() -> void:
	start_y = position.y
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	time_passed += delta
	rotate_y(rotate_speed * delta)
	position.y = start_y + sin(time_passed * bob_speed) * bob_height

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		collected.emit()
		queue_free()
