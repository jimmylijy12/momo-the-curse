extends CharacterBody2D

enum State { PATROL, CHASE, INVESTIGATE }
var investigate_target : Vector2 = Vector2.ZERO
var investigate_timer  : float   = 0.0
const INVESTIGATE_DURATION : float = 4.0

var PATROL_SPEED : float = 35.0
var CHASE_SPEED  : float = 55.0
var SIGHT_RANGE  : float = 120.0
const SIGHT_ANGLE  = 70.0
const STRIDE_WIDTH = 40.0
const REACH        = 45.0

@export var player : Node2D = null

var state        : State = State.PATROL
var patrol_timer : float  = 0.0
var patrol_dir   : Vector2 = Vector2.ZERO
var smoothed_dir : Vector2 = Vector2.DOWN
var map_bounds : Vector2 = Vector2(800, 800)

@onready var upper_left  = $Skeleton2D/BodyBone/UpperArmBone
@onready var lower_left  = $Skeleton2D/BodyBone/UpperArmBone/ForearmBone
@onready var upper_right = $Skeleton2D/BodyBone/RightUpperArmBone
@onready var lower_right = $Skeleton2D/BodyBone/RightUpperArmBone/ForearmBone

# Each hand has: planted world position, is_planted, step timer
var left_planted  : Vector2
var right_planted : Vector2
var left_stepping  : bool = false
var right_stepping : bool = false
var left_step_t    : float = 1.0
var right_step_t   : float = 1.0
var left_step_from : Vector2
var right_step_from: Vector2
var left_step_to   : Vector2
var right_step_to  : Vector2

const STEP_DURATION = 0.2

var use_left : bool = true
var step_cooldown : float = 0.0

var left_was_stepping : bool = false
var right_was_stepping : bool = false
const SHAKE_MAX_DIST : float = 250.0
const SHAKE_MAX_STRENGTH : float = 4.0

# Sound detection — activated from level 3 onwards
var can_hear : bool = false
const HEAR_RANGE_WALK : float = 120.0
const HEAR_RANGE_RUN  : float = 250.0

# Map grid reference
var map_grid : Array = []
var map_width : int = 0
var map_height : int = 0
const TILE_SIZE = 32  # Match your generator

func _ready() -> void:
	add_to_group("momo")
	_pick_new_patrol_dir()
	left_planted  = global_position + Vector2(-STRIDE_WIDTH, 10)
	right_planted = global_position + Vector2( STRIDE_WIDTH, 10)
	
	# Get map grid from LevelGenerator
	call_deferred("_setup_map_reference")

func _setup_map_reference():
	var generator = get_tree().current_scene.get_node("LevelGenerator")
	if generator:
		map_grid = generator.map_grid
		map_width = generator.map_width
		map_height = generator.map_height

func _is_floor_position(world_pos: Vector2) -> bool:
	if map_grid.is_empty():
		return true
	
	# Use proper rounding for grid alignment
	var grid_x = int(floor(world_pos.x / TILE_SIZE))
	var grid_y = int(floor(world_pos.y / TILE_SIZE))
	
	if grid_x < 0 or grid_x >= map_width or grid_y < 0 or grid_y >= map_height:
		return false
	
	var tile = map_grid[grid_y][grid_x]
	return tile == 2  # FLOOR = 2

func _can_move_to(world_pos: Vector2) -> bool:
	return _is_floor_position(world_pos)

func _find_valid_direction() -> Vector2:
	var best_dir = Vector2.ZERO
	var best_dist = 0.0
	for i in range(8):
		var angle = i * PI / 4.0
		var test_dir = Vector2(cos(angle), sin(angle))
		var test_pos = global_position + test_dir * 30.0
		if _can_move_to(test_pos):
			if state == State.CHASE and player != null:
				var to_player = (player.global_position - global_position).normalized()
				var alignment = test_dir.dot(to_player)
				if alignment > best_dist:
					best_dist = alignment
					best_dir = test_dir
			else:
				return test_dir
	return best_dir

