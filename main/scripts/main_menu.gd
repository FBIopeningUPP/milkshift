extends Control

@onready var main_panel: VBoxContainer = $MainPanel
@onready var levels_panel: VBoxContainer = $LevelsPanel
@onready var settings_panel: VBoxContainer = $SettingsPanel

@onready var level2_btn: Button = $LevelsPanel/Level2Button
@onready var level3_btn: Button = $LevelsPanel/Level3Button

@onready var sens_slider: HSlider = $SettingsPanel/SensSlider
@onready var vol_slider: HSlider = $SettingsPanel/VolSlider

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	$MainPanel/PlayButton.pressed.connect(func(): _load_level(1))
	$MainPanel/LevelsButton.pressed.connect(_show_levels)
	$MainPanel/SettingsButton.pressed.connect(_show_settings)
	$MainPanel/QuitButton.pressed.connect(func(): get_tree().quit())
	
	$LevelsPanel/Level1Button.pressed.connect(func(): _load_level(1))
	level2_btn.pressed.connect(func(): _load_level(2))
	level3_btn.pressed.connect(func(): _load_level(3))
	$LevelsPanel/LevelsBackButton.pressed.connect(_show_main)
	
	sens_slider.value = GameData.mouse_sensitivity
	vol_slider.value = GameData.master_volume
	sens_slider.value_changed.connect(_on_sens_changed)
	vol_slider.value_changed.connect(_on_vol_changed)
	$SettingsPanel/SettingsBackButton.pressed.connect(_on_settings_back)
	
	_refresh_level_locks()

func _refresh_level_locks() -> void:
	level2_btn.disabled = GameData.unlocked_level < 2
	level3_btn.disabled = GameData.unlocked_level < 3

func _load_level(num: int) -> void:
	get_tree().change_scene_to_file("res://scenes/level/level%d.tscn" % num)

func _show_main() -> void:
	main_panel.visible = true
	levels_panel.visible = false
	settings_panel.visible = false

func _show_levels() -> void:
	_refresh_level_locks()
	main_panel.visible = false
	levels_panel.visible = true

func _show_settings() -> void:
	main_panel.visible = false
	settings_panel.visible = true

func _on_sens_changed(val: float) -> void:
	GameData.mouse_sensitivity = val

func _on_vol_changed(val: float) -> void:
	GameData.master_volume = val
	GameData.apply_volume()

func _on_settings_back() -> void:
	GameData.save_settings()
	_show_main()
