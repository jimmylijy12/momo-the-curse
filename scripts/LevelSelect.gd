extends CanvasLayer

@onready var buttons_container = $Control/ButtonsContainer
@onready var back_btn          = $Control/BackButton
@onready var hover_sound       = $Control/HoverSound

func _ready() -> void:
	for i in range(1, 8):
		var btn = Button.new()
		btn.text = "LEVEL " + str(i)
		_setup_btn(btn)
		btn.pressed.connect(_on_level_pressed.bind(i))
		buttons_container.add_child(btn)
	_setup_btn(back_btn)
	back_btn.pressed.connect(_on_back_pressed)

func _on_hover(btn: Button) -> void:
	btn.text = "► " + btn.text.trim_prefix("► ")
	btn.add_theme_color_override("font_color", Color("#c0392b"))
	if hover_sound:
		hover_sound.play()

func _on_unhover(btn: Button) -> void:
	btn.text = btn.text.trim_prefix("► ")
	btn.add_theme_color_override("font_color", Color("#ffffff"))

func _on_level_pressed(level: int) -> void:
	GameState.current_level = level
	GameState.total_levels  = 7
	get_tree().change_scene_to_file("res://scenes/ui/LevelIntro.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")

func _setup_btn(btn: Button) -> void:
	btn.add_theme_font_size_override("font_size", 6)
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_stylebox_override("normal",  StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover",   StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus",   StyleBoxEmpty.new())
	btn.mouse_entered.connect(_on_hover.bind(btn))
	btn.mouse_exited.connect(_on_unhover.bind(btn))
