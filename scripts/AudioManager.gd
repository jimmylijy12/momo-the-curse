extends Node

# Sound effects
var current_players : Array[AudioStreamPlayer] = []

# Music
var music_player : AudioStreamPlayer = null

func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	add_child(music_player)

func play_music(stream: AudioStream) -> void:
	if music_player.playing:
		return
	music_player.stream = stream
	music_player.play()

func stop_music() -> void:
	music_player.stop()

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
