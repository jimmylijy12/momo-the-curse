extends Interactable

var is_carried : bool = false
var player : Node2D = null

@onready var pickup_sound = $PickupSound
@onready var drop_sound = $DropSound

func _ready() -> void:
	super._ready()
	hold_time = 0.01
	interaction_key = "interact"
	add_to_group("fuel")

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
	player.held_fuel = self
	
	get_parent().remove_child(self)
	player.add_child(self)
	position = Vector2(10, -6)
	$CollisionShape2D.disabled = true
	
	if has_node("PromptLabel"):
		$PromptLabel.queue_free()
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
	
	# ADD: Force check if dropped on generator immediately
	call_deferred("_check_generator_overlap")
	
	# Re-add prompt
	var new_prompt = Label.new()
	new_prompt.name = "PromptLabel"
	new_prompt.text = "Press [E] to pick up"
	new_prompt.visible = false
	new_prompt.position = Vector2(-20, -20)
	var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
	new_prompt.add_theme_font_override("font", font)
	new_prompt.add_theme_font_size_override("font_size", 6)
	add_child(new_prompt)
	
	player = null

func _check_generator_overlap() -> void:
	# Check if overlapping with generator right after drop
	for area in get_overlapping_areas():
		if area.is_in_group("generator"):
			area._on_area_entered(self)
			return

func _show_prompt() -> void:
	if is_carried: return
	if has_node("PromptLabel"):
		$PromptLabel.visible = true
		$PromptLabel.text = "Press [E] to pick up"

func _hide_prompt() -> void:
	if has_node("PromptLabel"):
		$PromptLabel.visible = false

func _show_outline() -> void:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			child.material = preload("res://assets/materials/outline.tres")

func _hide_outline() -> void:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			child.material = null
