extends CanvasLayer

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("ui_accept"):
		var level_path = "res://scenes/levels/Level" + str(GameState.current_level) + ".tscn"
		get_tree().change_scene_to_file(level_path)
