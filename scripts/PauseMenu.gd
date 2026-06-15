extends CanvasLayer

@onready var restart_btn   = $Control/RestartButton
@onready var mainmenu_btn  = $Control/MainMenuButton
@onready var controls_label = $Control/ControlsLabel
@onready var resume_btn    = $Control/ResumeButton
@onready var hover_sound = $Control/HoverSound

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	controls_label.text = "Controls\nWASD / ARROWS — MOVE\nE — INTERACT\nF / SPACE - THROW"
	_setup_btn(resume_btn)
	_setup_btn(restart_btn)
	_setup_btn(mainmenu_btn)
	resume_btn.pressed.connect(_on_resume)
	restart_btn.pressed.connect(_on_restart)
	mainmenu_btn.pressed.connect(_on_main_menu)

func _on_resume() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	get_tree().paused = false
	queue_free()

func _on_restart() -> void:
	get_tree().paused = false
	queue_free()
	get_tree().change_scene_to_file("res://scenes/levels/Level1.tscn")

func _on_main_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false
	queue_free()
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")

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

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_resume()
