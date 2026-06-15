extends Node2D

# --- Tile types in map_grid ---
const EMPTY = 0   # unreachable void
const WALL  = 1   # wall border
const FLOOR = 2   # walkable floor

# --- Atlas coordinates ---
# Floor variants
const FLOOR_TILES = [
	Vector2i(0, 0),
	Vector2i(0, 1),
	Vector2i(1, 0),
	Vector2i(1, 1),
]

# Wall tiles based on neighbor context
const WALL_TOP         = Vector2i(3, 0)
const WALL_BOTTOM      = Vector2i(3, 2)
const WALL_LEFT        = Vector2i(2, 1)
const WALL_RIGHT       = Vector2i(4, 1)
const WALL_CORNER_TL = Vector2i(3, 1)
const WALL_CORNER_TR = Vector2i(3, 1)
const WALL_CORNER_BL = Vector2i(3, 1)
const WALL_CORNER_BR = Vector2i(3, 1)
const WALL_DEFAULT     = Vector2i(3, 1) # solid wall with no floor neighbor

# Empty void space
const EMPTY_TILE = Vector2i(7, 5)

# Decoration tiles
const ROCK_TILES = [
	Vector2i(0, 5),
	Vector2i(1, 5),
]
const MOSS_TILES = [
	Vector2i(0, 6),
	Vector2i(1, 6),
	Vector2i(0, 7),
	Vector2i(1, 7),
	Vector2i(2, 7),
	Vector2i(3, 7),
	Vector2i(4, 7),
	Vector2i(5, 7),
]

const TILE_SIZE = 32
# [map_w, map_h, min_rooms, max_rooms, batteries, torches, momos] rocks

const MIN_ROOM_SIZE = 6
const MAX_ROOM_SIZE = 12

# [map_w, map_h, min_rooms, max_rooms, batteries, torches, momos, rocks, fuel_count, has_generator]
const LEVEL_CONFIGS = [
	[35, 35, 4, 5, 2, 5, 1, 4, 0, false],   # Level 1
	[38, 38, 4, 6, 3, 5, 1, 5, 0, false],   # Level 2 — sound detection starts
	[41, 41, 5, 6, 3, 6, 2, 5, 1, true],   # Level 3
	[44, 44, 5, 7, 4, 6, 2, 6, 3, true],    # Level 4 — fuel objective starts
	[47, 47, 6, 7, 4, 6, 3, 6, 3, true],    # Level 5
	[50, 50, 6, 8, 5, 7, 3, 7, 5, true],    # Level 6
	[53, 53, 7, 8, 5, 7, 4, 7, 6, true],    # Level 7
]


var fuel_scene = preload("res://scenes/interactables/Fuel.tscn")
var generator_scene = preload("res://scenes/interactables/Generator.tscn")

var level_num  : int = 1
var map_width  : int = 40
var map_height : int = 40

var battery_scene   = preload("res://scenes/interactables/Battery.tscn")
var torch_scene     = preload("res://scenes/interactables/Torch.tscn")
var exit_door_scene = preload("res://scenes/interactables/ExitDoor.tscn")
var momo_scene      = preload("res://scenes/monsters/Momo.tscn")
var rock_scene = preload("res://scenes/interactables/Rock.tscn")

var rooms           : Array[Rect2i] = []
var map_grid        : Array         = []
var floor_positions : Array[Vector2i] = []

var tilemap : TileMap


func _ready() -> void:
	tilemap = get_parent().get_node("TileMap")
	if tilemap == null:
		push_error("TileMap not found!")
		return
	generate_level(GameState.current_level)

func generate_level(lvl: int) -> void:
	level_num = clamp(lvl, 1, LEVEL_CONFIGS.size())
	var cfg    = LEVEL_CONFIGS[level_num - 1]
	map_width  = cfg[0]
	map_height = cfg[1]

	rooms.clear()
	floor_positions.clear()
	map_grid = []

	# Fill everything with EMPTY
	for y in range(map_height):
		var row = []
		for x in range(map_width):
			row.append(EMPTY)
		map_grid.append(row)

	# Carve rooms
	_carve_rooms(randi_range(cfg[2], cfg[3]))

	# Connect rooms with corridors
	_carve_corridors()

	# Mark wall border tiles around floor
	_mark_walls()

	# Collect floor positions
	_collect_floor_positions()

	# Paint tilemap
	_apply_to_tilemap()

	# Place decorations on layer 1
	_place_decorations()

	# Spawn entities
	_spawn_entities(cfg[4], cfg[5], cfg[6], cfg[7], cfg[8], cfg[9])
	print("Rooms placed: ", rooms.size())
	print("Floor tiles: ", floor_positions.size())

