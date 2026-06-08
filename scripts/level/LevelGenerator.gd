extends Node2D

const WALL = 0
const DARK_FLOOR = 1
const LIGHT_FLOOR = 2

const TILE_SIZE = 16

# Level configs — size and difficulty scale per level
# [map_w, map_h, min_rooms, max_rooms, batteries, torches, momos]
const MIN_ROOM_SIZE = 12
const MAX_ROOM_SIZE = 20

const LEVEL_CONFIGS = [
	[60,  60,  3,  4,  2, 3, 1],  # Level 1
	[65,  65,  3,  5,  3, 3, 1],  # Level 2
	[70,  70,  4,  5,  3, 4, 2],  # Level 3
	[75,  75,  4,  6,  4, 4, 2],  # Level 4
	[80,  80,  5,  6,  4, 5, 3],  # Level 5
	[85,  85,  5,  7,  5, 5, 3],  # Level 6
	[90,  90,  6,  7,  5, 6, 4],  # Level 7
]

var level_num : int = 1
var map_width  : int = 80
var map_height : int = 80

var battery_scene  = preload("res://scenes/interactables/Battery.tscn")
var torch_scene    = preload("res://scenes/interactables/Torch.tscn")
var exit_door_scene = preload("res://scenes/interactables/ExitDoor.tscn")
var momo_scene     = preload("res://scenes/monsters/Momo.tscn")

var rooms        : Array[Rect2i] = []
var map_grid     : Array = []
var floor_positions : Array[Vector2i] = []
var dark_positions  : Array[Vector2i] = []

var tilemap : TileMap

func _ready() -> void:
	tilemap = get_parent().get_node("TileMap")
	if tilemap == null:
		push_error("TileMap not found!")
		return
	generate_level(GameState.current_level)

func generate_level(lvl: int) -> void:
	level_num = clamp(lvl, 1, LEVEL_CONFIGS.size())
	var cfg = LEVEL_CONFIGS[level_num - 1]
	map_width  = cfg[0]
	map_height = cfg[1]

	rooms.clear()
	floor_positions.clear()
	dark_positions.clear()
	map_grid = []

	# Start with ALL walls
	for y in range(map_height):
		var row = []
		for x in range(map_width):
			row.append(WALL)
		map_grid.append(row)

	# Carve rooms
	var num_rooms = randi_range(cfg[2], cfg[3])
	_carve_rooms(num_rooms)

	# Connect rooms with corridors
	_carve_corridors()

	# Apply dark/light logic
	_apply_lighting()

	# Paint tilemap
	_apply_to_tilemap()

	# Spawn everything
	_spawn_entities(cfg[4], cfg[5], cfg[6])

# --- ROOM CARVING ---
func _carve_rooms(count: int) -> void:
	var attempts = 0
	while rooms.size() < count and attempts < 300:
		attempts += 1
		var w = randi_range(MIN_ROOM_SIZE, MAX_ROOM_SIZE)
		var h = randi_range(MIN_ROOM_SIZE, MAX_ROOM_SIZE)
		var x = randi_range(2, map_width  - w - 2)
		var y = randi_range(2, map_height - h - 2)
		var new_room = Rect2i(x, y, w, h)

		var overlaps = false
		for room in rooms:
			if room.grow(2).intersects(new_room):
				overlaps = true
				break

		if not overlaps:
			rooms.append(new_room)
			_carve_rect(new_room)

func _carve_rect(room: Rect2i) -> void:
	for y in range(room.position.y, room.position.y + room.size.y):
		for x in range(room.position.x, room.position.x + room.size.x):
			if y > 0 and y < map_height-1 and x > 0 and x < map_width-1:
				map_grid[y][x] = DARK_FLOOR

# --- CORRIDOR CARVING ---
func _carve_corridors() -> void:
	# Connect each room to the next with an L-shaped corridor
	for i in range(rooms.size() - 1):
		var a = rooms[i].get_center()
		var b = rooms[i + 1].get_center()
		# Horizontal then vertical
		if randf() < 0.5:
			_carve_h_corridor(a.x, b.x, a.y)
			_carve_v_corridor(a.y, b.y, b.x)
		else:
			_carve_v_corridor(a.y, b.y, a.x)
			_carve_h_corridor(a.x, b.x, b.y)

func _carve_h_corridor(x1: int, x2: int, y: int) -> void:
	var start = min(x1, x2)
	var end   = max(x1, x2)
	for x in range(start, end + 1):
		for dy in range(-4, 5):  # 9 tiles wide
			var ny = y + dy
			if ny > 0 and ny < map_height-1 and x > 0 and x < map_width-1:
				map_grid[ny][x] = DARK_FLOOR

