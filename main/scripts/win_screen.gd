extends CanvasLayer

const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"

@onready var restart_button: Button = $VBoxContainer/RestartButton 
@onready var next_level_button: Button = $VBoxContainer/NextLevelButton
@onready var menu_button: Button = $VBoxContainer/MenuButton
@onready var quit_button: Button = $VBoxContainer/QuitButton

func _ready() -> void:
	restart_button.pressed.connect(_on_restart)
	next_level_button.pressed.connect(_on_next_level)
	menu_button.pressed.connect(_on_menu)
	quit_button.pressed.connect(_on_quit)

func show_win() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_next_level() -> void:
	var manager := get_tree().get_first_node_in_group("level_manager")
	var next_level: int = (manager.level_number + 1) if manager else 1
	var path: String = "res://scenes/level/level%d.tscn" % next_level

	get_tree().paused = false
	get_tree().change_scene_to_file(path if ResourceLoader.exists(path) else MENU_SCENE)

func _on_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

func _on_quit() -> void:
	get_tree().quit()
