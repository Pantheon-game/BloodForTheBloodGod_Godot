extends Entity

@export var nav_agent : NavigationAgent3D
@export var anim_play : AnimationPlayer
@export var anim_tree : AnimationTree
@export var weapon : Node3D
@export var sounds : Dictionary[String, AudioStreamPlayer3D]
#Timers
@export var attack_timer : Timer
@export var attack_end_timer : Timer
@export var damage_end_timer : Timer
@export var parry_over_timer : Timer
@export var damage_start_timer : Timer

#movement
var walk_speed := 8.0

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

func _physics_process(delta: float) -> void:
	var horizontal_vel = Vector3(velocity.x, 0, velocity.z)

	# If the enemy is moving much faster than walk_speed, they are being flung!
	if can_move:
		if horizontal_vel.length() > walk_speed * 1.5:
			# Apply friction to slow them down
			horizontal_vel = horizontal_vel.lerp(Vector3.ZERO, delta * 3.0)
			velocity.x = horizontal_vel.x
			velocity.z = horizontal_vel.z
		else:
			# Normal Pathfinding
			if !attack and global_script.player:
				nav_agent.set_target_position(global_script.player.global_position)
				var next_pos = nav_agent.get_next_path_position()
				var move_dir = (next_pos - global_position).normalized()
				
				var path = nav_agent.get_current_navigation_path()
				var _path_dist = 0.0
				
				for i in range(path.size() - 1):
					_path_dist += path[i].distance_to(path[i + 1])
				
				# Smoothly transition to walking speed instead of overriding instantly
				horizontal_vel = horizontal_vel.lerp(move_dir * walk_speed, delta * 10.0)
				velocity.x = horizontal_vel.x
				velocity.z = horizontal_vel.z
				
				# Looking
				var target_pos = nav_agent.get_next_path_position()
				# Flatten the target to your current height as you were already doing
				var look_target = Vector3(target_pos.x, global_position.y, target_pos.z)
				
				# Only look if the target isn't on top of us
				if global_position.distance_to(look_target) > 0.1:
					look_at(look_target)
	else:
		velocity = Vector3(0, 0, 0)
	super._physics_process(delta)
	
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
	weapon.col_box.set_deferred("disabled", false)

func _on_navigation_agent_3d_target_reached() -> void:
	if global_script.player and !attack:
		_attack()
