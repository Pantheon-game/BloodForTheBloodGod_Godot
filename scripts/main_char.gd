extends CharacterBody3D

#Timers
@export var dash_timer : Timer
@export var dash_cooldown_time : Timer
@export var attack_queue_timer : Timer
@export var attack_timer : Timer
@export var can_combo_timer : Timer
#Other
@export var ray : RayCast3D
@export var weapon_hand : Node3D
@export var weapon_hand_anim : AnimationPlayer
@export var weapon_hand_anim_tree : AnimationTree
@export var health_comp : Node3D
@export var camera : Camera3D

#Movement
var speed := 12.0
var dash_speed := 100.0
var dash_cooldown := 1.0
var dashing := false
var can_dash := true
var running : bool = false
var air_control := 3.0
var jump_pow := 10.0
const gravity := 20.0
var sens := 0.01
const cam_clamp_down := -50
const cam_clamp_up := 90
var fov := 75
const fov_mult := 1.5

@onready var weapons : 	Dictionary = {
	"sword" = {
		"base_animation": [ #just for getting the length of the animation
			weapon_hand_anim.get_animation("sword_atk/Armature|mixamo_com|Layer0"), 
			weapon_hand_anim.get_animation("sword_atk_2/Armature|mixamo_com|Layer0")
			],
		"animation": ["sword atk", "sword atk 2"],
		"max_combo": 1,
		}
	}
var current_weapon : String:
	set(value):
		current_weapon = value
		for i in weapons[value]["max_combo"] + 1:
			weapon_hand_anim_tree.set("parameters/" + weapons[current_weapon]["animation"][i] + "/TimeScale/scale",
			weapons[current_weapon]["base_animation"][i].length / attack_cooldown) #setting the atk animation speed
signal atk
var attacking := false:
	set(value):
		attacking = value
		emit_signal("atk")
var attack_queue_start := 0.6 #just to make "attack_queue" be at the end of an animation
var attack_queue := 0.1 #time before animation end, when you can queue next attack
var attack_cooldown := 0.69: #also the length of the attack animation
	set(value):
		attack_cooldown = value
		attack_queue_start = attack_cooldown - attack_queue
		if attack_queue_start <= 0:
			attack_queue = attack_cooldown / 2
			attack_queue_start = attack_cooldown / 2
var combo_count := 0
const combo_end := 0.420

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED) # move mouse = move camera
	floor_snap_length = 0.0 #disables snapping
	current_weapon = "sword"
	combo_count = -1 #just so that combo doesn't start at second anim

func _physics_process(delta: float) -> void:
	#gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_pow
	
	#getting the direction to walk from camera
	var _dir = Input.get_vector("left", "right", "down_back", "up_forward")
	var forward = -camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()

	var right = camera.global_transform.basis.x
	right.y = 0
	right = right.normalized()

	# Combine input with camera direction
	var move_dir = (_dir.x * right + _dir.y * forward).normalized()
	#Apply change fully if on ground, less if in the air
	if is_on_floor() and !dashing:
		if move_dir: #moving
			velocity.x = move_dir.x * speed
			velocity.z = move_dir.z * speed
		else: #standing still
			velocity.x = 0.0
			velocity.z = 0.0
	else: #Mid air movement, less control
		velocity.x = lerp(velocity.x, move_dir.x * speed, delta * air_control)
		velocity.z = lerp(velocity.z, move_dir.z * speed, delta * air_control)
		
	if Input.is_action_just_pressed("dash") and can_dash: #dashing
		velocity.x = move_dir.x * dash_speed
		velocity.z = move_dir.z * dash_speed
		velocity.y = camera.rotation.x * dash_speed
		dashing = true
		dash_timer.start(0.1)
		dash_cooldown_time.start(dash_cooldown)
		can_dash = false
	
	#Fov change and to make sure camera doesn't go where it shouldn't
	var target_fov = fov + clamp(velocity.length(), 0.5, speed)
	camera.fov = lerp(camera.fov, target_fov, delta * 10.0)
	
	#attacking
	if Input.is_action_pressed("attack") and !attacking: 
		attack()
	
	move_and_slide() #Quite literally makes you move

func _input(event: InputEvent) -> void:
	#camera input
	if event is InputEventMouseMotion: 
		rotation.y = (rotation.y - event.relative.x * sens) 
		camera.rotation.x = (camera.rotation.x - event.relative.y * sens) 
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(cam_clamp_down), deg_to_rad(cam_clamp_up))

func _on_dash_timer_timeout() -> void:
	velocity = Vector3(0.0, 0.0, 0.0) #reset momentum after dash
	dashing = false 

func _on_dash_cooldown() -> void:
	can_dash = true

func attack() -> void:
	can_combo_timer.stop() #wouldn't affect atk anim mid animation
	#Combo management
	if combo_count < weapons[current_weapon]["max_combo"]: 
		combo_count += 1
	else:
		combo_count = 0
	
	#Sets timers to end atk
	attacking = true
	attack_timer.start(attack_cooldown)

func _on_attack_timer_timeout() -> void:
	can_combo_timer.start(combo_end)
	attacking = false

func _on_combo_end_timeout() -> void:
	combo_count = -1 #just to end combo, combo 0 is first attack
