extends Interactable

@onready var light = $PointLight2D
@onready var sprite = $AnimatedSprite2D

var is_carried : bool = false
var player : Node2D = null

func _ready() -> void:
	super._ready()
	hold_time = 0.0  # Almost instant
	interaction_key = "interact"
	light.enabled = true
	sprite.play("lit")

func _on_interact() -> void:
	print("Torch interact, carried: ", is_carried)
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
		$PromptLabel.queue_free()
	if has_node("ProgressBar"):
		$ProgressBar.queue_free()

	$CollisionShape2D.disabled = true

func _drop() -> void:
	$DropSound.play()
	is_carried = false

	var level = get_tree().current_scene
	var facing   : Vector2 = player.get_facing_direction()
	var drop_pos : Vector2 = player.global_position + facing * 22.0
	player.remove_child(self)
	level.add_child(self)

	#global_position = player.global_position + Vector2(20, 0)
	global_position = drop_pos
	$CollisionShape2D.disabled = false

	# Re-add prompt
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

func _physics_process(delta: float) -> void:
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
