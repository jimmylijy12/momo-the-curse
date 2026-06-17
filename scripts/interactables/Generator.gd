extends Area2D

signal fuel_delivered

var fuel_count : int = 0
var fuel_needed : int = 3

@onready var prompt_label = $PromptLabel

func _ready() -> void:
	add_to_group("generator")
	# Connect BOTH signals — fuel is an Area2D, so it triggers area_entered
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)  # ADD THIS
	body_exited.connect(_on_body_exited)  # ← add this
	if prompt_label:
		prompt_label.visible = false
	
	match GameState.current_level:
		1: fuel_needed = 0
		2: fuel_needed = 0
		3: fuel_needed = 2
		4: fuel_needed = 3
		5: fuel_needed = 3
		6: fuel_needed = 5
		7: fuel_needed = 6
		_: fuel_needed = 3

func _on_area_entered(area: Area2D) -> void:
	# Fuel is an Area2D, so it comes through here
	if area.is_in_group("fuel") and not area.is_carried:
		_consume_fuel(area)

func _consume_fuel(fuel: Area2D) -> void:
	fuel.queue_free()
	fuel_count += 1
	$RefuelSound.play()
	
	# Alert Momos
	_alert_momos()
	
	# Update HUD
	var hud = get_tree().current_scene.get_node("HUD")
	if hud:
		hud.show_status("FUEL: " + str(fuel_count) + "/" + str(fuel_needed))
	
	# Check complete
	if fuel_count >= fuel_needed:
		fuel_delivered.emit()

func _alert_momos() -> void:
	const GENERATOR_SOUND_RANGE = 500.0
	for momo in get_tree().get_nodes_in_group("momo"):
		var dist = global_position.distance_to(momo.global_position)
		if dist <= GENERATOR_SOUND_RANGE:
			momo.investigate(global_position)

func _show_prompt() -> void:
	if prompt_label:
		prompt_label.visible = true
		prompt_label.text = "Drop fuel here"

func _hide_prompt() -> void:
	if prompt_label:
		prompt_label.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_show_prompt()  # ← add this

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_hide_prompt()  # ← add this