func _carve_v_corridor(y1: int, y2: int, x: int) -> void:
	var start = min(y1, y2)
	var end   = max(y1, y2)
	for y in range(start, end + 1):
		for dx in range(-4, 5):  # 9 tiles wide
			var nx = x + dx
			if y > 0 and y < map_height-1 and nx > 0 and nx < map_width-1:
				map_grid[y][nx] = DARK_FLOOR

# --- LIGHTING ---
func _apply_lighting() -> void:
	# First room is lit — player spawn area
	# Everything else is dark
	floor_positions.clear()
	dark_positions.clear()

	for y in range(map_height):
		for x in range(map_width):
			if map_grid[y][x] == DARK_FLOOR:
				floor_positions.append(Vector2i(x, y))
				dark_positions.append(Vector2i(x, y))

	# Light up the first room only
	if rooms.size() > 0:
		var first = rooms[0]
		for y in range(first.position.y, first.position.y + first.size.y):
			for x in range(first.position.x, first.position.x + first.size.x):
				if map_grid[y][x] == DARK_FLOOR:
					map_grid[y][x] = LIGHT_FLOOR
					dark_positions.erase(Vector2i(x, y))

# --- TILEMAP ---
func _apply_to_tilemap() -> void:
	tilemap.clear()
	for y in range(map_height):
		for x in range(map_width):
			var pos = Vector2i(x, y)
			match map_grid[y][x]:
				WALL:
					tilemap.set_cell(0, pos, 0, Vector2i(0, 0))
				DARK_FLOOR:
					tilemap.set_cell(0, pos, 0, Vector2i(2, 0))
				LIGHT_FLOOR:
					tilemap.set_cell(0, pos, 0, Vector2i(1, 0))

# --- ENTITY SPAWNING ---
func _spawn_entities(battery_count: int, torch_count: int, momo_count: int) -> void:
	var interactables = get_parent().get_node("Interactables")
	var torches_node  = get_parent().get_node("Torches")
	var monsters_node = get_parent().get_node("Monsters")
	var player        = get_parent().get_node("Player")

	if player == null:
		push_error("Player not found!")
		return

	# Clear old entities
	for child in interactables.get_children():
		child.queue_free()
	for child in torches_node.get_children():
		child.queue_free()
	for child in monsters_node.get_children():
		child.queue_free()

	# Shuffle positions
	var available = floor_positions.duplicate()
	available.shuffle()

	# Player spawns in first room center
	if rooms.size() > 0:
		player.global_position = _world(rooms[0].get_center())
	else:
		player.global_position = _world(available.pop_back())

	# Exit door in last room
	var exit_pos = _world(rooms[rooms.size()-1].get_center()) if rooms.size() > 1 else _world(available.pop_back())
	var exit = exit_door_scene.instantiate()
	exit.global_position = exit_pos
	interactables.add_child(exit)

	# Batteries in dark areas
	var dark_avail = dark_positions.duplicate()
	dark_avail.shuffle()
	for i in range(min(battery_count, dark_avail.size())):
		var battery = battery_scene.instantiate()
		battery.global_position = _world(dark_avail.pop_back())
		interactables.add_child(battery)

	# Torches scattered in dark areas
	for i in range(min(torch_count, dark_avail.size())):
		var torch = torch_scene.instantiate()
		torch.global_position = _world(dark_avail.pop_back())
		torches_node.add_child(torch)

	# Momos spawn far from player — use last rooms
	for i in range(min(momo_count, rooms.size() - 1)):
		var room = rooms[rooms.size() - 1 - i]
		var momo = momo_scene.instantiate()
		momo.global_position = _world(room.get_center())
		momo.player = player
		# In LevelGenerator._spawn_entities after momo.player = player:
		match level_num:
			1, 2:
				momo.PATROL_SPEED = 35.0
				momo.CHASE_SPEED  = 55.0
				momo.SIGHT_RANGE  = 120.0
			3, 4:
				momo.PATROL_SPEED = 40.0
				momo.CHASE_SPEED  = 60.0
				momo.SIGHT_RANGE  = 140.0
				momo.can_hear = true
			5, 6:
				momo.PATROL_SPEED = 45.0
				momo.CHASE_SPEED  = 65.0
				momo.SIGHT_RANGE  = 160.0
				momo.can_hear = true
			7:
				momo.PATROL_SPEED = 50.0
				momo.CHASE_SPEED  = 75.0
				momo.SIGHT_RANGE  = 200.0
				momo.can_hear = true
		momo.map_bounds = Vector2(map_width * TILE_SIZE, map_height * TILE_SIZE)
		monsters_node.add_child(momo)


func _world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