func _physics_process(delta: float) -> void:
	patrol_timer  -= delta
	step_cooldown -= delta

	match state:
		State.PATROL:
			_do_patrol()
			_check_sight()
			_check_sound()
		State.CHASE:
			_do_chase()
			_check_lost_sight()
		State.INVESTIGATE:
			_do_investigate()
			_check_sight()

	# Smooth direction
	if velocity.length() > 1.0:
		smoothed_dir = smoothed_dir.lerp(velocity.normalized(), 10.0 * delta).normalized()

	# Step logic
	_update_steps(delta)
	if smoothed_dir.length() > 0.1:
		$Skeleton2D.rotation = smoothed_dir.angle()

	# Body drags toward midpoint of both planted hands
	_drag_body(delta)
	
	# Clamp to map bounds
	var map_width = 50 * 16  # MAP_WIDTH * TILE_SIZE
	var map_height = 50 * 16
	global_position.x = clamp(global_position.x, 8, map_bounds.x - 8)
	global_position.y = clamp(global_position.y, 8, map_bounds.y - 8)

	queue_redraw()

#func _drag_body(delta: float) -> void:
	## Body moves toward the average of the two planted hand positions
	#var mid = (left_planted + right_planted) * 0.5
	#var to_mid = mid - global_position
	## Only pull if hands are ahead of body
	#if to_mid.length() > 8.0:
		#var speed = CHASE_SPEED if state == State.CHASE else PATROL_SPEED
		#velocity = to_mid.normalized() * min(to_mid.length() * 4.0, speed)
	#else:
		#velocity = Vector2.ZERO
	#move_and_slide()

func _drag_body(delta: float) -> void:
	var mid = (left_planted + right_planted) * 0.5
	var to_mid = mid - global_position
	if to_mid.length() > 8.0:
		var target_pos = global_position + to_mid.normalized() * min(to_mid.length() * 4.0, 100)
		if _can_move_to(target_pos):
			var speed = CHASE_SPEED if state == State.CHASE else PATROL_SPEED
			velocity = to_mid.normalized() * min(to_mid.length() * 4.0, speed)
		else:
			velocity = Vector2.ZERO
			if state == State.PATROL:
				_pick_new_patrol_dir()
	else:
		velocity = Vector2.ZERO
	move_and_slide()

#func _update_steps(delta: float) -> void:
	## Advance step timers
	#var left_just_finished = false
	#var right_just_finished = false
	#
	#if left_step_t < 1.0:
		#left_step_t += delta / STEP_DURATION
		#if left_step_t >= 1.0:
			#left_step_t = 1.0
			#left_just_finished = true
		#var st = left_step_t * left_step_t * (3.0 - 2.0 * left_step_t)
		#left_planted = left_step_from.lerp(left_step_to, st)
#
	#if right_step_t < 1.0:
		#right_step_t += delta / STEP_DURATION
		#if right_step_t >= 1.0:
			#right_step_t = 1.0
			#right_just_finished = true
		#var st = right_step_t * right_step_t * (3.0 - 2.0 * right_step_t)
		#right_planted = right_step_from.lerp(right_step_to, st)
#
	## TRIGGER SCREEN SHAKE when a hand plants
	#if left_just_finished or right_just_finished:
		#_trigger_step_shake()
#
	## Trigger next step when both are planted and body is moving
	#var move_dir = patrol_dir
	#if state == State.CHASE and player != null:
		#move_dir = (player.global_position - global_position).normalized()
	#
	#if move_dir.length() < 0.1:
		#return
#
	#var side = move_dir.orthogonal()
	#var left_ideal  = global_position + (move_dir * REACH) - (side * STRIDE_WIDTH)
	#var right_ideal = global_position + (move_dir * REACH) + (side * STRIDE_WIDTH)
#
	#if left_step_t >= 1.0 and right_step_t >= 1.0 and step_cooldown <= 0.0:
		#var left_err  = left_planted.distance_to(left_ideal)
		#var right_err = right_planted.distance_to(right_ideal)