# --- ROOM CARVING ---
func _carve_rooms(count: int) -> void:
	var attempts = 0
	var grow_amount = max(3, map_width / 10)  # scales with map size
	
	while rooms.size() < count and attempts < 500:
		attempts += 1
		var w = randi_range(MIN_ROOM_SIZE, MAX_ROOM_SIZE)
		var h = randi_range(MIN_ROOM_SIZE, MAX_ROOM_SIZE)
		var x = randi_range(3, map_width  - w - 3)
		var y = randi_range(3, map_height - h - 3)
		var new_room = Rect2i(x, y, w, h)
		var new_center = new_room.get_center()

		var overlaps = false
		for room in rooms:
			if room.grow(grow_amount).intersects(new_room):
				overlaps = true
				break
			if new_center.distance_to(room.get_center()) < MIN_ROOM_SIZE * 1.5:
				overlaps = true
				break

		if not overlaps:
			rooms.append(new_room)
			_carve_rect(new_room)

func _carve_rect(room: Rect2i) -> void:
	for y in range(room.position.y, room.position.y + room.size.y):
		for x in range(room.position.x, room.position.x + room.size.x):
			if _in_bounds(x, y):
				map_grid[y][x] = FLOOR

# --- CORRIDOR CARVING ---
func _carve_corridors() -> void:
	for i in range(rooms.size() - 1):
		var a = rooms[i].get_center()
		var b = rooms[i + 1].get_center()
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
		for dy in range(-2, 3):  # 5 tiles wide instead of 9
			var ny = y + dy
			if _in_bounds(x, ny):
				map_grid[ny][x] = FLOOR

func _carve_v_corridor(y1: int, y2: int, x: int) -> void:
	var start = min(y1, y2)
	var end   = max(y1, y2)
	for y in range(start, end + 1):
		for dx in range(-2, 3):  # 5 tiles wide instead of 9
			var nx = x + dx
			if _in_bounds(nx, y):
				map_grid[y][nx] = FLOOR

# --- WALL MARKING ---
# Any EMPTY tile adjacent to a FLOOR tile becomes a WALL
func _mark_walls() -> void:
	var to_wall : Array[Vector2i] = []
	for y in range(map_height):
		for x in range(map_width):
			if map_grid[y][x] == EMPTY:
				if _has_floor_neighbor(x, y):
					to_wall.append(Vector2i(x, y))
	for pos in to_wall:
		map_grid[pos.y][pos.x] = WALL

# --- FLOOR POSITIONS ---
func _collect_floor_positions() -> void:
	floor_positions.clear()
	for y in range(map_height):
		for x in range(map_width):
			if map_grid[y][x] == FLOOR:
				floor_positions.append(Vector2i(x, y))

# --- TILEMAP PAINTING ---
func _apply_to_tilemap() -> void:
	tilemap.clear()
	for y in range(map_height):
		for x in range(map_width):
			var pos = Vector2i(x, y)
			match map_grid[y][x]:
				EMPTY:
					tilemap.set_cell(0, pos, 0, EMPTY_TILE)
				FLOOR:
					tilemap.set_cell(0, pos, 0, _get_floor_tile())
				WALL:
					tilemap.set_cell(0, pos, 0, _get_wall_tile(x, y))

#func _apply_to_tilemap() -> void:
	#tilemap.clear()
	#for y in range(map_height):
		#for x in range(map_width):
			#var pos = Vector2i(x, y)
			#match map_grid[y][x]:
				#EMPTY:
					#pass  # Don't set anything — leave as void/black
				#FLOOR:
					#tilemap.set_cell(0, pos, 0, _get_floor_tile())
				#WALL:
					#tilemap.set_cell(0, pos, 0, _get_wall_tile(x, y))
				

func _get_floor_tile() -> Vector2i:
	# Weighted — mostly plain tiles, occasionally decorated
	var roll = randf()
	if roll < 0.7:
		return FLOOR_TILES[0]  # most common
	elif roll < 0.85:
		return FLOOR_TILES[1]
	elif roll < 0.95:
		return FLOOR_TILES[2]
	else:
		return FLOOR_TILES[3]

