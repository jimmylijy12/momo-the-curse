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
var scene_changing : bool  = false

const TYPE_SPEED : float = 0.05

# Each line is [prefix_text, colored_text, color_hex]
# prefix shows instantly, colored text types out
var parsed_lines : Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(0.3).timeout
	setup(GameState.current_level, GameState.total_levels,
		_get_lines_for_level(GameState.current_level))

func setup(level_num: int, total_levels: int, lines: Array) -> void:
	level_label.text = "LEVEL " + str(level_num) + " / " + str(total_levels)
	lines_data = lines
	parsed_lines = []

	# Parse each line into prefix + colored word
	for line in lines_data:
		parsed_lines.append(_parse_line(line))

	press_label.visible = false
	_start_next_line()

# Parse "► MOMO CAN [color=#c0392b]SEE[/color]"
# into { prefix: "► MOMO CAN ", colored: "SEE", color: "#c0392b" }
func _parse_line(line: String) -> Dictionary:
	var color_start = line.find("[color=")
	if color_start == -1:
		return { "prefix": line, "colored": "", "color": "" }

	var prefix = line.substr(0, color_start)
	var color_tag_end = line.find("]", color_start)
	var color_hex = line.substr(color_start + 7, color_tag_end - color_start - 7)
	var content_start = color_tag_end + 1
	var content_end = line.find("[/color]", content_start)
	var colored_text = line.substr(content_start, content_end - content_start)

	return { "prefix": prefix, "colored": colored_text, "color": color_hex }

func _start_next_line() -> void:
	if current_line >= parsed_lines.size():
		typing_done = true
		press_label.visible = true
		await get_tree().create_timer(0.4).timeout
		can_continue = true
		return

	var parsed = parsed_lines[current_line]

	current_label = RichTextLabel.new()
	current_label.bbcode_enabled = true
	current_label.fit_content = true
	current_label.scroll_active = false
	current_label.custom_minimum_size = Vector2(300, 16)

	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
	current_label.add_theme_font_override("normal_font", font)
	current_label.add_theme_font_size_override("normal_font_size", 6)
	current_label.add_theme_color_override("default_color", Color("#d4d4e0"))

	lines_container.add_child(current_label)

	# Show prefix instantly
	if parsed["colored"] == "":
		# No colored part — show whole line and move on
		current_label.text = parsed["prefix"]
		current_char = 0
		waiting = true
		await get_tree().create_timer(0.2).timeout
		waiting = false
		current_line += 1
		_start_next_line()
	else:
		# Show prefix instantly, type out colored part
		current_label.text = parsed["prefix"]
		current_char = 0

func _process(delta: float) -> void:
	if typing_done or waiting or current_label == null:
		return

	var parsed = parsed_lines[current_line]
	if parsed["colored"] == "":
		return

	type_timer += delta
	if type_timer >= TYPE_SPEED:
		type_timer = 0.0
		var colored_text : String = parsed["colored"]
		var color : String = parsed["color"]

		if current_char < colored_text.length():
			current_char += 1
			var partial = colored_text.substr(0, current_char)
			current_label.text = parsed["prefix"] + \
				"[color=" + color + "]" + partial + "[/color]"

			if type_sound and not type_sound.playing:
				type_sound.pitch_scale = randf_range(0.9, 1.1)
				type_sound.play()
		else:
			# Line done
			waiting = true
			await get_tree().create_timer(0.2).timeout
			waiting = false
			current_line += 1
			_start_next_line()

func _get_lines_for_level(lvl: int) -> Array:
	match lvl:
		1:
			return [
				"► MOMO CAN [color=#c0392b]MOVE[/color]",
				"► MOMO CAN [color=#c0392b]SEE[/color]",
				"► COLLECT [color=#e8a020]3 BATTERIES[/color]",
                "► REACH THE [color=#d4d4e0]EXIT[/color]"
			]
		2:
			return [
				"► A NEW THREAT HAS ARRIVED",
				"► MOMO CAN [color=#c0392b]PHASE THROUGH WALLS[/color]",
				"► COLLECT [color=#e8a020]4 BATTERIES[/color]",
                "► REACH THE [color=#d4d4e0]EXIT[/color]"
			]
		3:
			return [
				"► TWO NOW HUNT YOU",
				"► MOMO IS [color=#c0392b]FASTER[/color]",
				"► COLLECT [color=#e8a020]4 BATTERIES[/color]",
                "► USE [color=#d4d4e0]TORCHES[/color] TO NAVIGATE"
			]
		4:
			return [
				"► THE DARK GROWS DEEPER",
				"► TWO MOMOS HUNT YOU",
				"► MOMO IS [color=#c0392b]RELENTLESS[/color]",
                "► COLLECT [color=#e8a020]5 BATTERIES[/color]"
			]
		5:
			return [
				"► YOU CANNOT HIDE FOREVER",
				"► THREE MOMOS HUNT YOU",
				"► MOMO CAN [color=#c0392b]HEAR YOU RUN[/color]",
                "► COLLECT [color=#e8a020]5 BATTERIES[/color]"
			]
		6:
			return [
				"► ALMOST THERE",
				"► THREE MOMOS",
				"► THEY ARE [color=#c0392b]RELENTLESS[/color]",
                "► COLLECT [color=#e8a020]6 BATTERIES[/color]"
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

func _input(event: InputEvent) -> void:
	if not can_continue or scene_changing:
		return
	if event.is_pressed() and not event.is_echo():
		scene_changing = true
		get_tree().change_scene_to_file("res://scenes/levels/Level1.tscn")
