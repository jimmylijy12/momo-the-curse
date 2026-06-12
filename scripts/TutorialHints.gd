extends CanvasLayer

@onready var move_hints    = $Control/MoveHints
@onready var interact_hint = $Control/InteractHint

var move_shown     : bool  = false
var move_dismissed : bool  = false
var fade_timer     : float = 0.0
var fading         : bool  = false

const FADE_DURATION : float = 1.5

func _ready() -> void:
	# Only show on level 1
	if GameState.current_level != 1:
		queue_free()
		return
	
	interact_hint.visible = false
	move_hints.modulate.a = 1.0

func _process(delta: float) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return

	# Fade out move hints once player moves
	if not move_dismissed:
		var input = Vector2(
			Input.get_axis("ui_left", "ui_right"),
			Input.get_axis("ui_up", "ui_down")
		)
		if input.length() > 0.1:
			fading = true
			move_dismissed = true

	if fading:
		fade_timer += delta
		move_hints.modulate.a = 1.0 - (fade_timer / FADE_DURATION)
		if fade_timer >= FADE_DURATION:
			move_hints.visible = false
			fading = false

	# Show interact hint when near an interactable
	var near = _get_nearest_interactable(player)
	if near != null and move_dismissed:
		interact_hint.visible = true
		# Position hint above the interactable in screen space
		var cam = player.get_node("Camera2D")
		var screen_pos = player.get_viewport().get_canvas_transform() * near.global_position
		interact_hint.global_position = screen_pos + Vector2(-30, -40)
	else:
		interact_hint.visible = false

func _get_nearest_interactable(player: Node) -> Node:
	var best     : Node  = null
	var best_dist: float = 40.0  # only show within 40px
	for node in get_tree().get_nodes_in_group("interactable"):
		var d = player.global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = node
	return best
