
extends CharacterBody3D

enum State {PATROL, SUSPICIOUS, INVESTIGATE, ALERT, CHASE, SEARCH, RETURN}

@export var patrol_speed: float = 3.0
@export var patrol_points: Array[Marker3D] = []
@export var chase_speed: float = 6.5
@export var vision_range: float = 12.0
@export var vision_angle: float = 60.0
@export var search_duration: float = 3.0
@export var catch_distance: float = 1.6

@export_group("Awareness")
@export var suspicion_gain: float = 0.45
@export var suspicion_loss: float = 0.20
@export var investigate_threshold: float = 0.30

var suspicion: float = 0.0
var player_visible: bool = false

signal suspicion_changed(guard, amount)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var current_state: State = State.PATROL
var patrol_index: int = 0
var player: CharacterBody3D = null
var last_known_pos: Vector3 = Vector3.ZERO
var search_timer: float = 0.0

@onready var vision_ray: RayCast3D = $VisionRay


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	add_to_group("guards")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	player_visible = _can_see_player()
	_update_suspicion(delta)

	if player_visible and suspicion >= 1.0 and current_state != State.CHASE:
		current_state = State.ALERT

	if current_state == State.PATROL:
		if player_visible and suspicion >= investigate_threshold:
			current_state = State.SUSPICIOUS
		elif _can_hear_player():
			last_known_pos = player.global_position
			current_state = State.INVESTIGATE

	if player_visible:
		last_known_pos = player.global_position

	if current_state == State.CHASE and not player_visible:
		search_timer = search_duration
		current_state = State.SEARCH

	match current_state:
		State.PATROL:
			_patrol(delta)

		State.SUSPICIOUS:
			_investigate()

		State.INVESTIGATE:
			_investigate()

		State.ALERT:
			current_state = State.CHASE

		State.CHASE:
			_chase()

		State.SEARCH:
			_search(delta)

		State.RETURN:
			_return_to_patrol()

	move_and_slide()


func _update_suspicion(delta: float) -> void:
	if player_visible:
		suspicion += suspicion_gain * delta
		last_known_pos = player.global_position
	else:
		suspicion -= suspicion_loss * delta

	suspicion = clampf(suspicion, 0.0, 1.0)
	suspicion_changed.emit(self, suspicion)


func _patrol(_delta: float) -> void:
	if patrol_points.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var target: Vector3 = patrol_points[patrol_index].global_position
	target.y = global_position.y

	var to_target: Vector3 = target - global_position

	if to_target.length() < 0.5:
		patrol_index = (patrol_index + 1) % patrol_points.size()
		return

	var direction: Vector3 = to_target.normalized()

	velocity.x = direction.x * patrol_speed
	velocity.z = direction.z * patrol_speed

	look_at(global_position + direction, Vector3.UP)


func _chase() -> void:
	if not player_visible:
		return

	var target: Vector3 = player.global_position
	target.y = global_position.y

	var direction: Vector3 = (target - global_position).normalized()

	velocity.x = direction.x * chase_speed
	velocity.z = direction.z * chase_speed

	look_at(global_position + direction, Vector3.UP)

	if global_position.distance_to(player.global_position) <= catch_distance:
		print("BUSTED! Restarting level...")
		get_tree().reload_current_scene()


func _can_see_player() -> bool:
	if not player or player.is_hidden:
		return false

	var to_player: Vector3 = player.global_position - global_position

	if to_player.length() > vision_range:
		return false

	var forward: Vector3 = -global_transform.basis.z

	if rad_to_deg(forward.angle_to(to_player.normalized())) > vision_angle * 0.5:
		return false

	vision_ray.target_position = vision_ray.to_local(player.global_position + Vector3.UP)
	vision_ray.force_raycast_update()

	return vision_ray.is_colliding() and vision_ray.get_collider() == player


func _investigate() -> void:
	var target: Vector3 = last_known_pos
	target.y = global_position.y

	var to_target: Vector3 = target - global_position

	if to_target.length() < 0.8:
		search_timer = search_duration
		current_state = State.SEARCH
		return

	var direction: Vector3 = to_target.normalized()

	velocity.x = direction.x * patrol_speed
	velocity.z = direction.z * patrol_speed

	look_at(global_position + direction, Vector3.UP)


func _search(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

	rotate_y(1.5 * delta)

	search_timer -= delta

	if search_timer <= 0.0:
		current_state = State.RETURN


func _return_to_patrol() -> void:
	if patrol_points.is_empty():
		current_state = State.PATROL
		return

	var target: Vector3 = patrol_points[patrol_index].global_position
	target.y = global_position.y

	var direction: Vector3 = target - global_position

	if direction.length() < 0.5:
		current_state = State.PATROL
		suspicion = 0.0
		suspicion_changed.emit(self, suspicion)
		return

	direction = direction.normalized()

	velocity.x = direction.x * patrol_speed
	velocity.z = direction.z * patrol_speed

	look_at(global_position + direction, Vector3.UP)


func _can_hear_player() -> bool:
	if not player:
		return false

	var noise_radius: float = player.get_noise_radius()

	return noise_radius > 0.0 and global_position.distance_to(player.global_position) <= noise_radius