func _get_wall_tile(x: int, y: int) -> Vector2i:
	var floor_above = _is_floor(x,   y-1)
	var floor_below = _is_floor(x,   y+1)
	var floor_left  = _is_floor(x-1, y)
	var floor_right = _is_floor(x+1, y)

	# Corners — only when two perpendicular sides have floor
	if floor_below and floor_right and not floor_above and not floor_left:
		return WALL_CORNER_TL
	if floor_below and floor_left and not floor_above and not floor_right:
		return WALL_CORNER_TR
	if floor_above and floor_right and not floor_below and not floor_left:
		return WALL_CORNER_BL
	if floor_above and floor_left and not floor_below and not floor_right:
		return WALL_CORNER_BR

	# Straight walls — only one side has floor
	if floor_below and not floor_left and not floor_right:
		return WALL_TOP
	if floor_above and not floor_left and not floor_right:
		return WALL_BOTTOM
	if floor_right and not floor_above and not floor_below:
		return WALL_LEFT
	if floor_left and not floor_above and not floor_below:
		return WALL_RIGHT

	# Fallback for complex intersections
	if floor_below: return WALL_TOP
	if floor_above: return WALL_BOTTOM
	if floor_right: return WALL_LEFT
	if floor_left:  return WALL_RIGHT

	return WALL_DEFAULT

# --- DECORATIONS (layer 1) ---
func _place_decorations() -> void:
	var count = 0
	for pos in floor_positions:
		var roll = randf()
		if roll < 0.04:
			tilemap.set_cell(1, pos, 0, ROCK_TILES[randi() % ROCK_TILES.size()])
			count += 1
		elif roll < 0.09:
			tilemap.set_cell(1, pos, 0, MOSS_TILES[randi() % MOSS_TILES.size()])
			count += 1
	print("Decorations placed: ", count)

# --- ENTITY SPAWNING ---
func _spawn_entities(battery_count: int, torch_count: int, momo_count: int, rock_count: int,
fuel_count: int, has_generator: bool) -> void:
	var interactables = get_parent().get_node("Interactables")
	var torches_node  = get_parent().get_node("Torches")
	var monsters_node = get_parent().get_node("Monsters")
	var player        = get_parent().get_node("Player")

	if player == null:
		push_error("Player not found!")
		return

	# Clear old entities
	for child in interactables.get_children(): child.queue_free()
	for child in torches_node.get_children():  child.queue_free()
	for child in monsters_node.get_children(): child.queue_free()

	var available = floor_positions.duplicate()
	available.shuffle()

	# Player in first room center
	if rooms.size() > 0:
		player.global_position = _world(rooms[0].get_center())
	else:
		player.global_position = _world(available.pop_back())

	# Exit in last room center
	var exit = exit_door_scene.instantiate()
	var exit_pos = _world(rooms[rooms.size()-1].get_center()) \
		if rooms.size() > 1 else _world(available.pop_back())
	exit.global_position = exit_pos
	interactables.add_child(exit)
	
	# REMOVE positions near exit from available pool
	var exit_grid = Vector2i(int(exit_pos.x / TILE_SIZE), int(exit_pos.y / TILE_SIZE))
	var to_remove : Array[Vector2i] = []
	for pos in available:
		if pos.distance_to(exit_grid) < 5:  # 5 tiles minimum distance
			to_remove.append(pos)
	for pos in to_remove:
		available.erase(pos)

	# Batteries
	for i in range(min(battery_count, available.size())):
		var battery = battery_scene.instantiate()
		battery.global_position = _world(available.pop_back())
		interactables.add_child(battery)

	# Torches
	for i in range(min(torch_count, available.size())):
		var torch = torch_scene.instantiate()
		torch.global_position = _world(available.pop_back())
		torches_node.add_child(torch)
	
	# Rocks — NEW
	for i in range(min(rock_count, available.size())):
		var rock = rock_scene.instantiate()
		rock.global_position = _world(available.pop_back())
		interactables.add_child(rock)
	
	# Spawn fuel canisters
	for i in range(min(fuel_count, available.size())):
		var fuel = fuel_scene.instantiate()
		fuel.global_position = _world(available.pop_back())
		interactables.add_child(fuel)
	
	# Spawn generator in a room far from player
	#if has_generator:
		#var generator = generator_scene.instantiate()
		## Place in last room or far from player
		#var gen_pos = _world(rooms[rooms.size() - 1].get_center()) if rooms.size() > 1 else _world(available.pop_back())
		#generator.global_position = gen_pos
		#interactables.add_child(generator)
		## Connect fuel delivered signal
		#generator.fuel_delivered.connect(_on_generator_fueled)
	
	# Spawn generator far from exit
	if has_generator:
		var generator = generator_scene.instantiate()
		# Find position farthest from exit
		var best_pos = available[0]
		var best_dist = 0.0
		for pos in available:
			var dist = pos.distance_to(exit_grid)
			if dist > best_dist:
				best_dist = dist
				best_pos = pos
		
		generator.global_position = _world(best_pos)
		available.erase(best_pos)
		interactables.add_child(generator)
		generator.fuel_delivered.connect(_on_generator_fueled)

	# Momos — spawn in rooms far from player
	# Momos — spawn only on floor tiles, far from player
	var momo_spawned = 0
	var momo_attempts = 0
	while momo_spawned < momo_count and momo_attempts < 200:
		momo_attempts += 1
		var idx = randi() % floor_positions.size()
		var pos = floor_positions[idx]
		
		# Check distance from player
		var player_grid = Vector2i(int(player.global_position.x / TILE_SIZE), int(player.global_position.y / TILE_SIZE))
		var dist_from_player = pos.distance_to(player_grid)
		
		if dist_from_player > 10:  # At least 10 tiles away
			var momo = momo_scene.instantiate()
			momo.global_position = _world(pos)
			momo.player = player
			momo.map_bounds = Vector2(map_width * TILE_SIZE, map_height * TILE_SIZE)
			
			# Set difficulty
			match level_num:
				1:
					momo.PATROL_SPEED = 35.0
					momo.CHASE_SPEED = 55.0
					momo.SIGHT_RANGE = 120.0
					momo.can_hear = false
				2, 3, 4:
					momo.PATROL_SPEED = 40.0
					momo.CHASE_SPEED = 60.0
					momo.SIGHT_RANGE = 140.0
					momo.can_hear = true
				5, 6:
					momo.PATROL_SPEED = 45.0
					momo.CHASE_SPEED = 65.0
					momo.SIGHT_RANGE = 160.0
					momo.can_hear = true
				7:
					momo.PATROL_SPEED = 50.0
					momo.CHASE_SPEED = 75.0
					momo.SIGHT_RANGE = 200.0
					momo.can_hear = true
			
			monsters_node.add_child(momo)
			momo_spawned += 1
	
	## Momos spawn far from player
	#var momo_positions = floor_positions.duplicate()
	#momo_positions.shuffle()
	## Sort by distance from player — spawn furthest away
	#momo_positions.sort_custom(func(a, b):
		#return a.distance_to(Vector2i(rooms[0].get_center())) > \
			#b.distance_to(Vector2i(rooms[0].get_center()))
	#)
