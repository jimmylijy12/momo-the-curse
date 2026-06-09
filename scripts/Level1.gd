extends Node2D

@onready var hud = $HUD

var batteries_collected : int = 0
var total_batteries : int = 0

func _ready() -> void:
	# Generator spawns everything automatically in its own _ready()
	# Wait for it to finish, then connect our signals
	await get_tree().create_timer(0.1).timeout
	_connect_signals()
	_update_hud_rocks()

func _connect_signals() -> void:
	batteries_collected = 0
	total_batteries = 0
	
	for child in $Interactables.get_children():
		if child.is_in_group("battery"):
			total_batteries += 1
			child.collected.connect(_on_battery_collected.bind(child))
	
	hud.update_batteries(0, total_batteries)

func _update_hud_rocks() -> void:
	var player = get_tree().current_scene.get_node_or_null("Player")
	if player and hud.has_method("update_rocks"):
		hud.update_rocks(player.rocks)

func _on_battery_collected(battery: Node) -> void:
	batteries_collected += 1
	hud.update_batteries(batteries_collected, total_batteries)
	
	if batteries_collected >= total_batteries:
		for door in $Interactables.get_children():
			if door.has_method("open_door"):
				door.open_door()
		hud.show_status("EXIT IS OPEN — ESCAPE!")
