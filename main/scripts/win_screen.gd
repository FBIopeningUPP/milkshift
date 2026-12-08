extends CanvasLayer

@onready var restart_button: Button = $VBoxContainer/RestartButton 
@onready var quit_button: Button = $VBoxContainer/QuitButton

func _ready() -> void:
	restart_button.pressed.connect(_on_restart)
	quit_button.pressed.connect(_on_quit)

func show_win() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
	
func _on_quit() -> void:
	get_tree().quit()
