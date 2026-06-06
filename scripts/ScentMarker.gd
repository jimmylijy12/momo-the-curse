extends Area2D

var lifetime : float = 6.0
var age      : float = 0.0

func _process(delta: float) -> void:
	age += delta
	var t = age / lifetime
	modulate.a = 1.0 - t      # fade out over time
	if age >= lifetime:
		queue_free()
