extends CanvasLayer

signal intro_finished

@onready var level_label     = $Control/LevelLabel
@onready var lines_container = $Control/VBoxContainer
@onready var press_label     = $Control/PressLabel
@onready var type_sound      = $Control/TypeSound

var lines_data    : Array  = []
var current_line  : int    = 0
var current_char  : int    = 0
var type_timer    : float  = 0.0
var current_label : RichTextLabel = null
var typing_done   : bool   = false
var can_continue  : bool   = false
var waiting       : bool   = false
var scene_changing : bool  = false  # prevents double trigger

const TYPE_SPEED : float = 0.04

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Small delay so the SPACE key from main menu doesn't instantly skip
	await get_tree().create_timer(0.3).timeout
	setup(GameState.current_level, GameState.total_levels, [
		"► Monster can [color=#c0392b]MOVE[/color]",
		"► Monster can [color=#c0392b]SEE[/color]",
		"► Collect [color=#e8a020]3 BATTERIES[/color]",
		"► Reach the [color=#d4d4e0]EXIT[/color]"
	])

func setup(level_num: int, total_levels: int, lines: Array) -> void:
	level_label.text = "LEVEL " + str(level_num) + " / " + str(total_levels)
	lines_data = lines
	press_label.visible = false
	_start_next_line()

func _start_next_line() -> void:
	if current_line >= lines_data.size():
		typing_done = true
		press_label.visible = true
		# Small delay before allowing input so last char registers
		await get_tree().create_timer(0.5).timeout
		can_continue = true
		return

	current_label = RichTextLabel.new()
	current_label.bbcode_enabled = true
	current_label.fit_content = true
	current_label.scroll_active = false
	current_label.custom_minimum_size = Vector2(300, 16)
	current_label.text = ""

	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
	current_label.add_theme_font_override("normal_font", font)
	current_label.add_theme_font_size_override("normal_font_size", 6)
	current_label.add_theme_color_override("default_color", Color("#d4d4e0"))

	lines_container.add_child(current_label)
	current_char = 0

func _process(delta: float) -> void:
	if typing_done or waiting or current_label == null:
		return

	type_timer += delta
	if type_timer >= TYPE_SPEED:
		type_timer = 0.0

		var full_text  : String = lines_data[current_line]
		var plain_text : String = _strip_bbcode(full_text)

		if current_char < plain_text.length():
			current_char += 1
			current_label.text = _partial_bbcode(full_text, current_char)
			if type_sound and not type_sound.playing:
				type_sound.pitch_scale = randf_range(0.9, 1.1)
				type_sound.play()
		else:
			waiting = true
			await get_tree().create_timer(0.25).timeout
			waiting = false
			current_line += 1
			_start_next_line()

func _strip_bbcode(text: String) -> String:
	return text.replace("[color=#c0392b]", "").replace("[/color]", "") \
		.replace("[color=#e8a020]", "").replace("[color=#d4d4e0]", "")

func _partial_bbcode(full: String, n: int) -> String:
	var result      : String = ""
	var plain_count : int    = 0
	var i           : int    = 0

	while i < full.length() and plain_count < n:
		var c = full[i]
		if c == "[":
			var end = full.find("]", i)
			if end != -1:
				result += full.substr(i, end - i + 1)
				i = end + 1
			else:
				i += 1
		else:
			result += c
			plain_count += 1
			i += 1

	if result.contains("[color=") and not result.ends_with("[/color]"):
		result += "[/color]"

	return result

func _input(event: InputEvent) -> void:
	if not can_continue or scene_changing:
		print("blocked — can_continue: ", can_continue, " scene_changing: ", scene_changing)
		return
	if event.is_pressed() and not event.is_echo():
		print("CHANGING SCENE TO LEVEL 1")
		scene_changing = true
		get_tree().change_scene_to_file("res://scenes/levels/Level1.tscn")
