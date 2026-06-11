extends Node

var current_players : Array[AudioStreamPlayer] = []

func play_sound(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.finished.connect(_on_sound_finished.bind(player))
	add_child(player)
	current_players.append(player)
	player.play()

func _on_sound_finished(player: AudioStreamPlayer) -> void:
	current_players.erase(player)
	player.queue_free()
