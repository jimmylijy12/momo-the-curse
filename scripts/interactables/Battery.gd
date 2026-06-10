extends Interactable

signal collected

@onready var prompt_label = $PromptLabel
@onready var progress_bar = $ProgressBar
@onready var activate_sound = $ActivateSound

func _ready() -> void:
	super._ready()
	add_to_group("battery")
	hold_time = 2.5  # 2.5 seconds to activate battery
	interaction_key = "interact"
	
	# Connect to interactable signals
	interaction_started.connect(_on_interaction_started)
	interaction_cancelled.connect(_on_interaction_cancelled)

func _on_interaction_started() -> void:
	activate_sound.play()

func _on_interaction_cancelled() -> void:
	activate_sound.stop()

func _on_interact() -> void:
	activate_sound.stop()
	# Briefly spike the player's noise level
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.noise_level = 100.0  # loud activation noise
		await get_tree().create_timer(0.5).timeout
		# noise_level returns to normal automatically next frame
	collected.emit()
	queue_free()

func _show_prompt() -> void:
	if prompt_label:
		prompt_label.visible = true
		prompt_label.text = "Hold [E] to activate"

func _hide_prompt() -> void:
	if prompt_label:
		prompt_label.visible = false

func _update_progress(ratio: float) -> void:
	if progress_bar:
		progress_bar.value = ratio * 100
		progress_bar.visible = ratio > 0
