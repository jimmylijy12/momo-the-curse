extends CanvasLayer

@onready var vol_slider  = $Control/VolumeSlider
@onready var back_btn    = $Control/BackButton
@onready var quit_btn    = $Control/QuitButton
@onready var hover_sound = $Control/HoverSound

func _ready() -> void:
	vol_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	vol_slider.value_changed.connect(_on_volume_changed)
	_setup_btn(back_btn)
	_setup_btn(quit_btn)
	back_btn.pressed.connect(_on_back_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
	
func _on_hover(btn: Button) -> void:
	btn.text = "► " + btn.text.trim_prefix("► ")
	btn.add_theme_color_override("font_color", Color("#c0392b"))
	if hover_sound:
		hover_sound.play()

func _on_unhover(btn: Button) -> void:
	btn.text = btn.text.trim_prefix("► ")
	btn.add_theme_color_override("font_color", Color("#ffffff"))

func _setup_btn(btn: Button) -> void:
	btn.add_theme_font_size_override("font_size", 6)
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_stylebox_override("normal",  StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover",   StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus",   StyleBoxEmpty.new())
	btn.mouse_entered.connect(_on_hover.bind(btn))
	btn.mouse_exited.connect(_on_unhover.bind(btn))
