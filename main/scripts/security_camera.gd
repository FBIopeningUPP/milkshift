extends Node3D

signal player_spotted(last_pos: Vector3)

@export var sweep_angle: float = 70
@export var sweep_speed: float = 1
@export var vision_range: float = 12
@export var vision_angle: float = 50
@export var suspicion_gain: float = 0.6
@export var suspicion_loss: float = 0.3

var suspicion: float = 0
var sweep_time: float = 0
var player: CharacterBody3D = null

@onready var pivot: Node3D = $Pivot
@onready var vision_ray: RayCast3D = $Pivot/VisionRay

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if _can_see_player():
		suspicion = minf(suspicion + suspicion_gain * delta, 1)
		if suspicion >= 1:
			player_spotted.emit(player.global_position)
			for guard in get_tree().get_nodes_in_group("guards"):
				if guard.has_method("alert_to_position"):
					guard.alert_to_position(player.global_position)
			suspicion = 0
	else:
		suspicion = maxf(suspicion - suspicion_loss * delta, 0)
		sweep_time += delta
		pivot.rotation.y = sin(sweep_time * sweep_speed) * deg_to_rad(sweep_angle * 0.5)

func _can_see_player() -> bool:
	if not is_instance_valid(player) or player.is_hidden:
		return false
	
	var to_player: Vector3 = player.global_position - pivot.global_position
	if to_player.length() > vision_range:
		return false
	
	var forward: Vector3 = -pivot.global_transform.basis.z
	if rad_to_deg(forward.angle_to(to_player.normalized())) > vision_angle * 0.5:
		return false
	
	vision_ray.target_position = vision_ray.to_local(player.global_position + Vector3.UP)
	vision_ray.force_raycast_update()
	return vision_ray.is_colliding() and vision_ray.get_collider() == player
