extends CharacterBody3D

@export var mouse_senstivity: float = .002
@export var speed: float = 6
@export var sprint_speed: float = 12
@export var crouch_speed: float = 3.5
@export var crouch_transition_speed: float = 10
@export var slide_speed: float = 14
@export var slide_duration: float = 2
@export var jump_velocity: float = 6.5


var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var is_crouching: bool = false
var is_sliding: bool = false
var slide_timer: float = 0
var slide_direction: Vector3 = Vector3.ZERO

@onready var head: Node3D = $Head
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var stand_check: RayCast3D = $CollisionShape3D/StandCheck

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_senstivity)
		head.rotate_x(-event.relative.y * mouse_senstivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	_handle_crouch(delta)
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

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

	if is_sliding:
		slide_timer -= delta
		var slide_t: float = clampf(slide_timer / slide_duration, 0.0, 1.0)
		var current_slide_speed: float = lerpf(crouch_speed, slide_speed, slide_t)
		velocity.x = slide_direction.x * current_slide_speed
		velocity.z = slide_direction.z * current_slide_speed

		if slide_timer <= 0.0 or not Input.is_action_pressed("crouch") or Input.is_action_just_pressed("jump"):
			is_sliding = false
	elif direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed)
		velocity.z = move_toward(velocity.z, 0.0, current_speed)

	move_and_slide()
	
func _handle_crouch(delta: float) -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch")
	if wants_crouch:
		is_crouching = true
	elif is_crouching and not stand_check.is_colliding():
		is_crouching = false
	
	var target_height: float = 1 if is_crouching else 2
	var target_head_y: float = 0.8 if is_crouching else 1.6
	
	var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
	capsule.height = lerpf(capsule.height, target_height, crouch_transition_speed * delta)
	collision_shape.position.y = capsule.height * 0.5
	head.position.y = lerpf(head.position.y, target_head_y, crouch_transition_speed * delta)
		
