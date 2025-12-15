extends CharacterBody3D

#Timers
@export var dash_timer : Timer
@export var dash_cooldown_time : Timer
@export var attack_timer : Timer
@export var can_combo_timer : Timer
@export var switch_timer : Timer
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

#Weapon variables
var can_switch = true;
@onready var weapons : 	Dictionary = { #comments only on the first part
	"sword" = {
		"node": $Weapon_hand/Weapons/sword,
		"base_animation": [ #just for getting the length of the animation
			weapon_hand_anim.get_animation("sword_atk/Armature|mixamo_com|Layer0"), 
			weapon_hand_anim.get_animation("sword_atk_2/Armature|mixamo_com|Layer0")
			],
		"animation": ["sword atk", "sword atk 2"],
		"max_combo": 1, #-1 of the actual count (starts from 0)
		"switch_time": 0.5,
		},
	"spear" = {
		"node": $Weapon_hand/Weapons/spear,
		"base_animation": [
			weapon_hand_anim.get_animation("spear_attack_0/Armature|mixamo_com|Layer0_001"),
		],
		"animation": ["spear atk"],
		"max_combo": 0,
		"switch_time": 0.5,
		}
	}
const weapon_index_to_string = ["sword", "spear"]
var _current_weapon_index: int = 0
var current_weapon_index: int:
	set(value):
		_current_weapon_index = value
		current_weapon = weapon_index_to_string[value]
	get:
		return _current_weapon_index
var _current_weapon: String = ""
var current_weapon: String:
	set(value):
		if weapons.has(_current_weapon):
			weapons[_current_weapon].node.visible = false
			weapons[_current_weapon].node.col_box.disabled = true

		_current_weapon = value
		_current_weapon_index = weapon_index_to_string.find(value)

		weapons[value].node.visible = true
		weapons[value].node.col_box.disabled = false

		for i in weapons[value]["max_combo"] + 1:
			weapon_hand_anim_tree.set(
				"parameters/" + weapons[value]["animation"][i] + "/TimeScale/scale",
				weapons[value]["base_animation"][i].length / attack_cooldown
			) #setting the atk animation speed
	get:
		return _current_weapon
signal atk
var attacking := false:
	set(value):
		attacking = value
		emit_signal("atk")
var attack_cooldown := 0.69: #also the length of the attack animation
	set(value):
		attack_cooldown = value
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
	
	#weapon switching
	if event is InputEventKey and event.pressed:
		# Is this key mapped to the "equip_weapon" action?
		if InputMap.event_is_action(event, "equip weapon"):
			var keys = InputMap.action_get_events("equip weapon") # keys is an Array of InputEventKey assigned to the action
			for i in range(keys.size()):
				var mapped_event = keys[i]
				if event.physical_keycode == mapped_event.physical_keycode: # Found which binding triggered it!
					equip_weapon(i)
					break
	if Input.is_action_just_pressed("switch primary") and can_switch:
		if current_weapon_index >= (weapon_index_to_string.size()-1):
			current_weapon_index = 0
		else:
			current_weapon_index += 1
		can_switch = false;
		switch_timer.start(weapons[current_weapon].switch_time)
		print(current_weapon, " : ", current_weapon_index)

func equip_weapon(index) -> void:
	current_weapon = weapon_index_to_string[index]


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

func _on_can_switch_timeout() -> void:
	can_switch = true
