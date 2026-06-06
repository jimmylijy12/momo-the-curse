extends CanvasLayer

signal finished

@onready var color_rect = $Control/ColorRect
@onready var face       = $Control/TextureRect
@onready var screech_sound = $Control/AudioStreamPlayer

var timer : float = 0.0
var phase : int = 0

const PHASE_TIMES = [0.1, 0.8, 0.5]

var jumpscare_images = [
	preload("res://assets/sprites/jumpscare1.jpg"),
	#preload("res://assets/sprites/jumpscare2.jpg"),
	preload("res://assets/sprites/jumpscare3.jpg"),
]

func _ready() -> void:
	color_rect.color = Color("#0d0d0d")
	face.visible = false
	# Pick a random image each time
	face.texture = jumpscare_images[randi() % jumpscare_images.size()]
	if screech_sound:
		screech_sound.play()  # plays immediately on jumpscare load
	# Force full screen size and position
	var screen = get_viewport().get_visible_rect()
	color_rect.position = Vector2.ZERO
	color_rect.size = screen.size
	face.position = Vector2.ZERO
	face.size = screen.size
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _process(delta: float) -> void:
	timer += delta
	match phase:
		0:
			if timer >= PHASE_TIMES[0]:
				timer = 0.0
				phase = 1
				face.visible = true
				_start_shake()
		1:
			_do_shake()
			if timer >= PHASE_TIMES[1]:
				timer = 0.0
				phase = 2
		2:
			if timer >= PHASE_TIMES[2]:
				phase = 3
				finished.emit()

var shake_timer : float = 0.0

func _start_shake() -> void:
	shake_timer = 0.0

func _do_shake() -> void:
	shake_timer += 0.1
	var screen = get_viewport().get_visible_rect()
	var center = screen.size / 2
	face.position = Vector2(
		center.x - face.size.x / 2 + randf_range(-6, 6),
		center.y - face.size.y / 2 + randf_range(-6, 6)
	)
