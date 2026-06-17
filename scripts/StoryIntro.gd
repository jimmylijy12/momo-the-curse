extends CanvasLayer

signal intro_finished

@onready var lines_container = $Control/VBoxContainer
@onready var press_label     = $Control/PressLabel
@onready var type_sound      = $Control/TypeSound

var lines_data: Array = []
var current_line: int = 0
var current_char: int = 0
var type_timer: float = 0.0
var current_label: RichTextLabel = null

var typing_done: bool = false
var can_continue: bool = false
var waiting: bool = false
var scene_changing: bool = false
var setup_done: bool = false
var blink_timer: float = 0.0

const TYPE_SPEED: float = 0.01

var story_lines = [
	"For decades, rumors have persisted of a secluded clan in Southeast Asia devoted to a forbidden entity known as Momo.",


	"Those who encounter the curse vanish without explanation.",


	"Your investigation has led you to the entrance of an isolated cave, where a ritual offering is underway.",


	"Whatever resides within this place is the source of the curse.",


	"You chose to investigate.",

	"Enter the cave. Uncover the truth.",

	"Do not trust what you see."
]


func _ready() -> void:
	AudioManager.stop_music()

	process_mode = Node.PROCESS_MODE_ALWAYS
	lines_container.add_theme_constant_override("separation", 8)

	lines_data = story_lines

	press_label.text = "PRESS ANYTHING TO ENTER THE CAVE"
	press_label.visible = false

	_start_next_line()

	setup_done = true


func _start_next_line() -> void:
	if current_line >= lines_data.size():
		typing_done = true
		press_label.visible = true

		await get_tree().create_timer(0.5).timeout

		can_continue = true
		return

	current_label = RichTextLabel.new()
	current_label.bbcode_enabled = true
	current_label.fit_content = true
	current_label.scroll_active = false
	current_label.custom_minimum_size.x = 240
	current_label.clip_contents = false
	current_label.text = ""

	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")

	current_label.add_theme_font_override("normal_font", font)
	current_label.add_theme_font_size_override("normal_font_size", 5)
	current_label.add_theme_color_override("default_color", Color("#d4d4e0"))

	current_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	current_label.autowrap_mode = TextServer.AUTOWRAP_WORD

	lines_container.add_child(current_label)

	current_char = 0


func _process(delta: float) -> void:
	if press_label.visible:
		blink_timer += delta
		press_label.modulate.a = 1.0 if fmod(blink_timer, 1.0) < 0.5 else 0.0

	if typing_done or waiting or current_label == null:
		return

	type_timer += delta

	if type_timer >= TYPE_SPEED:
		type_timer = 0.0

		var full_text: String = lines_data[current_line]

		if current_char < full_text.length():
			current_char += 1
			current_label.text = full_text.substr(0, current_char)

			if type_sound and not type_sound.playing:
				type_sound.pitch_scale = randf_range(0.9, 1.1)
				type_sound.play()

		else:
			waiting = true

			var pause := 0.8

			if current_line == 4 or current_line == 5:
				pause = 1.5

			await get_tree().create_timer(pause).timeout

			waiting = false
			current_line += 1

			_start_next_line()


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return

	if scene_changing:
		return

	if not setup_done:
		return

	if not typing_done:
		_skip_typing()
		return

	if can_continue:
		scene_changing = true

		get_tree().change_scene_to_file(
			"res://scenes/ui/StoryImages.tscn"
		)


func _skip_typing() -> void:
	typing_done = true
	waiting = false
	current_label = null

	for child in lines_container.get_children():
		child.queue_free()

	for line in lines_data:
		var label = RichTextLabel.new()

		label.bbcode_enabled = true
		label.fit_content = true
		label.scroll_active = false
		label.custom_minimum_size.x = 240
		label.clip_contents = false

		label.text = line

		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD

		var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")

		label.add_theme_font_override("normal_font", font)
		label.add_theme_font_size_override("normal_font_size", 4)
		label.add_theme_color_override("default_color", Color("#d4d4e0"))

		lines_container.add_child(label)

	typing_done = true
	waiting = false
	current_label = null

	press_label.visible = true
	can_continue = true