#
	#for i in range(min(momo_count, momo_positions.size())):
		#var momo = momo_scene.instantiate()
		#momo.global_position = _world(momo_positions[i])
		#momo.player = player
		#momo.map_bounds = Vector2(map_width * TILE_SIZE, map_height * TILE_SIZE)
		#
		#match level_num:
			#1, 2:
				#momo.PATROL_SPEED = 35.0
				#momo.CHASE_SPEED  = 55.0
				#momo.SIGHT_RANGE  = 120.0
				#momo.can_hear     = false
			#3, 4:
				#momo.PATROL_SPEED = 40.0
				#momo.CHASE_SPEED  = 60.0
				#momo.SIGHT_RANGE  = 140.0
				#momo.can_hear     = true
			#5, 6:
				#momo.PATROL_SPEED = 45.0
				#momo.CHASE_SPEED  = 65.0
				#momo.SIGHT_RANGE  = 160.0
				#momo.can_hear     = true
			#7:
				#momo.PATROL_SPEED = 50.0
				#momo.CHASE_SPEED  = 75.0
				#momo.SIGHT_RANGE  = 200.0
				#momo.can_hear     = true
		#
		#monsters_node.add_child(momo)
func _on_generator_fueled() -> void:
	# Open exit door when generator is fueled
	for door in get_parent().get_node("Interactables").get_children():
		if door.is_in_group("exit_door"):
			door.open_door()
	
	var hud = get_parent().get_node("HUD")
	if hud:
		hud.show_status("GENERATOR ONLINE — EXIT OPEN")

# --- HELPERS ---
func _in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < map_width and y >= 0 and y < map_height

func _is_floor(x: int, y: int) -> bool:
	if not _in_bounds(x, y):
		return false
	return map_grid[y][x] == FLOOR

func _has_floor_neighbor(x: int, y: int) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			if _is_floor(x + dx, y + dy):
				return true
	return false

func _world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * TILE_SIZE + TILE_SIZE / 2,
		grid_pos.y * TILE_SIZE + TILE_SIZE / 2)