#
		#if use_left and left_err > 15.0:
			#left_step_from = left_planted
			#left_step_to   = left_ideal
			#left_step_t    = 0.0
			#use_left = false
			#step_cooldown = STEP_DURATION * 1.2
		#elif !use_left and right_err > 15.0:
			#right_step_from = right_planted
			#right_step_to   = right_ideal
			#right_step_t    = 0.0
			#use_left = true
			#step_cooldown = STEP_DURATION * 1.2
#
	## Aim bones at planted positions
	#var skel = $Skeleton2D
	#var left_local  = skel.to_local(left_planted)
	#var right_local = skel.to_local(right_planted)
	#_aim_arm(upper_left,  lower_left,  left_local,  1.0)
	#_aim_arm(upper_right, lower_right, right_local, -1.0)

func _update_steps(delta: float) -> void:
	var left_just_finished = false
	var right_just_finished = false
	
	if left_step_t < 1.0:
		left_step_t += delta / STEP_DURATION
		if left_step_t >= 1.0:
			left_step_t = 1.0
			left_just_finished = true
		var st = left_step_t * left_step_t * (3.0 - 2.0 * left_step_t)
		left_planted = left_step_from.lerp(left_step_to, st)

	if right_step_t < 1.0:
		right_step_t += delta / STEP_DURATION
		if right_step_t >= 1.0:
			right_step_t = 1.0
			right_just_finished = true
		var st = right_step_t * right_step_t * (3.0 - 2.0 * right_step_t)
		right_planted = right_step_from.lerp(right_step_to, st)

	if left_just_finished or right_just_finished:
		_trigger_step_shake()

	var move_dir = patrol_dir
	if state == State.CHASE and player != null:
		move_dir = (player.global_position - global_position).normalized()
	
	if move_dir.length() > 0.1:
		var test_pos = global_position + move_dir * 20.0
		if not _can_move_to(test_pos):
			move_dir = _find_valid_direction()
	
	if move_dir.length() < 0.1:
		return

	var side = move_dir.orthogonal()
	var left_ideal  = global_position + (move_dir * REACH) - (side * STRIDE_WIDTH)
	var right_ideal = global_position + (move_dir * REACH) + (side * STRIDE_WIDTH)

	if left_step_t >= 1.0 and right_step_t >= 1.0 and step_cooldown <= 0.0:
		var left_err  = left_planted.distance_to(left_ideal)
		var right_err = right_planted.distance_to(right_ideal)

		if use_left and left_err > 15.0:
			left_step_from = left_planted
			left_step_to   = left_ideal
			left_step_t    = 0.0
			use_left = false
			step_cooldown = STEP_DURATION * 1.2
		elif !use_left and right_err > 15.0:
			right_step_from = right_planted
			right_step_to   = right_ideal
			right_step_t    = 0.0
			use_left = true
			step_cooldown = STEP_DURATION * 1.2

	var skel = $Skeleton2D
	var left_local  = skel.to_local(left_planted)
	var right_local = skel.to_local(right_planted)
	_aim_arm(upper_left,  lower_left,  left_local,  1.0)
	_aim_arm(upper_right, lower_right, right_local, -1.0)
	
func _trigger_step_shake() -> void:
	if player == null:
		return
	
	var dist = global_position.distance_to(player.global_position)
	if dist > SHAKE_MAX_DIST:
		return
	
	var intensity = 1.0 - (dist / SHAKE_MAX_DIST)
	var strength = intensity * SHAKE_MAX_STRENGTH
	
	# Call the player's camera shake
	player.trigger_camera_shake(strength, 10.0)

