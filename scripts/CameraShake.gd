extends Camera2D

var shake_strength : float = 0.0
var shake_decay    : float = 5.0

func _process(delta: float) -> void:
	if shake_strength > 0:
		offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)
		shake_strength = max(0.0, shake_strength - shake_decay * delta)
	else:
		offset = Vector2.ZERO

func trigger_shake(strength: float, decay: float = 5.0) -> void:
	shake_strength = strength
	shake_decay = decay
