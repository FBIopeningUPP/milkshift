
extends CharacterBody3D

signal player_caught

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
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var nav_ready := false
var nav_target_set := false


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	add_to_group("guards")
	if patrol_points.is_empty():
		for child in get_children():
			if child is Marker3D:
				patrol_points.append(child)
	await get_tree().physics_frame
	nav_ready = true

func move_to(target: Vector3, speed: float) -> bool:
	if not nav_ready:
		return true
	
	if not nav_target_set or nav_agent.target_position.distance_to(target) > 0.5:
		nav_agent.target_position = target
		nav_target_set = true
	
	if not nav_agent.is_target_reachable():
		velocity.x = 0
		velocity.z = 0
		return false
	
	var next_pos = nav_agent.get_next_path_position()
	
	if nav_agent.is_navigation_finished():
		velocity.x = 0
		velocity.z = 0
		return false
	
	next_pos.y = global_position.y
	
	var direction = global_position.direction_to(next_pos)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if direction.length_squared() > 0.001:
		look_at(global_position + direction, Vector3.UP)
	return true

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	player_visible = _can_see_player()
	_update_suspicion(delta)
	
	if current_state in [State.PATROL, State.SUSPICIOUS, State.SEARCH, State.RETURN]:
		if _can_hear_player():
			last_known_pos = player.global_position
			current_state = State.INVESTIGATE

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
			if not patrol_points.is_empty():
				move_to(patrol_points[patrol_index].global_position, patrol_speed)

		State.SUSPICIOUS:
			_investigate()

		State.INVESTIGATE:
			move_to(last_known_pos, patrol_speed)

		State.ALERT:
			current_state = State.CHASE

		State.CHASE:
			move_to(player.global_position, chase_speed)

		State.SEARCH:
			_search(delta)

		State.RETURN:
			move_to(patrol_points[patrol_index].global_position, patrol_speed)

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
		print("BUSTED!")
		player_caught.emit()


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
	if not player or player.is_hidden:
		return false
		
	var noise_radius: float = player.get_noise_radius()
	if noise_radius <= 0:
		return false
	var distance := global_position.distance_to(player.global_position)
	if distance > noise_radius:
		return false
	var ray_start := global_position + Vector3.UP
	var ray_end := player.global_position - Vector3.UP
	
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [get_rid(), player.get_rid()]
	
	var space_state := get_world_3d().direct_space_state
	var result: Dictionary = space_state.intersect_ray(query)
	
	var effective_radius := noise_radius
	
	if not result.is_empty():
		effective_radius *= .55
	
	return distance <= effective_radius
