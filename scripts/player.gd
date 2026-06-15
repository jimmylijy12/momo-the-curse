extends CharacterBody2D

# --- constants ---
const WALK_SPEED     = 60.0
const RUN_SPEED      = 110.0
const WALK_NOISE     = 20.0
const RUN_NOISE      = 70.0
const IDLE_NOISE     = 0.0
const SCENT_INTERVAL = 0.4
const SCENT_LIFETIME = 6.0
const WALK_STEP_INTERVAL = 0.35
const RUN_STEP_INTERVAL  = 0.22

# --- state ---
const DROP_DISTANCE  : float = 22.0
const THROW_DISTANCE : float = 90.0   # approx rock landing dist
var noise_level : float = 0.0
var is_in_shadow : bool = false
var scent_timer : float = 0.0
var step_timer  : float = 0.0
var was_moving  : bool  = false
var is_in_light : bool  = false
var light_sources : Array[PointLight2D] = []

var held_torch = null
var held_rock  = null
var held_fuel = null
var last_input : Vector2 = Vector2.DOWN

# --- references ---
@onready var scent_trail = $ScentTrail
@onready var noise_area  = $NoiseEmitter
@onready var camera      = $Camera2D
@onready var sprite      = $AnimatedSprite2D
@onready var step_player = $StepPlayer
@onready var placement_indicator = $PlacementIndicator

var footstep_sound = preload("res://assets/audio/footstep1.wav")
var ScentMarker    = preload("res://scenes/player/ScentMarker.tscn")

func _ready() -> void:
	add_to_group("player")

func trigger_camera_shake(strength: float, decay: float = 8.0) -> void:
	if camera.has_method("trigger_shake"):
		camera.trigger_shake(strength, decay)

func _physics_process(delta: float) -> void:
	var input = Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up",   "ui_down")
	).normalized()

	var running = Input.is_action_pressed("shift")
	var speed   = RUN_SPEED if running else WALK_SPEED

	velocity = input * speed
	move_and_slide()

	_update_noise(input, running)
	_update_scent(delta)
	_update_footsteps(delta, input, running)
	_update_sprite(input)
	_update_light_status()
	_update_placement_indicator()

func _update_footsteps(delta: float, input: Vector2, running: bool) -> void:
	var is_moving = input != Vector2.ZERO
	if is_moving and not was_moving:
		_play_footstep()
	was_moving = is_moving
	if not is_moving:
		step_timer = 0.0
		return
	step_timer += delta
	var interval = RUN_STEP_INTERVAL if running else WALK_STEP_INTERVAL
	if step_timer >= interval:
		step_timer = 0.0
		_play_footstep()

func _play_footstep() -> void:
	step_player.stream = footstep_sound
	step_player.pitch_scale = randf_range(0.92, 1.08)
	step_player.volume_db = 0
	step_player.play()

func _update_light_status() -> void:
	is_in_light = false
	for light in light_sources:
		if light.enabled:
			var dist = global_position.distance_to(light.global_position)
			if dist < light.texture.get_size().x * light.scale.x * 0.5:
				is_in_light = true
				break

func enter_light_area() -> void:
	is_in_light = true

func exit_light_area() -> void:
	is_in_light = false

func _update_noise(input: Vector2, running: bool) -> void:
	if input == Vector2.ZERO:
		noise_level = IDLE_NOISE
	elif running:
		noise_level = RUN_NOISE
	else:
		noise_level = WALK_NOISE
	var shape = noise_area.get_node("CollisionShape2D").shape
	if shape is CircleShape2D:
		shape.radius = noise_level

func _update_scent(delta: float) -> void:
	scent_timer += delta
	if scent_timer >= SCENT_INTERVAL and velocity.length() > 1.0:
		scent_timer = 0.0
		_drop_scent()

func _drop_scent() -> void:
	var marker = ScentMarker.instantiate()
	marker.global_position = global_position
	marker.lifetime = SCENT_LIFETIME
	get_tree().current_scene.add_child(marker)

func _update_sprite(input: Vector2) -> void:
	if input != Vector2.ZERO:
		last_input = input
	if input == Vector2.ZERO:
		if abs(last_input.y) >= abs(last_input.x):
			if last_input.y >= 0:
				sprite.play("idle_down")
			else:
				sprite.play("idle_up")
		else:
			sprite.play("idle_side")
			sprite.flip_h = last_input.x < 0
	else:
		if abs(input.y) > abs(input.x):
			if input.y < 0:
				sprite.play("walk_up")
			else:
				sprite.play("walk_down")
		else:
			sprite.play("walk_side")
			sprite.flip_h = input.x < 0

func caught() -> void:
	get_tree().paused = true
	var jumpscare = preload("res://scenes/ui/Jumpscare.tscn").instantiate()
	get_tree().root.add_child(jumpscare)
	jumpscare.finished.connect(_on_jumpscare_finished)

func _on_jumpscare_finished() -> void:
	#get_tree().paused = false
	## Wait 2 seconds, then go to game over on any button press
	#await get_tree().create_timer(1.0).timeout
	## Now wait for any input
	#await _wait_for_any_input()
	#var jumpscare = get_tree().root.get_node_or_null("Jumpscare")
	#if jumpscare:
		#jumpscare.queue_free()
	#await get_tree().process_frame
	#get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")
	get_tree().paused = false
	var jumpscare = get_tree().root.get_node_or_null("Jumpscare")
	if jumpscare:
		jumpscare.queue_free()
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")

func _wait_for_any_input() -> void:
	while true:
		await get_tree().process_frame
		if Input.is_anything_pressed():
			return

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("interact"):
		if held_torch != null:
			held_torch._on_interact()
			held_torch = null
		elif held_rock != null:
			held_rock._on_interact()
			held_rock = null
		elif held_fuel != null:
			held_fuel._on_interact()  # Drop fuel
			held_fuel = null

	if Input.is_action_just_pressed("throw_rock"):
		if held_rock != null:
			held_rock.throw_rock()

func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		if get_tree().paused:
			return
		var pause_menu = preload("res://scenes/ui/PauseMenu.tscn").instantiate()
		get_tree().root.add_child(pause_menu)

func get_facing_direction() -> Vector2:
	return last_input.normalized() if last_input.length() > 0.0 else Vector2.DOWN
func _update_placement_indicator() -> void:
	if placement_indicator == null: return
	var facing : Vector2 = get_facing_direction()
	var drop_local : Vector2 = facing * DROP_DISTANCE
	if held_rock != null and not held_rock.is_flying:
		var throw_local := facing * THROW_DISTANCE
		placement_indicator.show_drop_and_throw(drop_local, throw_local)
	elif held_torch != null or held_fuel != null:
		placement_indicator.show_drop(drop_local)
	else:
		placement_indicator.hide_indicator()
