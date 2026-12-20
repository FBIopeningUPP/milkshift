extends CanvasLayer

@onready var milk_label: Label = $MilkLabel
@onready var status_label: Label = $StatusLabel

var guard_bars = {}

func _ready() -> void:
	for guard in get_tree().get_nodes_in_group("guards"):
		var bar = ProgressBar.new()
		bar.max_value = 100
		bar.visible = false
		$AlertContainer.add_child(bar)
		
		guard_bars[guard] = bar
		guard.suspicion_changed.connect(_on_suspicion_changed)

func _on_suspicion_changed(guard, amount) -> void:
	var bar = guard_bars[guard]
	bar.value = amount * 100
	bar.visible = amount > 0
	
	if amount >= 1:
		bar.modulate = Color.RED
	elif guard.current_state == guard.State.SUSPICIOUS:
		bar.modulate = Color.YELLOW
	else:
		bar.modulate = Color.WHITE

func update_milk(carried: int, max_carry: int, extracted: int, required: int) -> void:
	milk_label.text = "Carried: %d / %d  |  Extracted: %d / %d" % [carried, max_carry, extracted, required]

func show_status(message: String) -> void:
	status_label.text = message
