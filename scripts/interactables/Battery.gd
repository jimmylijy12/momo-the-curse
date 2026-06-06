extends Interactable

signal collected

@onready var prompt_label = $PromptLabel
@onready var progress_bar = $ProgressBar

func _ready() -> void:
	super._ready()
	add_to_group("battery")
	hold_time = 2.5  # 2.5 seconds to activate battery
	interaction_key = "interact"

func _on_interact() -> void:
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
