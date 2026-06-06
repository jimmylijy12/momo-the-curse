extends CharacterBody2D

# --- constants ---
const WALK_SPEED    = 60.0
const RUN_SPEED     = 110.0
const WALK_NOISE    = 20.0
const RUN_NOISE     = 70.0
const IDLE_NOISE    = 0.0
const SCENT_INTERVAL = 0.4   # seconds between scent drops
const SCENT_LIFETIME = 6.0   # seconds before a scent node fades

# --- state ---
var noise_level    : float = 0.0
var is_in_shadow   : bool  = false
var scent_timer    : float = 0.0

# Add to existing variables
var is_in_light : bool = false
var light_sources : Array[PointLight2D] = []

# --- references ---
@onready var scent_trail  = $ScentTrail
@onready var noise_area   = $NoiseEmitter
@onready var camera = $Camera2D
@onready var sprite = $AnimatedSprite2D

var last_input : Vector2 = Vector2.DOWN
var held_torch = null

func _ready() -> void:
	add_to_group("player")

func trigger_camera_shake(strength: float, decay: float = 8.0) -> void:
	if camera.has_method("trigger_shake"):
		camera.trigger_shake(strength, decay)

# preload the scent marker scene (we'll create this next)
var ScentMarker = preload("res://scenes/player/ScentMarker.tscn")

func _physics_process(delta: float) -> void:
	var input = Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up",   "ui_down")
	).normalized()

	var running = Input.is_action_pressed("shift")  # spacebar = run
	var speed   = RUN_SPEED if running else WALK_SPEED

	velocity = input * speed
	move_and_slide()

	_update_noise(input, running)
	_update_scent(delta)
	_update_sprite(input)
	_update_light_status()

func _update_light_status() -> void:
	# Check if near any lit torch or in any light area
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

	# resize the noise detection area to match noise level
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
		# Play correct idle based on last direction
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
	# Freeze the game briefly
	get_tree().paused = true
	var jumpscare = preload("res://scenes/ui/Jumpscare.tscn").instantiate()
	get_tree().root.add_child(jumpscare)
	jumpscare.finished.connect(_on_jumpscare_finished)
	get_tree().paused = false

func _on_jumpscare_finished() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")

#func _input(event: InputEvent) -> void:
	#if Input.is_action_just_pressed("interact"):
		#if held_torch != null:
			#held_torch._drop()
			#held_torch = null

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("interact"):
		if held_torch != null:
			held_torch._on_interact()  # This will call _drop()
			held_torch = null
