extends Node

const SAVE_PATH: String = "user://save.cfg"

var mouse_sensitivity: float = 0.002
var master_volume: float = 1
var unlocked_level: int = 1

func _ready() -> void:
	load_settings()
	apply_volume()

func apply_volume() -> void:
	var bus_idx: int = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(master_volume))

func unlock_level(level_num: int) -> void:
	if level_num > unlocked_level:
		unlocked_level = level_num
		save_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.save(SAVE_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	mouse_sensitivity = cfg.get_value("settings", "mouse_sensitivity", 0.002)
	master_volume = cfg.get_value("settings", "master_volume", 1)
	unlocked_level = cfg.get_value("progress", "unlocked_level", 1)
