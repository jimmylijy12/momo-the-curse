extends CanvasLayer

@onready var title_label  = $Control/Title
@onready var story_btn    = $Control/MenuContainer/StoryButton
@onready var level_btn    = $Control/MenuContainer/LevelSelect
@onready var options_btn  = $Control/MenuContainer/Options
@onready var vol_slider   = $Control/MenuContainer/VolumeSlider
@onready var hover_sound  = $Control/HoverSound
@onready var momo_anim = $Control/TitleSprite
@onready var momo = $Control/MomoSprite

var title_tween : Tween
var flash_timer : float = 0.0
var last_hovered : Button = null

func _ready() -> void:
	AudioManager.play_music(preload("res://assets/audio/horror logo.wav"))
	momo_anim.play("default")
	momo.play("default")

	for btn in [story_btn, level_btn, options_btn]:
		btn.mouse_entered.connect(_on_hover.bind(btn))
		btn.focus_mode = Control.FOCUS_ALL
		btn.add_theme_color_override("font_color", Color("#ffffff"))
		btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
		btn.add_theme_font_size_override("font_size", 6)
		btn.add_theme_stylebox_override("normal",  StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover",   StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("focus",   StyleBoxEmpty.new())

	vol_slider.value_changed.connect(_on_volume_changed)
	_animate_title()

func _animate_title() -> void:
	# Sway + pulse scale
	title_tween = create_tween().set_loops()
	title_tween.tween_property(title_label, "rotation_degrees", 1.5, 1.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	title_tween.tween_property(title_label, "rotation_degrees", -1.5, 1.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Separate scale pulse tween
	var scale_tween = create_tween().set_loops()
	scale_tween.tween_property(title_label, "scale", Vector2(1.05, 1.05), 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	scale_tween.tween_property(title_label, "scale", Vector2(0.95, 0.95), 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Flicker the color between red shades
	var color_tween = create_tween().set_loops()
	color_tween.tween_property(title_label, "modulate", Color("#ff0000"), 0.6) \
		.set_trans(Tween.TRANS_SINE)
	color_tween.tween_property(title_label, "modulate", Color("#8b0000"), 0.6) \
		.set_trans(Tween.TRANS_SINE)

func _on_hover(btn: Button) -> void:
	## Unhover previous
	#if last_hovered != null and last_hovered != btn:
		#last_hovered.text = last_hovered.text.trim_prefix("► ")
		#last_hovered.add_theme_color_override("font_color", Color("#ffffff"))
		#last_hovered.add_theme_font_size_override("font_size", 6)
#
	## Hover new
	#btn.text = "► " + btn.text.trim_prefix("► ")
	#btn.add_theme_color_override("font_color", Color("#c0392b"))
	#btn.add_theme_font_size_override("font_size", 6)
	#last_hovered = btn
	# Reset ALL buttons to white (normal + hover states)
	for b in [story_btn, level_btn, options_btn]:
		b.text = b.text.trim_prefix("► ")
		b.add_theme_color_override("font_color", Color("#ffffff"))
		b.add_theme_color_override("font_hover_color", Color("#ffffff"))  # ADD THIS
	
	# Highlight hovered button (normal + hover states)
	btn.text = "► " + btn.text
	btn.add_theme_color_override("font_color", Color("#c0392b"))
	btn.add_theme_color_override("font_hover_color", Color("#c0392b"))

	if hover_sound:
		hover_sound.play()

func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))

func _on_story_pressed() -> void:
	GameState.current_level = 1
	GameState.total_levels = 7
	get_tree().change_scene_to_file("res://scenes/ui/StoryIntro.tscn")

func _on_level_select_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/LevelSelect.tscn")

func _on_options_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/OptionsMenu.tscn")
