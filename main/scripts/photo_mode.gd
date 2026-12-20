extends CanvasLayer

@export var fly_speed: float = 8

var active: bool = false
var prev_camera: Camera3D = null

@onready var photo_cam: Camera3D = $PhotoCam

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("photo_mode"):
		_toggle_photo_mode()
		return
	if active and event is InputEventMouseMotion:
		photo_cam.rotate_y(-event.relative.x * GameData.mouse_sensitivity)
		photo_cam.rotate_object_local(Vector3.RIGHT, -event.relative.y * GameData.mouse_sensitivity)

func _process(delta: float) -> void:
	if not active:
		return
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var move_vec: Vector3 = (photo_cam.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	photo_cam.global_position += move_vec * fly_speed * delta

func _toggle_photo_mode() -> void:
	active = not active
	visible = active
	get_tree().paused = active
	if active:
		prev_camera = get_viewport().get_camera_3d()
		if prev_camera:
			photo_cam.global_transform = prev_camera.global_transform
		photo_cam.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif is_instance_valid(prev_camera):
		prev_camera.make_current()
