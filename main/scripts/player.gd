extends CharacterBody3D
@export var push_force: float = 2.5
@export var base_fov: float = 90
@export var sprint_fov: float = 100
@export var speed: float = 6
@export var sprint_speed: float = 12
@export var crouch_speed: float = 3.5
@export var crouch_transition_speed: float = 10
@export var slide_speed: float = 14
@export var slide_duration: float = 2
@export var jump_velocity: float = 6.5
@export var max_jumps: int = 2
@export var ground_accel: float = 14
@export var air_accel: float = 6
@export var wall_jump_push: float = 10
@export var vault_velocity: float = 7
@export var max_carry: int = 2
@export var carry_speed_penalty: float = 0.10
@export var ice_accel: float = 2.5
@export var decoy_scene: PackedScene
@export var climb_speed: float = 5
var on_ladder: bool = false
var carried_milk: int = 0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var is_crouching: bool = false
var is_sliding: bool = false
var slide_timer: float = 0
var slide_direction: Vector3 = Vector3.ZERO
var jumps_left: int = 0
var is_hidden: bool = false
var is_disguised: bool = false
var current_hiding_spot: Node3D = null

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var stand_check: RayCast3D = $CollisionShape3D/StandCheck
@onready var vault_low_check: RayCast3D = $CollisionShape3D/VaultLowCheck
@onready var vault_high_check: RayCast3D = $CollisionShape3D/VaultHighCheck
@onready var interact_ray: RayCast3D = $Head/InteractRay

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * GameData.mouse_sensitivity)
		head.rotate_x(-event.relative.y * GameData.mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	if event.is_action_pressed("interact"):
		if is_hidden and current_hiding_spot:
			current_hiding_spot.interact(self)
		elif interact_ray.is_colliding():
			var collider: Object = interact_ray.get_collider()
			if collider.has_method("interact"):
				collider.interact(self)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if decoy_scene:
			var decoy := decoy_scene.instantiate() as RigidBody3D
			get_tree().current_scene.add_child(decoy)
			decoy.global_position = camera.global_position + -camera.global_transform.basis.z * 1
			decoy.linear_velocity = -camera.global_transform.basis.z * 15 + Vector3.UP * 3

func _physics_process(delta: float) -> void:
	if is_hidden:
		return
	if Input.is_action_just_pressed("drop_milk"):
		drop_milk()
	_handle_crouch(delta)
	
	if on_ladder:
		var climb_dir: float = Input.get_axis("move_backward", "move_forward")
		velocity.y = climb_dir * climb_speed
		if Input.is_action_just_pressed("jump"):
			on_ladder = false
			velocity.y = jump_velocity
		move_and_slide()
		return
	
	if not is_on_floor():
		velocity.y -= gravity * delta

	if is_on_floor():
		jumps_left = max_jumps
	
	if Input.is_action_just_pressed("jump"):
		if vault_low_check.is_colliding() and not vault_high_check.is_colliding():
			velocity.y = vault_velocity
			var forward: Vector3 = -transform.basis.z
			velocity.x = forward.x * sprint_speed
			velocity.z = forward.z * sprint_speed
		elif is_on_wall_only():
			var wall_normal: Vector3 = get_wall_normal()
			velocity.x = wall_normal.x * wall_jump_push
			velocity.z = wall_normal.z * wall_jump_push
			velocity.y = jump_velocity
		elif jumps_left > 0:
			velocity.y = jump_velocity
			jumps_left -= 1

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if Input.is_action_just_pressed("crouch") and is_on_floor() and Input.is_action_pressed("sprint") and direction:
		is_sliding = true
		slide_timer = slide_duration
		slide_direction = direction

	var current_speed: float = speed
	if is_crouching:
		current_speed = crouch_speed
	elif Input.is_action_pressed("sprint"):
		current_speed = sprint_speed
		
	current_speed *= 1 - (carried_milk * carry_speed_penalty)

	if is_sliding:
		slide_timer -= delta
		var slide_t: float = clampf(slide_timer / slide_duration, 0.0, 1.0)
		var current_slide_speed: float = lerpf(crouch_speed, slide_speed, slide_t)
		current_slide_speed *= 1 - (carried_milk * carry_speed_penalty)
		velocity.x = slide_direction.x * current_slide_speed
		velocity.z = slide_direction.z * current_slide_speed

		if slide_timer <= 0.0 or not Input.is_action_pressed("crouch") or Input.is_action_just_pressed("jump"):
			is_sliding = false
	elif is_on_floor():
		var accel: float = ground_accel
		var last_col := get_last_slide_collision()
		if last_col and last_col.get_collider().is_in_group("ice"):
			accel = ice_accel
		if direction:
			velocity.x = lerpf(velocity.x, direction.x * current_speed, ground_accel * delta)
			velocity.z = lerpf(velocity.z, direction.z * current_speed, ground_accel * delta)
		else:
			velocity.x = lerpf(velocity.x, 0.0, ground_accel * delta)
			velocity.z = lerpf(velocity.z, 0.0, ground_accel * delta)
	else:
		if direction:
			velocity.x = lerpf(velocity.x, direction.x * current_speed, air_accel * delta)
			velocity.z = lerpf(velocity.z, direction.z * current_speed, air_accel * delta)
	
	move_and_slide()
	
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var body := col.get_collider()
		if body is RigidBody3D:
			body.apply_central_impulse(-col.get_normal() * push_force)
	
	var target_fov: float = sprint_fov if (Input.is_action_pressed("sprint") or is_sliding) else base_fov
	camera.fov = lerpf(camera.fov, target_fov, 10 * delta)
	
func _handle_crouch(delta: float) -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch")
	if wants_crouch:
		is_crouching = true
	elif is_crouching and not stand_check.is_colliding():
		is_crouching = false
	
	var target_height: float = 0.9 if is_crouching else 1.8
	var target_head_y: float = 0.95 if is_crouching else 1.65
	
	var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
	capsule.height = lerpf(capsule.height, target_height, crouch_transition_speed * delta)
	collision_shape.position.y = capsule.height * 0.5
	head.position.y = lerpf(head.position.y, target_head_y, crouch_transition_speed * delta)

func get_noise_radius() -> float:
	if is_hidden or not is_on_floor():
		return 0
	var noise: float = 0.0
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	
	if is_sliding:
		noise = 15
	elif is_crouching:
		noise = 3 if horizontal_speed > 0.5 else 0
	elif horizontal_speed < 5:
		noise = 0
	elif Input.is_action_pressed("sprint"):
		noise = 12
	else:
		noise = 7
	
	noise += carried_milk * 1.5
	return noise
	
func can_pickup() -> bool:
	return carried_milk < max_carry

func try_pickup_milk() -> bool:
	if not can_pickup():
		return false
	carried_milk += 1
	return true

func drop_milk() -> void:
	if carried_milk <= 0:
		return
	var manager = get_tree().get_first_node_in_group("level_manager")
	if not manager:
		return
	var forward := -global_transform.basis.z
	var drop_position := global_position + forward * 1.2
	
	manager.spawn_dropped_bottle(drop_position)
	carried_milk -= 1
	manager.update_milk_hud()
	
func drop_all_milk() -> void:
	while carried_milk > 0:
		drop_milk()		

func respawn(spawn_position: Vector3) -> void:
	drop_all_milk()
	
	global_position = spawn_position
	velocity = Vector3.ZERO
	
	is_crouching = false
	is_sliding = false
	slide_timer = 0
	slide_direction = Vector3.ZERO
	jumps_left = max_jumps
	
	is_hidden = false
	current_hiding_spot = null
	is_disguised = false
	
	var capsule := collision_shape.shape as CapsuleShape3D
	capsule.height = 1.8
	collision_shape.position.y = 0.9
	collision_shape.disabled = false
	
	head.position.y = 1.65
	camera.fov = base_fov
