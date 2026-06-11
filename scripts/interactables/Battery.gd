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
	AudioManager.play_sound(preload("res://assets/audio/success.wav"))
	
	# Alert nearby Momos to investigate battery location
	_alert_momos()
	
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.noise_level = 100.0
		await get_tree().create_timer(0.5).timeout
	
	collected.emit()
	queue_free()

func _alert_momos() -> void:
	const BATTERY_SOUND_RANGE = 500.0  # Adjust this to whatever range you want
	
	for momo in get_tree().get_nodes_in_group("momo"):
		var dist = global_position.distance_to(momo.global_position)
		if dist <= BATTERY_SOUND_RANGE:
			momo.investigate(global_position)
			print("Battery alerted Momo at distance: ", dist)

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
