extends CanvasLayer

@onready var battery_label = $Control/BatteryLabel
@onready var status_label  = $Control/StatusLabel


func update_batteries(current: int, total: int) -> void:
	battery_label.text = "BATTERIES: " + str(current) + " / " + str(total)

func show_status(message: String) -> void:
	status_label.text = message
