class_name Interactable
extends Area2D

signal interaction_started
signal interaction_completed
signal interaction_cancelled

@export var hold_time : float = 2.0
@export var interaction_key : String = "interact"

var is_interacting : bool = false
var hold_timer : float = 0.0
var player_in_range : bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)   # ADD
	area_exited.connect(_on_area_exited)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player"):
		player_in_range = true
		_show_prompt()
		_show_outline()
		print("Player (area) entered: ", self.name)

func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group("player"):
		player_in_range = false
		_hide_prompt()
		_cancel_interaction()
		_hide_outline()
		print("Player (area) left: ", self.name)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		player_in_range = true
		_show_prompt()
		_show_outline()
		print("Player entered interaction zone: ", self.name)  # DEBUG

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_in_range = false
		_hide_prompt()
		_cancel_interaction()
		_hide_outline()
		print("Player left interaction zone: ", self.name)  # DEBUG

func _show_outline() -> void:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			child.material = preload("res://assets/materials/outline.tres")

func _hide_outline() -> void:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			child.material = null

func _input(event: InputEvent) -> void:
	if not player_in_range:
		return
	
	if Input.is_action_just_pressed(interaction_key):
		_start_interaction()
	elif Input.is_action_just_released(interaction_key):
		_cancel_interaction()

func _process(delta: float) -> void:
	if is_interacting:
		hold_timer += delta
		_update_progress(hold_timer / hold_time)
		if hold_timer >= hold_time:
			_complete_interaction()

func _start_interaction() -> void:
	is_interacting = true
	hold_timer = 0.0
	interaction_started.emit()

func _cancel_interaction() -> void:
	if not is_interacting:
		return
	is_interacting = false
	hold_timer = 0.0
	_update_progress(0.0)
	interaction_cancelled.emit()

func _complete_interaction() -> void:
	is_interacting = false
	hold_timer = 0.0
	_update_progress(0.0)
	interaction_completed.emit()
	_on_interact()

# Override these in subclasses
func _on_interact() -> void:
	pass

func _show_prompt() -> void:
	pass

func _hide_prompt() -> void:
	pass

func _update_progress(ratio: float) -> void:
	pass
