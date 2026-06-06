extends Node2D

const WALL = 0
const DARK_FLOOR = 1
const LIGHT_FLOOR = 2

const MAP_WIDTH = 50
const MAP_HEIGHT = 50
const TILE_SIZE = 16

const MIN_ROOM_SIZE = 6
const MAX_ROOM_SIZE = 14
const MIN_ROOMS = 4
const MAX_ROOMS = 6

var level_num : int = 1

var battery_scene = preload("res://scenes/interactables/Battery.tscn")
var torch_scene = preload("res://scenes/interactables/Torch.tscn")
var exit_door_scene = preload("res://scenes/interactables/ExitDoor.tscn")
var momo_scene = preload("res://scenes/monsters/Momo.tscn")

var rooms : Array[Rect2i] = []
var map_grid : Array[Array] = []
var tilemap : TileMap
var open_positions : Array[Vector2i] = []

func _ready() -> void:
	tilemap = get_parent().get_node("TileMap")
	if tilemap == null:
		push_error("TileMap not found!")
		return
	generate_level(1)

func generate_level(lvl: int) -> void:
	level_num = lvl
	rooms.clear()
	map_grid = []
	open_positions.clear()
	
	# Start with all light floor
	for y in range(MAP_HEIGHT):
		var row = []
		for x in range(MAP_WIDTH):
			if x == 0 or x == MAP_WIDTH - 1 or y == 0 or y == MAP_HEIGHT - 1:
				row.append(WALL)
			else:
				row.append(LIGHT_FLOOR)
				open_positions.append(Vector2i(x, y))
		map_grid.append(row)
	
	var num_rooms = min(MIN_ROOMS + lvl - 1, MAX_ROOMS)
	_place_rooms(num_rooms)
	
	# NO CORRIDORS - rooms are standalone open alcoves
	
	_apply_to_tilemap()
	_spawn_entities()

func _place_rooms(count: int) -> void:
	var attempts = 0
	var placed = 0
	
	while placed < count and attempts < 200:
		attempts += 1
		var w = randi_range(MIN_ROOM_SIZE, MAX_ROOM_SIZE)
		var h = randi_range(MIN_ROOM_SIZE, MAX_ROOM_SIZE)
		
		# Scatter around edges, not center
		var x: int
		var y: int
		if randf() < 0.5:
			# Horizontal spread (left or right side)
			x = randi_range(3, MAP_WIDTH - w - 3)
			y = randi_range(3, MAP_HEIGHT - h - 3)
		else:
			# Vertical spread (top or bottom)
			x = randi_range(3, MAP_WIDTH - w - 3)
			y = randi_range(3, MAP_HEIGHT - h - 3)
		
		var new_room = Rect2i(x, y, w, h)
		
		# Check overlap with padding
		var overlaps = false
		for room in rooms:
			var expanded = room.grow(4)
			if expanded.intersects(new_room):
				overlaps = true
				break
		
		if not overlaps:
			rooms.append(new_room)
			placed += 1
			
			# Pick open side: 0=top, 1=right, 2=bottom, 3=left
			var open_side = randi_range(0, 3)
			
			for ry in range(y, y + h):
				for rx in range(x, x + w):
					var is_border = (rx == x or rx == x + w - 1 or ry == y or ry == y + h - 1)
					
					if is_border:
						var skip = false
						match open_side:
							0: skip = (ry == y)
							1: skip = (rx == x + w - 1)
							2: skip = (ry == y + h - 1)
							3: skip = (rx == x)
						
						if not skip:
							map_grid[ry][rx] = WALL
							open_positions.erase(Vector2i(rx, ry))
						else:
							map_grid[ry][rx] = DARK_FLOOR
							open_positions.append(Vector2i(rx, ry))
					else:
						map_grid[ry][rx] = DARK_FLOOR
						open_positions.append(Vector2i(rx, ry))

func _apply_to_tilemap() -> void:
	tilemap.clear()
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var pos = Vector2i(x, y)
			match map_grid[y][x]:
				WALL:
					tilemap.set_cell(0, pos, 0, Vector2i(0, 0))
				DARK_FLOOR:
					tilemap.set_cell(0, pos, 0, Vector2i(2, 0))
				LIGHT_FLOOR:
					tilemap.set_cell(0, pos, 0, Vector2i(1, 0))

func _spawn_entities() -> void:
	var interactables = get_parent().get_node("Interactables")
	var torches_node = get_parent().get_node("Torches")
	var monsters_node = get_parent().get_node("Monsters")
	
	var player = get_parent().get_node("Player")
	if player == null:
		push_error("Player not found!")
		return
	
	# Move player to random open position (light floor)
	var available = open_positions.duplicate()
	available.shuffle()
	var player_pos = _get_world_pos(available.pop_back())
	player.global_position = player_pos
	
	# Spawn exit far from player
	var exit_pos = _get_world_pos(available[available.size() - 1])
	available.remove_at(available.size() - 1)
	var exit = exit_door_scene.instantiate()
	exit.global_position = exit_pos
	interactables.add_child(exit)
	
	# Spawn batteries in dark rooms
	var batteries_needed = 2 + level_num
	for i in range(min(batteries_needed, available.size())):
		var pos = _get_world_pos(available.pop_back())
		var battery = battery_scene.instantiate()
		battery.global_position = pos
		interactables.add_child(battery)
	
	# Spawn torches in dark rooms
	var torch_count = 3 + level_num
	for i in range(min(torch_count, available.size())):
		var pos = _get_world_pos(available.pop_back())
		var torch = torch_scene.instantiate()
		torch.global_position = pos
		torches_node.add_child(torch)
	
	# Spawn Momos
	var num_momos = 1 + (level_num - 1)
	for i in range(min(num_momos, available.size())):
		var pos = _get_world_pos(available.pop_back())
		var momo = momo_scene.instantiate()
		momo.global_position = pos
		momo.player = player
		monsters_node.add_child(momo)

func _get_world_pos(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
