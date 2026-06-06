extends Area2D

var is_open : bool = false

func open_door() -> void:
	is_open = true
	# Flash the door color to show it opened
	$ColorRect.color = Color("#e8a020")
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" and is_open:
		GameState.current_level += 1
		if GameState.current_level > 7:
			get_tree().change_scene_to_file("res://scenes/ui/WinScreen.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/ui/LevelIntro.tscn")
