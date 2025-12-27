extends CharacterBody3D

@export var player : CharacterBody3D
@export var nav_agent : NavigationAgent3D
@export var anim_play : AnimationPlayer
@export var weapon : MeshInstance3D
#Timers
@export var attack_timer : Timer
@export var attack_end_timer : Timer
@export var damage_end_timer : Timer

#movement
var walk_speed := 8.0

#attacking
signal atk
var attacking := false:
	set(value):
		attacking = value
		emit_signal("atk")
var attack := false

func _ready() -> void:
	weapon.col_box.disabled = false;

func _process(_delta: float) -> void:
	#Moving
	velocity = Vector3.ZERO
	if !attack:
		nav_agent.set_target_position(player.global_position)
		var next_pos = nav_agent.get_next_path_position()
		velocity = (next_pos - global_position).normalized() * walk_speed
		
		#Looking
		look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z))
		
	move_and_slide()
	
	if global_position.distance_to(player.global_position) < 1.5 and !attack: #check if close enough to attack
			_attack()
	
func _attack() -> void:
	attack = true
	weapon.damage_node.attacking = true
	attack_timer.start(0.2)

func _on_atk_end_timeout() -> void:
	attack = false
	attacking = false

func _on_attack_timeout() -> void:
	attacking = true
	attack_end_timer.start(anim_play.get_animation("attack").length)
	damage_end_timer.start(anim_play.get_animation("attack").length * 0.6)

func _on_damage_end_timeout() -> void:
	weapon.damage_node.attacking = false
