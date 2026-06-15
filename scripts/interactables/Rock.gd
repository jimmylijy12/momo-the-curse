extends Interactable

var is_carried : bool = false
var player_ref : Node2D = null
var direction  : Vector2 = Vector2.ZERO
var is_flying  : bool = false
var fly_speed  : float = 300.0
var fly_timer  : float = 0.0
const FLY_DURATION : float = 0.5
const NOISE_RADIUS : float = 180.0
var been_picked_up : bool = false

func _ready() -> void:
	super._ready()
	hold_time = 0.0
	interaction_key = "interact"

func _on_interact() -> void:
	if is_flying:
		return
	if is_carried:
		_put_down()
	else:
		_pick_up()

func _pick_up() -> void:
	been_picked_up = true
	var p = get_tree().current_scene.get_node("Player")
	if p.held_rock != null or p.held_torch != null or p.held_fuel != null:
		return
	$PickupSound.play()
	is_carried = true
	player_ref = get_tree().current_scene.get_node("Player")
	player_ref.held_rock = self

	get_parent().remove_child(self)
	player_ref.add_child(self)
	position = Vector2(12, -8)
	$CollisionShape2D.disabled = true

	if has_node("PromptLabel"):
		$PromptLabel.visible = false

func throw_rock() -> void:
	$ThrowSound.play()
	if not is_carried or is_flying:
		return

	is_carried = false
	is_flying  = true
	fly_timer  = 0.0

	# Detach from player and add to level
	var level = get_tree().current_scene
	direction = player_ref.get_facing_direction()
	player_ref.remove_child(self)
	level.add_child(self)
	global_position = player_ref.global_position

	# Throw in direction player is facing
	#direction = player_ref.last_input if player_ref.last_input.length() > 0 else Vector2.DOWN
	player_ref.held_rock = null
	player_ref = null

	$CollisionShape2D.disabled = false

func _physics_process(delta: float) -> void:
	if not is_flying:
		return
	fly_timer += delta
	position += direction * fly_speed * delta
	fly_speed = max(0.0, fly_speed - 500.0 * delta)

	if fly_timer >= FLY_DURATION or fly_speed <= 0.0:
		_land()

func _land() -> void:
	$CrackSound.play()
	is_flying = false
	fly_speed = 300.0

	for momo in get_tree().get_nodes_in_group("momo"):
		var dist = global_position.distance_to(momo.global_position)
		if dist <= NOISE_RADIUS:
			momo.investigate(global_position)
			print("Momo alerted by rock!")

	# Re-enable interaction so it can be picked up again
	$CollisionShape2D.disabled = false
	if has_node("PromptLabel"):
		$PromptLabel.visible = false

func _show_prompt() -> void:
	if been_picked_up:
		return
	if is_carried or is_flying:
		return
	if has_node("PromptLabel"):
		$PromptLabel.visible = true
		$PromptLabel.text = "Press [E] to pick up
		[F] or SPACE to throw"

func _hide_prompt() -> void:
	if has_node("PromptLabel"):
		$PromptLabel.visible = false

func _update_progress(ratio: float) -> void:
	pass

func _put_down() -> void:
	$DropSound.play()
	is_carried = false

	var level = get_tree().current_scene
	var facing   : Vector2 = player_ref.get_facing_direction()
	var drop_pos : Vector2 = player_ref.global_position + facing * 22.0
	player_ref.remove_child(self)
	level.add_child(self)

	#global_position = player_ref.global_position + Vector2(20, 0)
	global_position = drop_pos
	player_ref.held_rock = null
	player_ref = null

	$CollisionShape2D.disabled = false

	# Re-add prompt
	if not has_node("PromptLabel"):
		var new_prompt = Label.new()
		new_prompt.name = "PromptLabel"
		new_prompt.text = "Press [E] to pick up"
		new_prompt.visible = false
		new_prompt.position = Vector2(-30, -22)
		var font = load("res://assets/fonts/VCR_OSD_MONO_1.001.ttf")
		new_prompt.add_theme_font_override("font", font)
		new_prompt.add_theme_font_size_override("font_size", 6)
		add_child(new_prompt)
