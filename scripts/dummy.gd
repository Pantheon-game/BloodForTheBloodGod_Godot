extends Entity

@export var nav_agent : NavigationAgent3D
@export var anim_play : AnimationPlayer
@export var anim_tree : AnimationTree
@export var weapon : Node3D
@export var sounds : Dictionary[String, AudioStreamPlayer3D]
@export var ray_cast : RayCast3D # unused

# Timers
@export var attack_timer : Timer
@export var attack_end_timer : Timer
@export var damage_end_timer : Timer
@export var parry_over_timer : Timer
@export var damage_start_timer : Timer

# movement
var walk_speed : float = 8.0

# attacking
var atk_anim_start : float = 0.2
var damage_start : float = 0.4
var target_distance : float = 1.5
var can_move : bool = true

# leap settings
@export var leap_delay : float = 0.2
@export var leap_cooldown : float = 2.0
@export var leap_extra_arc_height : float = 20.0
@export var leap_vertical_force_threshold : float = 4.0 # if abs(y diff) >= this, leap may be forced
@export var leap_min_horizontal_distance : float = 0.5
@export var leap_min_flight_time : float = 0.25
@export var leap_max_flight_time : float = 1.5
@export var leap_max_horizontal_speed : float = 32.0
@export var leap_base_height : float = 3.0
@export var leap_arc_height_boost : float = 3.0
@export var leap_decision_interval : float = 0.3
@export var debug_leap : bool = true

# leap state
var is_leaping : bool = false
var is_leap_windup : bool = false
var leap_cooldown_left : float = 0.0
var leap_delay_left : float = 0.0
var leap_decision_left : float = 0.0

var using_leap_path : bool = false
var current_leap_start : Leap_Start = null
var current_leap_end : Leap_End = null

signal atk
var attacking := false:
	set(value):
		attacking = value
		emit_signal("atk")
var attack := false
var parried = false
var parry_time = 1
var parry_base_anim = null
var parry_anim = "parried"

func _ready() -> void:
	super._ready()

	nav_agent.target_desired_distance = target_distance

	parry_base_anim = anim_play.get_animation("woman-parried/ArmatureAction")
	global_script.emit_signal("enemy_spawned", self)
	weapon.damage_node.connect("parried", Callable(self, "_on_parried"))
	anim_tree.set("parameters/" + parry_anim + "/TimeScale/scale", parry_base_anim.length / parry_time)

	_dbg("READY Leap_Start=%d" % get_tree().get_nodes_in_group("Leap_Start").size())

func _physics_process(delta: float) -> void:
	if leap_cooldown_left > 0.0:
		leap_cooldown_left -= delta
	if leap_decision_left > 0.0:
		leap_decision_left -= delta

	# windup
	if is_leap_windup:
		velocity.x = 0.0
		velocity.z = 0.0
		leap_delay_left -= delta
		if leap_delay_left <= 0.0:
			_launch_leap()
		super._physics_process(delta)
		return

	# in-air
	if is_leaping:
		if is_on_floor():
			is_leaping = false
			can_move = true
			velocity = Vector3.ZERO
			_clear_leap_state()
		super._physics_process(delta)
		return

	var horizontal_vel : Vector3 = Vector3(velocity.x, 0.0, velocity.z)

	if can_move:
		if horizontal_vel.length() > walk_speed * 1.5:
			horizontal_vel = horizontal_vel.lerp(Vector3.ZERO, delta * 3.0)
			velocity.x = horizontal_vel.x
			velocity.z = horizontal_vel.z
		else:
			if !attack and global_script.player:
				var player_pos : Vector3 = global_script.player.global_position

				# If using leap route, move to leap start; otherwise move to player
				if using_leap_path and current_leap_start != null:
					nav_agent.set_target_position(current_leap_start.global_position)
				else:
					nav_agent.set_target_position(player_pos)

				var next_pos : Vector3 = nav_agent.get_next_path_position()
				var to_next : Vector3 = next_pos - global_position
				var move_dir : Vector3 = Vector3.ZERO
				if to_next.length() > 0.001:
					move_dir = to_next.normalized()

				var path : PackedVector3Array = nav_agent.get_current_navigation_path()
				var path_dist : float = 0.0
				for i in range(path.size() - 1):
					path_dist += path[i].distance_to(path[i + 1])

				# leap decision check
				if !using_leap_path and !is_leap_windup and !is_leaping and leap_cooldown_left <= 0.0 and leap_decision_left <= 0.0:
					leap_decision_left = leap_decision_interval
					_try_choose_leap_pair(path_dist, player_pos)

				horizontal_vel = horizontal_vel.lerp(move_dir * walk_speed, delta * 10.0)
				velocity.x = horizontal_vel.x
				velocity.z = horizontal_vel.z

				_safe_look_at(next_pos)
	else:
		velocity = Vector3.ZERO

	super._physics_process(delta)

