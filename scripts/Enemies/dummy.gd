extends Entity

@export_group("Nodes")
@export var nav_agent : NavigationAgent3D
@export var anim_play : AnimationPlayer
@export var anim_tree : AnimationTree
@export var weapon : Node3D
@export var sounds : Dictionary[String, AudioStreamPlayer3D]
@export_group("Variables")
@export var flinch_treshold = 10
@export var knockback_treshold = 30
#Timers
#@export_group("Timers")


signal enemy_died

#movement
var walk_speed := 8.0
#Jumping
var leap_delay := 0.2
var leap_land_anim : Animation
var leap_land_delay := 0.2
var leap_landing = false
var leap_cancel = false
var leaping := false
var leap_duration := 1.3 # How long the jump takes
var leap_height := 6.0 # How high the jump arc is
var leap_start_pos := Vector3.ZERO
var leap_end_pos := Vector3.ZERO

#attacking
var atk_anim_start = 0.2
var damage_start = 0.4
var target_distance = 1.5
var can_move = true
signal atk
var attacking := false:
	set(value):
		attacking = value
		emit_signal("atk")
var parried = false
var parry_time = 1
var parry_base_anim = null

#Stagger
var flinching := false
var knocked_back := false

func _ready() -> void:
	super._ready()
	
	nav_agent.target_desired_distance = target_distance
	
	parry_base_anim = anim_play.get_animation("parried")
	leap_land_anim = anim_play.get_animation("land")
	global_script.emit_signal("enemy_spawned", self)
	weapon.damage_node.connect("parried", Callable(self, "_on_parried"))
	
	anim_tree.set("parameters/Parry state/Parried/TimeScale/scale", parry_base_anim.length / parry_time)
	anim_tree.set("parameters/Leap state/leap/TimeScale/scale", leap_delay + leap_duration)
	anim_tree.set("parameters/Leap state/leap land/TimeScale/scale", leap_land_anim.length / leap_land_delay)

func _physics_process(delta: float) -> void:
	if leaping:
		if is_on_floor() and leap_cancel:
			leap_cancel = false
			leap_landing = true
			velocity = Vector3.ZERO
		else:
			super._physics_process(delta)
			return
	
	var horizontal_vel = Vector3(velocity.x, 0, velocity.z)
	
	if can_move:
		if horizontal_vel.length() > walk_speed * 1.5:
			# Apply friction to slow them down
			horizontal_vel = horizontal_vel.lerp(Vector3.ZERO, delta * 3.0)
			velocity.x = horizontal_vel.x
			velocity.z = horizontal_vel.z
		else:
			# Normal Pathfinding
			if !attacking and global_script.player:
				var next_pos = nav_agent.get_next_path_position()
				var move_dir = (next_pos - global_position).normalized()
				
				# Smoothly transition to walking speed instead of overriding instantly
				horizontal_vel = horizontal_vel.lerp(move_dir * walk_speed, delta * 10.0)
				velocity.x = horizontal_vel.x
				velocity.z = horizontal_vel.z
				
				# Flatten the target to your current height as you were already doing
				var look_target = Vector3(next_pos.x, global_position.y, next_pos.z)
				
				# Only look if the target isn't on top of us
				if global_position.distance_to(look_target) > 0.1:
					look_at(look_target)
	else:
		velocity = Vector3(0, 0, 0)
	
	super._physics_process(delta)

func attack() -> void:
	attacking = true
	can_move = false
	anim_tree.set("parameters/Attack oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func play_attack_sound() -> void:
	sounds.swing.play()

func damage_switch() -> void:
	weapon.col_box.set_deferred("disabled", !weapon.col_box.disabled)

func _on_parried() -> void:
	weapon.col_box.set_deferred("disabled", true)
	parried = true
	anim_tree.set("parameters/Attack oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	anim_tree.set("parameters/Parried oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func _on_death() -> void:
	emit_signal("enemy_died")
	
	set_process(false)
	set_physics_process(false)
	
	for child in get_children():
		remove_child(child)
	queue_free()

func jump() -> void:
	var displacement = leap_end_pos - leap_start_pos
	var velocity_xz = Vector3(displacement.x, 0, displacement.z) / leap_duration
	# Vertical velocity needs to account for gravity pulling it down over time
	var velocity_y = (displacement.y / leap_duration) + (0.5 * gravity * leap_duration)
	velocity = Vector3(velocity_xz.x, velocity_y, velocity_xz.z)

func atk_end() -> void:
	attacking = false
	can_move = true
	anim_tree.set("parameters/Attack oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func parry_over() -> void:
	parried = false
	attacking = false
	can_move = true
	anim_tree.set("parameters/Parried oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func stagger_check(stagger_force: float) -> void: 
	pass

func _on_navigation_agent_3d_target_reached() -> void: #calls the attack function, when enemy reaches player
	if global_script.player and !attacking:
		attack()

func _on_navigation_agent_3d_link_reached(details: Dictionary) -> void: #Triggers the leap
	if leaping:
		return
	# 1. Stop normal movement
	leaping = true
	
	# 2. Store the start and end positions for the leap
	leap_start_pos = details["link_entry_position"]
	leap_end_pos = details["link_exit_position"]
	
	# Optional: Look at the jump destination immediately
	var look_target = Vector3(leap_end_pos.x, global_position.y, leap_end_pos.z)
	if global_position.distance_to(look_target) > 0.1:
		look_at(look_target)
	
	anim_tree.set("parameters/Leap oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func leap_land() -> void:
	if is_on_floor():
		leap_landing = true
		velocity = Vector3.ZERO
		anim_tree.set("parameters/Leap oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	else:
		leap_cancel = true

func leap_landing_anim_end() -> void:
	leaping = false
	leap_landing = false
	anim_tree.set("parameters/Leap oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	print("Leap land ended")

func _on_retarget_timeout() -> void:
	nav_agent.set_target_position(global_script.player.global_position)
