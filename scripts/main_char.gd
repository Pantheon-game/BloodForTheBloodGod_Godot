extends CharacterBody3D

#@export var _spring_arm : SpringArm3D
@export var health_comp : Node3D
@export var camera : Camera3D
@export var dash_timer : Timer
@export var dash_cooldown_time : Timer
@export var attack_queue_timer : Timer
@export var attack_timer : Timer
@export var ray : RayCast3D
@export var weapon_hand : Node3D
@export var weapon_hand_anim : AnimationPlayer

@export var speed := 12.0
@export var dash_speed := 100.0
@export var dash_cooldown := 1.0
var dashing := false
var can_dash := true
var running : bool = false
@export var air_control := 3.0
@export var jump_pow := 10.0
const gravity := 20.0
@export var sens := 0.01
const cam_clamp_down := -50
const cam_clamp_up := 90
@export var fov := 75
const fov_mult := 1.5

var weapons : 	Dictionary = {
	"sword": {
		"animation": weapon_hand_anim.get_animation("sword_atk")
		}
	}
var current_weapon : String = "sword"
signal atk
@export var attacking := false:
	set(value):
		attacking = value
		emit_signal("atk")
var can_queue := false
var atk_queued := false
var attack_queue_start := 0.5
const attack_queue := 0.3
var attack_cooldown := 0.8:
	set(value):
		attack_cooldown = value
		weapons[current_weapon]["animation"].length = attack_cooldown
		attack_queue_start = attack_cooldown - attack_queue

var combo_count := 0
var max_combo := 1

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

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
		if move_dir:
			velocity.x = move_dir.x * speed
			velocity.z = move_dir.z * speed
		else:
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
	
	move_and_slide() #Quite literally makes you move

func _input(event: InputEvent) -> void:
	#camera input
	if event is InputEventMouseMotion: 
		rotation.y = (rotation.y - event.relative.x * sens) 
		camera.rotation.x = (camera.rotation.x - event.relative.y * sens) 
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(cam_clamp_down), deg_to_rad(cam_clamp_up))
		
	if Input.is_action_just_pressed("attack"):
		if !attacking:
			attack()
		elif can_queue:
			can_queue = false
			atk_queued = true

func _on_dash_timer_timeout() -> void:
	velocity = Vector3(0.0, 0.0, 0.0)
	dashing = false

func _on_dash_cooldown() -> void:
	can_dash = true

func attack() -> void:
	if combo_count < max_combo:
		combo_count += 1
	else:
		combo_count = 0
	attacking = true
	attack_timer.start(attack_cooldown)
	attack_queue_timer.start(attack_queue_start)

func _on_attack_timer_timeout() -> void:
	if atk_queued:
		attacking = false
		attack()
		atk_queued = false
	else:
		attacking = false
	can_queue = false

func _on_attack_queue_timeout() -> void:
	can_queue = true
