extends Node2D

@onready var hud = $HUD
@onready var move_hint = $HUD/Control/MoveHint

var batteries_collected : int = 0
var total_batteries : int = 0
var generator_fueled : bool = false
var has_generator : bool = false
var hint_dismissed : bool = false

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	# Generator spawns everything automatically in its own _ready()
	# Wait for it to finish, then connect our signals
	await get_tree().create_timer(0.1).timeout
	_connect_signals()
	_update_hud_rocks()
	_connect_generator()

func _process(delta: float) -> void:
	if hint_dismissed:
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var input = Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	)
	if input.length() > 0.1:
		hint_dismissed = true
		move_hint.visible = false

func _connect_generator() -> void:
	var generator = $Interactables.get_node_or_null("Generator")
	if generator:
		has_generator = true
		generator.fuel_delivered.connect(_on_generator_fueled)
		hud.show_status("COLLECT FUEL & REFUEL THE GENERATOR")
	else:
		has_generator = false
		
func _on_generator_fueled() -> void:
	generator_fueled = true
	hud.show_status("GENERATOR ONLINE")
	$GeneratorSound.play()
	_try_open_exit()

func _connect_signals() -> void:
	batteries_collected = 0
	total_batteries = 0
	
	for child in $Interactables.get_children():
		if child.is_in_group("battery"):
			total_batteries += 1
			child.collected.connect(_on_battery_collected.bind(child))
	
	hud.update_batteries(0, total_batteries)

func _update_hud_rocks() -> void:
	var player = get_tree().current_scene.get_node_or_null("Player")
	if player and hud.has_method("update_rocks"):
		hud.update_rocks(player.rocks)

func _on_battery_collected(battery: Node) -> void:
	batteries_collected += 1
	hud.update_batteries(batteries_collected, total_batteries)
	_try_open_exit()
func _try_open_exit() -> void:
	# Check if all conditions are met
	var batteries_done = batteries_collected >= total_batteries
	var generator_done = not has_generator or generator_fueled
	
	if batteries_done and generator_done:
		_open_exit()

func _open_exit() -> void:
	for door in $Interactables.get_children():
		if door.has_method("open_door"):
			door.open_door()
	hud.show_status("EXIT IS OPEN — ESCAPE!")
