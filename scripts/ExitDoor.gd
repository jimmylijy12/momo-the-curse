extends Area2D

var is_open : bool = false

func open_door() -> void:
	is_open = true
	# Flash the door color to show it opened
	$ColorRect.color = Color("#e8a020")
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" and is_open:
		get_tree().change_scene_to_file("res://scenes/levels/Level1.tscn")
		# Later this will go to Level2