func _try_choose_leap_pair(path_dist: float, player_pos: Vector3) -> void:
	var starts_raw : Array = get_tree().get_nodes_in_group("Leap_Start")
	if starts_raw.is_empty():
		_dbg("No Leap_Start nodes found")
		return

	var best_start : Leap_Start = null
	var best_end : Leap_End = null
	var best_sum : float = INF

	for n in starts_raw:
		var s : Leap_Start = n as Leap_Start
		if s == null:
			continue
		if s.leap_end == null:
			continue

		var e : Leap_End = s.leap_end

		# Keep link integrity if backlink exists
		if e.leap_start != null and e.leap_start != s:
			continue

		var d_enemy_start : float = global_position.distance_to(s.global_position)
		var d_end_player : float = e.global_position.distance_to(player_pos)
		var sum_dist : float = d_enemy_start + d_end_player

		if sum_dist < best_sum:
			best_sum = sum_dist
			best_start = s
			best_end = e

	if best_start == null or best_end == null:
		_dbg("No valid leap pair")
		return

	var y_diff : float = abs(player_pos.y - global_position.y)
	var vertical_force : bool = y_diff >= leap_vertical_force_threshold
	var better_than_path : bool = best_sum < path_dist

	_dbg("Leap eval best=%s->%s sum=%.2f path=%.2f better=%s vertical_force=%s ydiff=%.2f" %
		[best_start.name, best_end.name, best_sum, path_dist, str(better_than_path), str(vertical_force), y_diff])

	# YOUR RULE:
	# If sum is smaller than path OR vertical difference is big enough -> use leap
	if better_than_path or vertical_force:
		current_leap_start = best_start
		current_leap_end = best_end
		using_leap_path = true
		nav_agent.set_target_position(current_leap_start.global_position)
		_dbg("Using leap pair: %s -> %s" % [current_leap_start.name, current_leap_end.name])

func _on_navigation_agent_3d_target_reached() -> void:
	if global_script.player == null:
		return

	# If we are routing to leap start and arrived there -> jump
	if using_leap_path and current_leap_start != null and current_leap_end != null and !is_leaping and !is_leap_windup and !attack:
		var d_to_start : float = global_position.distance_to(current_leap_start.global_position)
		if d_to_start <= max(target_distance, 1.2):
			_start_leap_windup()
			return

	# normal attack behavior
	if !attack and !is_leaping and !is_leap_windup:
		_attack()

func _start_leap_windup() -> void:
	is_leap_windup = true
	can_move = false
	velocity.x = 0.0
	velocity.z = 0.0
	leap_delay_left = leap_delay
	_dbg("LEAP WINDUP")

func _launch_leap() -> void:
	is_leap_windup = false

	if current_leap_end == null:
		_clear_leap_state()
		can_move = true
		return

	var target: Vector3 = current_leap_end.global_position
	var to_target: Vector3 = target - global_position
	var horizontal: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
	var horizontal_dist: float = horizontal.length()
	var delta_y: float = to_target.y

	if horizontal_dist < leap_min_horizontal_distance:
		_clear_leap_state()
		can_move = true
		return

	var g: float = abs(gravity)

	# --- pick a time that tends toward a higher arc ---
	var apex_base: float = max(global_position.y, target.y)
	var apex_y: float = apex_base + leap_extra_arc_height
	var up_height: float = max(0.05, apex_y - global_position.y)
	var vy_apex: float = sqrt(2.0 * g * up_height)
	var t_up: float = vy_apex / g
	var down_height: float = max(0.05, apex_y - target.y)
	var t_down: float = sqrt((2.0 * down_height) / g)

	# desired time from arc, then clamp to allowed window
	var t: float = clamp(t_up + t_down, leap_min_flight_time, leap_max_flight_time)

	# horizontal speed for this time
	var vxz_speed: float = horizontal_dist / t
	if vxz_speed > leap_max_horizontal_speed:
		vxz_speed = leap_max_horizontal_speed
		t = horizontal_dist / vxz_speed

	# --- CRITICAL: recompute vy from FINAL t for exact landing ---
	var vy: float = (delta_y + 0.5 * g * t * t) / t

	var dir_h: Vector3 = horizontal.normalized()
	_safe_look_at(target)

	velocity.x = dir_h.x * vxz_speed
	velocity.z = dir_h.z * vxz_speed
	velocity.y = vy

	is_leaping = true
	can_move = false
	leap_cooldown_left = leap_cooldown

	_dbg("LEAP EXACT target=%s h=%.2f dy=%.2f t=%.2f vxz=%.2f vy=%.2f" %
		[target, horizontal_dist, delta_y, t, vxz_speed, vy])

func _clear_leap_state() -> void:
	using_leap_path = false
	current_leap_start = null
	current_leap_end = null
	is_leap_windup = false

func _attack() -> void:
	attack = true
	can_move = false
	attack_timer.start(atk_anim_start)
	damage_start_timer.start(damage_start)

func _on_parried() -> void:
	weapon.col_box.set_deferred("disabled", true)
	parried = true
	attack_end_timer.stop()
	damage_end_timer.stop()
	parry_over_timer.start(parry_time)

func _on_death() -> void:
	queue_free()

func _on_atk_end_timeout() -> void:
	attack = false
	attacking = false
	can_move = true

func _on_attack_timeout() -> void:
	attacking = true
	sounds.swing.play()
	attack_end_timer.start(anim_play.get_animation("attack").length)
	damage_end_timer.start(anim_play.get_animation("attack").length * 0.6)

func _on_damage_end_timeout() -> void:
	weapon.col_box.set_deferred("disabled", true)

func _on_parry_over_timeout() -> void:
	parried = false
	attack = false
	attacking = false

func _on_damage_start_timeout() -> void:
	weapon.col_box.disabled = false

func _safe_look_at(target: Vector3) -> void:
	var flat_dir : Vector3 = target - global_position
	flat_dir.y = 0.0
	if flat_dir.length() > 0.001:
		look_at(Vector3(target.x, global_position.y, target.z))

func _dbg(msg: String) -> void:
	if debug_leap:
		print("[EnemyLeap] ", msg)
