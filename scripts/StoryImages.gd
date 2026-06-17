extends CanvasLayer

@onready var story_image = $Control/StoryImage

var images = [
	preload("res://assets/images/ritual.png"),
	preload("res://assets/images/cave.png"),
]
var current_image : int = 0
var can_skip : bool = true

func _ready() -> void:
	story_image.modulate.a = 0.0
	_show_next_image()

func _show_next_image() -> void:
	if current_image >= images.size():
		get_tree().change_scene_to_file("res://scenes/ui/LevelIntro.tscn")
		return

	story_image.texture = images[current_image]
	can_skip = false

	var t = create_tween()
	t.tween_property(story_image, "modulate:a", 1.0, 0.8)
	t.tween_interval(1.0)
	t.tween_property(story_image, "modulate:a", 0.0, 0.8)
	t.tween_callback(func():
		current_image += 1
		can_skip = true
		_show_next_image()
	)

func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if not can_skip:
		return
	current_image += 1
	story_image.modulate.a = 0.0
	_show_next_image()