func _aim_arm(upper: Bone2D, lower: Bone2D, target_local: Vector2, bend_dir: float = 1.0) -> void:
	var upper_origin = upper.position
	var to_target = target_local - upper_origin
	var total_dist = to_target.length()

	var upper_len = upper.get_length() if upper.get_length() > 0 else 30.0
	var lower_len = lower.get_length() if lower.get_length() > 0 else 30.0
	var total_len = upper_len + lower_len

	if total_dist > total_len * 0.95:
		to_target = to_target.normalized() * total_len * 0.95
		total_dist = total_len * 0.95

	if total_dist < 1.0:
		return

	var cos_angle = (upper_len * upper_len + total_dist * total_dist - lower_len * lower_len) \
		/ (2.0 * upper_len * total_dist)
	cos_angle = clamp(cos_angle, -1.0, 1.0)
	var elbow_angle = acos(cos_angle)

	var base_angle = to_target.angle()
	upper.rotation = base_angle - (elbow_angle * bend_dir)

	var elbow_pos = upper_origin + Vector2(cos(upper.rotation), sin(upper.rotation)) * upper_len
	lower.rotation = (target_local - elbow_pos - upper_origin).angle() - upper.rotation

func _do_patrol() -> void:
	if patrol_timer <= 0.0:
		_pick_new_patrol_dir()

func _pick_new_patrol_dir() -> void:
	patrol_timer = randf_range(2.0, 4.0)
	if randf() < 0.2:
		patrol_dir = Vector2.ZERO
	else:
		var angle = randf() * TAU
		var test_dir = Vector2(cos(angle), sin(angle))
		var test_pos = global_position + test_dir * 40.0
		if _can_move_to(test_pos):
			patrol_dir = test_dir
		else:
			patrol_dir = _find_valid_direction()

func _check_sight() -> void:
	if player == null: return
	var to_player = player.global_position - global_position
	if to_player.length() > SIGHT_RANGE: return
	var space = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, player.global_position, 1)
	var result = space.intersect_ray(query)
	if result.is_empty() or result.collider == player:
		state = State.CHASE

func _check_lost_sight() -> void:
	if player == null: return
	if global_position.distance_to(player.global_position) > SIGHT_RANGE * 1.7:
		state = State.PATROL
		_pick_new_patrol_dir()

func _do_chase() -> void:
	if player == null: return
	var dir = (player.global_position - global_position).normalized()
	var test_pos = global_position + dir * 30.0
	if not _can_move_to(test_pos):
		dir = _find_valid_direction()
	patrol_dir = dir

func _draw() -> void:
	draw_circle(to_local(left_planted), 5.0, Color.RED)
	draw_circle(to_local(right_planted), 5.0, Color.BLUE)
	
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		get_tree().current_scene.get_node("Player").caught()


func _on_catch_zone_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		body.caught()

func _check_sound() -> void:
	if not can_hear or player == null:
		return
	
	var dist = global_position.distance_to(player.global_position)
	var noise = player.noise_level
	
	print("SOUND CHECK — noise: ", noise, " dist: ", dist, " can_hear: ", can_hear)
	
	var hear_range : float = 0.0
	if noise >= 70.0:
		hear_range = HEAR_RANGE_RUN
		print("Player is RUNNING — hear range: ", hear_range)
	elif noise >= 20.0:
		hear_range = HEAR_RANGE_WALK
		print("Player is WALKING — hear range: ", hear_range)
	else:
		print("Player is SILENT — not detectable")
		return
	
	if dist <= hear_range:
		print(">>> MOMO HEARD PLAYER — switching to CHASE")
		state = State.CHASE
	else:
		print("Player too far to hear — dist: ", dist, " need: ", hear_range)

func _do_investigate() -> void:
	investigate_timer -= get_physics_process_delta_time()
	var to_target = investigate_target - global_position
	if to_target.length() < 16.0 or investigate_timer <= 0.0:
		# Reached target or timed out — go back to patrol
		state = State.PATROL
		_pick_new_patrol_dir()
		return
	patrol_dir = to_target.normalized()

func investigate(pos: Vector2) -> void:
	investigate_target = pos
	investigate_timer  = INVESTIGATE_DURATION
	state = State.INVESTIGATE
	print("Momo investigating: ", pos)
