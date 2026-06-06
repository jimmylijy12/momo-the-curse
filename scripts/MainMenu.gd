extends CanvasLayer

@onready var title_label = $Control/Title
@onready var story_btn   = $Control/MenuContainer/StoryButton
@onready var level_btn   = $Control/MenuContainer/LevelSelect
@onready var options_btn = $Control/MenuContainer/Options
@onready var vol_slider  = $Control/MenuContainer/VolumeSlider
@onready var hover_sound = $Control/HoverSound

func _ready() -> void:
	var screen = get_viewport().get_visible_rect()
	$Control/ColorRect.position = Vector2.ZERO
	$Control/ColorRect.size = screen.size

	# Title sway animation
	var tween = create_tween().set_loops()
	tween.tween_property(title_label, "rotation_degrees", 1.5, 1.2)\
		.set_trans(Tween.TRANS_SINE)
	tween.tween_property(title_label, "rotation_degrees", -1.5, 1.2)\
		.set_trans(Tween.TRANS_SINE)

	for btn in [story_btn, level_btn, options_btn]:
		btn.mouse_entered.connect(_on_hover.bind(btn))
		btn.mouse_exited.connect(_on_unhover.bind(btn))
		btn.focus_mode = Control.FOCUS_ALL
		
		# No borders, no fill — just text
		btn.add_theme_color_override("font_color", Color("#666666"))
		btn.add_theme_font_size_override("font_size", 6)
		
		# Remove any default button styling
		btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	vol_slider.value_changed.connect(_on_volume_changed)

func _on_hover(btn: Button) -> void:
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_font_size_override("font_size", 8)
	# Add underline
	btn.add_theme_constant_override("underline_height", 1)
	if hover_sound:
		hover_sound.play()

func _on_unhover(btn: Button) -> void:
	btn.add_theme_color_override("font_color", Color("#666666"))
	btn.add_theme_font_size_override("font_size", 6)

func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))

func _on_story_pressed() -> void:
	GameState.current_level = 1
	GameState.total_levels = 1
	get_tree().change_scene_to_file("res://scenes/ui/LevelIntro.tscn")

func _on_level_select_pressed() -> void:
	pass

func _on_options_pressed() -> void:
	pass

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("ui_accept"):
		if story_btn.has_focus():
			_on_story_pressed()
		elif level_btn.has_focus():
			_on_level_select_pressed()
		elif options_btn.has_focus():
			_on_options_pressed()
