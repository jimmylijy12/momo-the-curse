extends CanvasLayer

@onready var battery_label  = $Control/BatteryLabel
@onready var status_label   = $Control/StatusLabel
@onready var eye_icon       = $Control/DetectionIcons/EyeIcon
@onready var speaker_icon   = $Control/DetectionIcons/SpeakerIcon
@onready var investigate_icon = $Control/DetectionIcons/InvestigateIcon

var momo : Node = null
var player : Node = null

func _ready() -> void:
	# Grab references once the scene is ready
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	var momos = get_tree().get_nodes_in_group("momo")
	if momos.size() > 0:
		momo = momos[0]

func _process(_delta: float) -> void:
	if momo == null or player == null:
		return

	# Check if ANY momo is chasing
	var any_chasing     : bool = false
	var any_investigating : bool = false
	for momo in get_tree().get_nodes_in_group("momo"):
		if momo.state == momo.State.CHASE:
			any_chasing = true
		if momo.state == momo.State.INVESTIGATE:
			any_investigating = true

	eye_icon.frame         = 1 if any_chasing else 0

	# Speaker icon — active (white) when player is making noise
	if player.noise_level >= 20.0:
		speaker_icon.frame = 3  # bottom-right = white speaker
	else:
		speaker_icon.frame = 2  # bottom-left  = grey speaker
	
	# Investigate — white when investigating
	investigate_icon.frame = 1 if momo.state == momo.State.INVESTIGATE else 0
	
	# Fuel status
	#var generator = get_tree().current_scene.get_node_or_null("Interactables/Generator")
	#if generator:
		#status_label.text = "FUEL: " + str(generator.fuel_count) + "/" + str(generator.fuel_needed)

func update_batteries(current: int, total: int) -> void:
	battery_label.text = "BATTERIES: " + str(current) + " / " + str(total)

func show_status(message: String) -> void:
	status_label.text = message
