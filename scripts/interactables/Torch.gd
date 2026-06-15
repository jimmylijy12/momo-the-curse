extends Interactable

@onready var light = $PointLight2D
@onready var sprite = $AnimatedSprite2D

var is_carried : bool = false
var player : Node2D = null

func _ready() -> void:
	super._ready()
	hold_time = 0.0
	interaction_key = "interact"
	light.enabled = true
	sprite.play("lit")
	_add_prompt_label()
	_check_existing_overlaps()
	
func _check_existing_overlaps() -> void:
	var bodies = get_overlapping_bodies()
	for body in bodies:
		if body.is_in_group("player") or body.name == "Player":
			player_in_range = true
			_show_prompt()
			_show_outline()
			break
	var areas = get_overlapping_areas()
	for area in areas:
		if area.is_in_group("player"):
			player_in_range = true
			_show_prompt()
			_show_outline()
			break
			
func _add_prompt_label() -> void:
	# Remove existing if any (prevents duplicates)
	if has_node("PromptLabel"):
		return
	var new_prompt = Label.new()
	new_prompt.name = "PromptLabel"
	new_prompt.text = "Press [E] to pick up"
	new_prompt.visible = false
	new_prompt.position = Vector2(-30, -20)
	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
	new_prompt.add_theme_font_override("font", font)
	new_prompt.add_theme_font_size_override("font_size", 6)
	add_child(new_prompt)

func _on_interact() -> void:
	if is_carried:
		_drop()
	else:
		_pick_up()

func _pick_up() -> void:
	var p = get_tree().current_scene.get_node("Player")
	if p.held_rock != null or p.held_torch != null or p.held_fuel != null:
		return
	$PickupSound.play()
	is_carried = true
	player = get_tree().current_scene.get_node("Player")
	player.held_torch = self
	get_parent().remove_child(self)
	player.add_child(self)
	position = Vector2(10, -6)
	if has_node("PromptLabel"):
		$PromptLabel.queue_free()  # ← exactly like Fuel
	$CollisionShape2D.disabled = true
	_hide_outline()

func _drop() -> void:
	$DropSound.play()
	is_carried = false
	var level = get_tree().current_scene
	var facing : Vector2 = player.get_facing_direction()
	var drop_pos : Vector2 = player.global_position + facing * 22.0
	player.remove_child(self)
	level.add_child(self)
	global_position = drop_pos
	$CollisionShape2D.disabled = false
	# Re-add prompt exactly like Fuel does
	var new_prompt = Label.new()
	new_prompt.name = "PromptLabel"
	new_prompt.text = "Press [E] to pick up"
	new_prompt.visible = false
	new_prompt.position = Vector2(-30, -20)
	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
	new_prompt.add_theme_font_override("font", font)
	new_prompt.add_theme_font_size_override("font_size", 6)
	add_child(new_prompt)
	player = null

func _physics_process(_delta: float) -> void:
	light.energy = 0.7 + randf() * 0.3

func _show_prompt() -> void:
	if is_carried:
		return
	if has_node("PromptLabel"):
		$PromptLabel.visible = true

func _hide_prompt() -> void:
	if has_node("PromptLabel"):
		$PromptLabel.visible = false

func _update_progress(ratio: float) -> void:
	pass
