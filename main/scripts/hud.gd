extends CanvasLayer

@onready var milk_label: Label = $MilkLabel
@onready var status_label: Label = $StatusLabel

func update_milk(collected: int, required: int) -> void:
	milk_label.text = "Milk: %d / %d" % [collected, required]

func show_status(message: String) -> void:
	status_label.text = message
