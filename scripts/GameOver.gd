extends CanvasLayer

var can_input : bool = false
var blink_timer : float = 0.0

func _ready() -> void:
	$Control.modulate.a = 0.0
	var t = create_tween()
	t.tween_property($Control, "modulate:a", 1.0, 1.0)
	t.tween_callback(func(): can_input = true)

func _process(delta: float) -> void:
	if can_input:
		blink_timer += delta
		$Control/ColorRect/PressLabel.modulate.a = 1.0 if fmod(blink_timer, 1.0) < 0.5 else 0.0

func _input(event: InputEvent) -> void:
	if not can_input:
		return
	if not event.is_pressed() or event.is_echo():
		return
	get_tree().change_scene_to_file("res://scenes/levels/Level1.tscn")
