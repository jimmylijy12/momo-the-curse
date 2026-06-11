extends Area2D

var is_open : bool = false
@onready var success_sound = $SuccessSound
@onready var door_sprite = $DoorSprite

# Preload both door textures
var closed_texture = preload("res://assets/sprites/interactables/trapdoor_closed.png")
var open_texture = preload("res://assets/sprites/interactables/trapdoor_open.png")

func _ready() -> void:
	# Start with closed door
	door_sprite.texture = closed_texture

func open_door() -> void:
	success_sound.play()
	is_open = true
	# Swap to open door sprite
	door_sprite.texture = open_texture
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" and is_open:
		GameState.current_level += 1
		if GameState.current_level > 7:
			get_tree().change_scene_to_file("res://scenes/ui/WinScreen.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/ui/LevelIntro.tscn")
