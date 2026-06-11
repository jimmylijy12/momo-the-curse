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
var setup_done : bool = false

const TYPE_SPEED : float = 0.01

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(0.1).timeout
	setup(GameState.current_level, 7, _get_lines_for_level(GameState.current_level))
	setup_done = true

func _get_lines_for_level(lvl: int) -> Array:
	match lvl:
		1:
			return [
				"► MOMO [color=#c0392b]HAUNTS you[/color]",
				"► MOMO can [color=#c0392b]SEE[/color]",
				"► COLLECT [color=#e8a020]2 BATTERIES[/color]",
				"► REACH THE [color=#d4d4e0]EXIT[/color]"
			]
		2:
			return [
				"► A NEW THREAT HAS ARRIVED",
				"► MOMO CAN [color=#c0392b]MOVE[/color]",
				"► MOMO CAN [color=#c0392b]SEE[/color]",
				"► MOMO CAN [color=#c0392b]PHASE THROUGH WALLS[/color]",
				"► COLLECT [color=#e8a020]4 BATTERIES[/color]",
				"► REACH THE [color=#d4d4e0]EXIT[/color]"
			]
		3:
			return [
				"► TWO NOW HUNT YOU",
				"► MOMO CAN [color=#c0392b]MOVE[/color]",
				"► MOMO CAN [color=#c0392b]SEE[/color]",
				"► MOMO CAN [color=#c0392b]PHASE THROUGH WALLS[/color]",
				"► COLLECT [color=#e8a020]4 BATTERIES[/color]",
				"► USE [color=#d4d4e0]TORCHES[/color] TO NAVIGATE"
			]
		4:
			return [
				"► THE DARK GROWS DEEPER",
				"► TWO MOMOS HUNT YOU",
				"► MOMO IS [color=#c0392b]FASTER[/color]",
				"► COLLECT [color=#e8a020]5 BATTERIES[/color]",
				"► TORCHES ARE YOUR ONLY LIGHT"
			]
		5:
			return [
				"► YOU CANNOT HIDE FOREVER",
				"► THREE MOMOS HUNT YOU",
				"► MOMO IS [color=#c0392b]FASTER[/color]",
				"► MOMO CAN [color=#c0392b]HEAR YOU RUN[/color]",
				"► COLLECT [color=#e8a020]5 BATTERIES[/color]"
			]
		6:
			return [
				"► ALMOST THERE",
				"► THREE MOMOS",
				"► THEY ARE [color=#c0392b]RELENTLESS[/color]",
				"► COLLECT [color=#e8a020]6 BATTERIES[/color]",
				"► WALK SLOWLY"
			]
		7:
			return [
				"► FINAL LEVEL",
				"► FOUR MOMOS HUNT YOU",
				"► THEY ARE [color=#c0392b]EVERYWHERE[/color]",
				"► COLLECT [color=#e8a020]6 BATTERIES[/color]",
				"► [color=#c0392b]SURVIVE[/color]"
			]
		_:
			return ["► GOOD LUCK"]

func setup(level_num: int, total_levels: int, lines: Array) -> void:
	level_label.text = "LEVEL " + str(level_num) + " / " + str(total_levels)
	lines_data = lines
	press_label.visible = false
	_start_next_line()

func _start_next_line() -> void:
	if current_line >= lines_data.size():
		typing_done = true
		press_label.visible = true
		await get_tree().create_timer(0.5).timeout
		can_continue = true
		return

	current_label = RichTextLabel.new()
	current_label.bbcode_enabled = true
	current_label.fit_content = false          # CHANGED: was true
	current_label.scroll_active = false
	current_label.custom_minimum_size = Vector2(300, 10)  # CHANGED: was 16, now 10
	current_label.size = Vector2(300, 10)      # ADDED: fixed size
	current_label.clip_contents = false        # ADDED
	current_label.text = ""

	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
	current_label.add_theme_font_override("normal_font", font)
	current_label.add_theme_font_size_override("normal_font_size", 5)
	current_label.add_theme_color_override("default_color", Color("#d4d4e0"))
	current_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	current_label.autowrap_mode = TextServer.AUTOWRAP_WORD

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
	if not event.is_pressed() or event.is_echo():
		return
	
	if scene_changing:
		return
	
	if not setup_done:
		return
		
	if not typing_done:
		# Skip typing — show all lines instantly
		_skip_typing()
		return
	
	if can_continue:
		scene_changing = true
		get_tree().change_scene_to_file("res://scenes/levels/Level1.tscn")

func _skip_typing() -> void:
	# Stop typing process
	typing_done = true
	waiting = false
	current_label = null
	
	for child in lines_container.get_children():
		child.queue_free()
	
	for line in lines_data:
		var label = RichTextLabel.new()
		label.bbcode_enabled = true
		label.fit_content = false          # CHANGED: was true
		label.scroll_active = false
		label.custom_minimum_size = Vector2(300, 10)  # CHANGED: was 16
		label.size = Vector2(300, 10)      # ADDED
		label.clip_contents = false        # ADDED
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		
		var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
		label.add_theme_font_override("normal_font", font)
		label.add_theme_font_size_override("normal_font_size", 5)
		label.add_theme_color_override("default_color", Color("#d4d4e0"))
		lines_container.add_child(label)
	
	typing_done = true
	waiting = false
	current_label = null
	press_label.visible = true
	can_continue = true
