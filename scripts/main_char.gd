extends Entity
class_name Player

@export_group("Timers")
@export var dash_timer : Timer
@export var dash_cooldown_time : Timer
@export var can_combo_timer : Timer
@export var secondary_atk_timer : Timer
@export var can_sec_atk_timer : Timer
@export var parry_anim_timer : Timer
@export var parry_timer : Timer
@export var two_hand_to_timer : Timer
@export var two_hand_from_timer : Timer
@export var grapple_retrive_timer : Timer
@export var grapple_cd_timer : Timer
@export var two_hand_sword_parry_timer : Timer
@export var two_hand_sword_parry_end_timer : Timer
@export var jump_timer : Timer
@export var movement_direction_delay_timer : Timer

@export_group("Shaders")
@export var wendigo_shader : MeshInstance3D

@export_group("Body parts")
@export var main_body : Node3D
@export var wendigo_body : Node3D
@export var secondary_hand : Node3D

@export_group("Animation")
@export var main_body_anim : AnimationPlayer
@export var main_body_anim_tree : AnimationTree
@export var wendigo_anim : AnimationPlayer
@export var wendigo_anim_tree : AnimationTree

@export_group("Momentum Settings")
@export var ground_momentum_friction := 5.0
@export var air_momentum_friction := 2.0 

@export_group("UI")
@export var ui_root : Control
@export var death_screen : Control

@export_group("Other")
@export var camera_controller : Camera_Controller
@export var camera : Camera3D
#@export var camera_arm : SpringArm3D
@export var ray : RayCast3D
@export var floor_ray : RayCast3D
@export var parry_display : MeshInstance3D

#Movement
var movement_enabled = true
var dash_speed := 100.0
var dash_cooldown := 1.0
var dashing := false
var can_dash := true
var running : bool = false
var air_control := 3.0
var jump_pow := 16.0
var jump_anim_time = 0.28
var jumping = false
#Directional attack variables
var joystick_deadzone = 0.1 #also used for camera
var cur_dir_input : int = 0 #0 is no input, 1 is forward, 2 is backward
var cur_dir_input_released : bool = false #if the cur_dir_input is released, for double press to work
var cur_dir_input_can_null = true
const movement_direction_delay = 0.5
var last_dir_input: int = 0          # 1 forward, 2 backward
var double_tap_window: float = 0.3  # seconds; tune feel
#Lunge variables
const lunge_rot_change = 55 #at which degree it uses left & right inputs, not front and back
const lunge_rot_change_end = 135 #at which degree it uses front and back again
var can_lunge = false
var can_uppercut = false

#Camera
var camera_can_move = true
var sens := 0.002
const cam_clamp_down := -75
const cam_clamp_up := 90
var fov := 90
var joy_sens = 5

#Weapon variables
#Primary
var can_atk = true
var can_switch = true
var switching_from = false
var switching_to = false
var state_changing = false
var switch_index = 0
var can_sec_action = false
@onready var weapons = {
	"normal" = { #Normal state, 1 handed weapon and secondary
		"sword" = {
			"node": $Weapon_hand/Weapons/sword as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 3,
			#Damage values and multipliers
			"base_damage": 25,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 15,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				main_body_anim.get_animation("Sword/atk1"), 
				main_body_anim.get_animation("Sword/atk2")
				],
			"bath": "Primary attack state/sword/regular",
			"switch_bath": [
				"parameters/Primary switch state/Sword/regular/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Sword/regular/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.6, #How fast the attack is
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			},
		"spear" = {
			"node": $Weapon_hand/Weapons/spear as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 20,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 20,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				main_body_anim.get_animation("Spear/akt1"), #"akt1" matches the typo in the library
				main_body_anim.get_animation("Spear/atk2")
			],
			"bath": "Primary attack state/spear/regular/playback",
			"switch_bath": [
				"parameters/Primary switch state/Sword/regular/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Sword/regular/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.5,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			},
		"axe" = {
			"node": $Weapon_hand/Weapons/axe as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 35,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				main_body_anim.get_animation("Sword/atk1"), 
				main_body_anim.get_animation("Sword/atk2")
				],
			"bath": "Primary attack state/axe/regular/playback",
			"switch_bath": [
				"parameters/Primary switch state/Sword/regular/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Sword/regular/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.15,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.8,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
		},
	},
	"two handing" = { #Holding primary with 2 hands, simple
		"sword" = {
			"node": $"Weapon_hand/Weapons/two handed sword" as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 35,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				main_body_anim.get_animation("Two-hand-Sword/atk1"), 
				main_body_anim.get_animation("Two-hand-Sword/atk2")
				],
			"bath": "Primary attack state/sword/two hand/playback", 
			"switch_bath": [
				"parameters/Primary switch state/Sword/two hand/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Sword/two hand/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 1.0,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				on_two_hand_sword(),
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			#Here are some variables for the secondary action
			"sec_action": func():
				sword_sec_action(),
			"on_parry_hit": func():
				sword_sec_parry(),
			"parry_time": 0.2,
			"parry_end_time": 0.5,
			"parry_end_anim": false,
			"parrying": false,
			"parry_sound_node": $sounds/parry,
			"parry_start_animation": main_body_anim.get_animation("Two-hand-Sword/parry-start"),
			"parry_end_animation": main_body_anim.get_animation("Two-hand-Sword/parry-end"),
			},
		"spear" = {
			"node": $"Weapon_hand/Weapons/two handed spear" as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 30,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				main_body_anim.get_animation("Two-hand-Sword/atk1"), 
				main_body_anim.get_animation("Two-hand-Sword/atk2")
			],
			"bath": "Primary attack state/spear/two hand/playback",
			"switch_bath": [
				"parameters/Primary switch state/Spear/two hand/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Spear/two hand/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.3,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.9,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			#Here are some variables for the secondary action
			"sec_action": func():
				spear_sec_action(),
			},
		"axe" = {
			"node": $"Weapon_hand/Weapons/two handed axe" as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 50,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				main_body_anim.get_animation("Two-hand-Sword/atk1"), 
				main_body_anim.get_animation("Two-hand-Sword/atk2")
			],
			"bath": "Primary attack state/axe/two hand/playback",
			"switch_bath": [
				"parameters/Primary switch state/Axe/two hand/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Axe/two hand/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 1.1,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			#Here are some variables for the secondary action
			"sec_action": func():
				axe_sec_action(),
		},
	},
	"wendigo" = { #Transformation
		"sword" = {
			#"node": $"wendigo-weapon-hand/weapons/wendigo-sword" as Weapon,
			#col box manipulation
			#"col_base_height": 5, #Will be changed by code, so this number means nothing
			#"col_base_radius": 0.8, #Also will be changed by code
			#"lunge_height_mult": 2, #These changes just so it would feel more fair
			#"lunge_radius_mult": 4,
			#"uppercut_height_mult": 4.5,
			#"uppercut_radius_mult": 2,
			#Damage values and multipliers
			#"base_damage": 50,
			#"damage_lunge_mult": 2,
			#"damage_uppercut_mult": 2,
			#Stagger variables
			#"base_stagger": 20,
			#"stagger_lunge_mult": 2,
			#Nodes
			#"anim_tree": wendigo_anim_tree,
			#"sound_node": $sounds/swing,
			#"base_animation": [ #just for getting the length of the animation
				#wendigo_anim.get_animation("two_hand/swing 1"), 
				#wendigo_anim.get_animation("two_hand/swing 2"),
				#],
			#"bath": "Sword-State/regular state/regular atk/",
			#"switch_bath": "switch logic/",
			#"max_combo": 1, #-1 of the actual count (starts from 0)
			#"switch_time": 0.2,
			#"switch_to_base_anim": wendigo_anim.get_animation("switch to primary/Armature"),
			#"switch_to_anim": "switch to/sword",
			#"switch_from_base_anim": wendigo_anim.get_animation("switch from primary/Armature"),
			#"switch_from_anim": "switch from/sword",
			#"cooldown": 1.0,
			# Lunge variables
			#"lunge_speed": 50,
			#"lunge_func": func():
				#basic_lunge(),
			#Uppercut variables
			#"uppercut_func": func():
				#basic_uppercut(),
			#Functions
			#"on_equip": func():
				#pass,
			#"attack": func(): 
				#basic_swing(),
			#"on_cd_end": func():
				#basic_swing_end(),
			#"slam_node": $Slams/two_hand_sword_slam_wave,
			#"on_slam": func():
				#basic_slam(),
			#"on_slam_end": func():
				#basic_on_slam_end(),
			#"sec_action": func():
				#wendigo_sword_sec_action(),
		},
		"spear" = {
			#"node": $"wendigo-weapon-hand/weapons/wendigo-spear" as Weapon,
			#col box manipulation
			#"col_base_height": 5, #Will be changed by code, so this number means nothing
			#"col_base_radius": 0.8, #Also will be changed by code
			#"lunge_height_mult": 2, #These changes just so it would feel more fair
			#"lunge_radius_mult": 4,
			#"uppercut_height_mult": 4.5,
			#"uppercut_radius_mult": 2,
			#Damage values and multipliers
			#"base_damage": 45,
			#"damage_lunge_mult": 2,
			#"damage_uppercut_mult": 2,
			#Stagger variables
			#"base_stagger": 20,
			#"stagger_lunge_mult": 2,
			#Nodes
			#"anim_tree": wendigo_anim_tree,
			#"sound_node": $sounds/swing,
			#"base_animation": [
				#wendigo_anim.get_animation("two_hand/swing 1"), 
				#wendigo_anim.get_animation("two_hand/swing 2"),
			#],
			#"bath": "Spear-State/regular state/regular atk/",
			#"switch_bath": "switch logic/",
			#"max_combo": 1, #-1 of the actual count (starts from 0)
			#"switch_time": 0.3,
			#"switch_to_base_anim": wendigo_anim.get_animation("switch to primary/Armature"),
			#"switch_to_anim": "switch to/spear",
			#"switch_from_base_anim": wendigo_anim.get_animation("switch from primary/Armature"),
			#"switch_from_anim": "switch from/spear",
			#"cooldown": 0.9,
			# Lunge variables
			#"lunge_speed": 50,
			#"lunge_func": func():
				#basic_lunge(),
			#Uppercut variables
			#"uppercut_func": func():
				#basic_uppercut(),
			#Functions
			#"on_equip": func():
				#pass,
			#"attack": func(): 
				#basic_swing(),
			#"on_cd_end": func():
				#basic_swing_end(),
			#"slam_node": $Slams/two_hand_spear_slam_wave,
			#"on_slam": func():
				#basic_slam(),
			#"on_slam_end": func():
				#basic_on_slam_end(),
			#"sec_action": func():
				#wendigo_spear_sec_action(),
		},
		"axe" = {
			#"node": $"wendigo-weapon-hand/weapons/wendigo-axe" as Weapon,
			#col box manipulation
			#"col_base_height": 5, #Will be changed by code, so this number means nothing
			#"col_base_radius": 0.8, #Also will be changed by code
			#"lunge_height_mult": 2, #These changes just so it would feel more fair
			#"lunge_radius_mult": 4,
			#"uppercut_height_mult": 4.5,
			#"uppercut_radius_mult": 2,
			#Damage values and multipliers
			#"base_damage": 69,
			#"damage_lunge_mult": 2,
			#"damage_uppercut_mult": 2,
			#Stagger variables
			#"base_stagger": 20,
			#"stagger_lunge_mult": 2,
			#Nodes
			#"anim_tree": wendigo_anim_tree,
			#"sound_node": $sounds/swing,
			#"base_animation": [ #just for getting the length of the animation
				#wendigo_anim.get_animation("two_hand/swing 1"), 
				#wendigo_anim.get_animation("two_hand/swing 2"),
				#],
			#"bath": "Axe-State/regular state/regular atk/",
			#"switch_bath": "switch logic/",
			#"sec_bath": "Axe-State/regular state/regular atk/",
			#"sec_switch_bath": "switch logic/",
			#"max_combo": 1, #-1 of the actual count (starts from 0)
			#"switch_time": 0.1,
			#"switch_to_base_anim": wendigo_anim.get_animation("switch to primary/Armature"),
			#"switch_to_anim": "switch to/axe",
			#"switch_from_base_anim": wendigo_anim.get_animation("switch from primary/Armature"),
			#"switch_from_anim": "switch from/axe",
			#"cooldown": 1.1,
			# Lunge variables
			#"lunge_speed": 50,
			#"lunge_func": func():
				#basic_lunge(),
			#Uppercut variables
			#"uppercut_func": func():
				#basic_uppercut(),
			#Functions
			#"on_equip": func():
				#pass,
			#"attack": func(): 
				#basic_swing(),
			#"on_cd_end": func():
				#basic_swing_end(),
			#"slam_node": $Slams/two_hand_axe_slam_wave,
			#"on_slam": func():
				#basic_slam(),
			#"on_slam_end": func():
				#basic_on_slam_end(),
			#"sec_action": func():
				#wendigo_axe_sec_action(),
		},
	},
	"special stance" = { #either dual wield or something special
		"sword" = {
			"node": $"Weapon_hand/Weapons/special-sword" as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 25,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				main_body_anim.get_animation("Sword/atk1"), 
				main_body_anim.get_animation("Sword/atk2")
			],
			"bath": "Sword-State/atk state/regular atk/",
			"switch_bath": [
				"parameters/Primary switch state/Sword/special stance/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Sword/special stance/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.7,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			},
		"spear" = {
			"node": $"Weapon_hand/Weapons/special-spear" as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 25,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				main_body_anim.get_animation("Spear/akt1"),
				main_body_anim.get_animation("Spear/atk2"),
			],
			"bath": "Spear-State/atk state/regular atk/",
			"switch_bath": [
				"parameters/Primary switch state/Spear/special stance/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Spear/special stance/switch from/TimeScale/scale"
				],
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.5,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
			},
		"axe" = {
			"node": $"Weapon_hand/Weapons/special-axe" as Weapon,
			#col box manipulation
			"col_base_height": 5, #Will be changed by code, so this number means nothing
			"col_base_radius": 0.8, #Also will be changed by code
			"lunge_height_mult": 2, #These changes just so it would feel more fair
			"lunge_radius_mult": 4,
			"uppercut_height_mult": 4.5,
			"uppercut_radius_mult": 2,
			#Damage values and multipliers
			"base_damage": 25,
			"damage_lunge_mult": 2,
			"damage_uppercut_mult": 2,
			#Stagger variables
			"base_stagger": 20,
			"uplift": 0.1,
			"stagger_lunge_mult": 2,
			"stagger_uppercut_mult": 2,
			"uplift_uppercut_mult": 200,
			#Nodes
			"anim_tree": main_body_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				main_body_anim.get_animation("Sword/atk1")
			],
			"bath": "Axe-State/special stance/regular atk/",
			"switch_bath": [
				"parameters/Primary switch state/Axe/special stance/switch to/TimeScale/scale", 
				"parameters/Primary switch state/Axe/special stance/switch from/TimeScale/scale"
				],
			"max_combo": 0, #-1 of the actual count (starts from 0)
			"switch_time": 0.15,
			"switch_base_anim": [
				main_body_anim.get_animation("Sword/switch-to"), 
				main_body_anim.get_animation("Sword/switch-from")
				],
			"cooldown": 0.8,
			# Lunge variables
			"lunge_speed": 50,
			"lunge_func": func():
				basic_lunge(),
			#Uppercut variables
			"uppercut_func": func():
				basic_uppercut(),
			#Functions
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"damage_func": func():
				basic_primary_damage(),
		},
	},
}
var weapon : Dictionary:
	set(value):
		weapon = value
		weapon["on_equip"].call()
const weapon_index_to_string = ["sword", "spear", "axe"]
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
		if weapon:
			weapon.node.visible = false
		
		_current_weapon = value
		_current_weapon_index = weapon_index_to_string.find(value)
		weapon = weapons[current_state][value]
		attack_cooldown = weapon["cooldown"]
		weapon.node.damage_node.damage = weapon.base_damage
		weapon.node.damage_node.stagger_force = weapon.base_stagger
		weapon.node.damage_node.uplift_force = weapon.uplift
		weapon.col_base_height = weapon.node.col_box.shape.height
		weapon.col_base_radius = weapon.node.col_box.shape.radius
		
		weapon.node.visible = true
		
		set_weapon_anim_speed()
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

#Primary states
var current_state = "normal": #Options: normal, two handing, wendigo, special stance
	set(value):
		last_state = current_state
		current_state = value
		if value != "normal":
			sec_can_atk = false
			sec_can_switch = false
			can_sec_action = true
		else:
			sec_can_atk = true
			sec_can_switch = true
			can_sec_action = false
		
		weapon.node.visible = false
		weapon = weapons[current_state][current_weapon]
		attack_cooldown = weapon["cooldown"]
		weapon.node.visible = true
	
		set_weapon_anim_speed()
var last_state : String = "normal"

# Secondary
var sec_disabled = false:
	set(value):
		sec_disabled = value
		secondary.node.visible = not value
		if (secondaries["hatchet"]["visible"]):
			secondary.node.visible = not value
var parry_slow_value = 0.05 #how much is the time slowed
var parry_slow_duration_divider = 3
var parried = false
var parry_anim = false
var sec_can_atk = true
var sec_can_switch = true
var sec_switching_from = false
var sec_switching_to = false
var sec_switch_index = 0
var sec_attacking = false
@onready var secondaries : Dictionary = {
	"hatchet" = {
		"node": $"secondary-hand/secondaries/hatchet",
		"sound_node": $sounds/parry,
		"base_animation": [main_body_anim.get_animation("Hatchet/throw")],
		"bath": ["Secondary release state/Hatchet/"],
		"cooldown": 5,
		"atk_time": 0.69,
		"can_attack": true,
		"visible": true,
		"switch_time": 0.25,
		"switch_bath": [
			"parameters/Secondary switch state/Hatchet/switch to/TimeScale/scale", 
			"parameters/Secondary switch state/Hatchet/switch from/TimeScale/scale"
			],
		"switch_base_anim": [
			main_body_anim.get_animation("Hatchet/switch-to"),
			main_body_anim.get_animation("Hatchet/switch-from"),
			],
		"switch_anim": ["switch to/hatchet", "switch from/hatchet"],
		#Here are some hatchet specific variables
		"throw_time": 0.2, #when hatchet spawns
		"projectile": preload("res://scenes/Weapons/secondaries/hatchet.tscn"), #the hatchet scene
		"speed": 69, #the speed of the hatchet
		#
		"on_equip": func():
			hatchet_on_equip(),
		"attack": func():
			hatchet_charge(),
		"on_cd_end": func():
			hatchet_cd_back(),
		"on_release": func():
			hatchet_throw(),
	},
	"shield" = {
		"node": $"secondary-hand/secondaries/shield",
		"sound_node": $sounds/parry,
		"bath": ["Secondary release state/Shield/", "Secondary press state/Shield/going block/", "Secondary release state/parried/"],
		"base_animation": [
			main_body_anim.get_animation("Shield/going-from-block"),
			main_body_anim.get_animation("Shield/going-block"),
			main_body_anim.get_animation("Shield/parry")
		],
		"cooldown": 5,
		"atk_time": 0.3, #in this cases amount of time parry lasts and time to put shield back
		"can_attack": true,
		"visible": true,
		"switch_time": 0.25,
		"switch_bath": [
			"parameters/Secondary switch state/Shield/switch to/TimeScale/scale", 
			"parameters/Secondary switch state/Shield/switch from/TimeScale/scale"
			],
		"switch_base_anim": [
			main_body_anim.get_animation("Sword/switch-to"),
			main_body_anim.get_animation("Sword/switch-from"),
		],
		"switch_anim": ["switch to/shield", "switch from/shield"],
		#Here are some shield specific variables
		"blocking": false,
		"parrying": false,
		"stop_block": false,
		"can_atk_weapons": ["spear"], #Weapons that can attack while blocking
		#
		"on_equip": func():
			shield_parry_anim_speed(),
		"attack": func():
			shield_block(),
		"on_cd_end": func():
			pass,
		"on_release": func():
			shield_stop_block_input(),
	},
	"grapple" = {
		"node": $"secondary-hand/secondaries/Grapple",
		"sound_node": $sounds/swing,
		"base_animation": [main_body_anim.get_animation("Grapple/retrive")], #"retrive" matches the typo in the library
		"bath": ["Secondary release state/Grapple/"],
		"cooldown": 0.25,
		"atk_time": 0.69,
		"can_attack": true,
		"visible": true,
		"switch_time": 0.25,
		"switch_bath": [
			"parameters/Secondary switch state/Grapple/switch to/TimeScale/scale", 
			"parameters/Secondary switch state/Grapple/switch from/TimeScale/scale"
			],
		"switch_base_anim": [
			main_body_anim.get_animation("Sword/switch-to"),
			main_body_anim.get_animation("Sword/switch-from"),
			],
		"switch_anim": ["switch to/grapple", "switch from/grapple"],
		# Here are some grapple specific variables for instant flinging
		"projectile": preload("res://scenes/Weapons/secondaries/grapple.tscn"), # Path to projectile
		"speed": 60.0, # The speed of the grapple projectile
		"grappling": false,
		"hit": false,
		"grapple_start_time": 0.3,
		"fling_force": 40.0, 
		"uplift": 0.3,
		"retriving": false,
		"retrival_speed": 15,
		"retrive_time": 0.2,
		"max_distance": 30.0,
		"is_pulling_back": false,
		"can_grapple": true,
		"rope_node": null,
		"active_physical": null,
		"start_pos": Vector3.ZERO,
		#
		"on_equip": func():
			pass,
		"attack": func():
			grapple_start(),
		"on_cd_end": func():
			pass,
		"on_release": func():
			pass,
	}
}
var secondary : Dictionary
const secondary_index_to_string = ["hatchet", "shield", "grapple"]
var _current_secondary_index: int = 0
var current_secondary_index: int:
	set(value):
		_current_secondary_index = value
		current_secondary = secondary_index_to_string[value]
	get:
		return _current_secondary_index
var _current_secondary: String
var current_secondary: String:
	set(value):
		if (secondaries.has(current_secondary)):
			secondary.node.visible = false
		
		_current_secondary = value
		_current_secondary_index = secondary_index_to_string.find(value)
		secondary = secondaries[value]
		
		secondary.node.visible = true
		
		set_secondary_anim_speed()
		secondary.on_equip.call()
	get:
		return _current_secondary
var last_secondary : String

#Parry
var impact_mat: ShaderMaterial
var parry_original_threshold = 0.8
var parry_1_threshold = 0.25
var parry_2_threshold = 0.5

#Wendigo mode
signal wendigo_bar_change
var wendigo_decay_rate = 5.0 #Per second
var wendigo_bar_max = 100
var wendigo_bar = 0:
	set(value):
		if current_state == "wendigo" and value >= wendigo_bar:
			return
		wendigo_bar = clamp(value, 0, wendigo_bar_max)
		emit_signal("wendigo_bar_change")
const wendigo_bar_mult_base = 5
var wendigo_bar_mult = wendigo_bar_mult_base
var last_action : Array[Dictionary] = []
const max_actions = 4
var repetition_count = 0
var max_repetition_count = 1

var can_do_anything := true:
	set(value):
		can_do_anything = value
		can_atk = value
		sec_can_atk = value
		can_switch = value
		sec_can_switch = value
		camera_can_move = value
		movement_enabled = value

func _ready() -> void:
	super._ready()
	global_script.connect("enemy_spawned", Callable(self, "_on_enemy_spawned"))
	global_script._on_level_entered()
	global_script.player = self
	#global_script.connect("paused", Callable(self, "_on_pause")) #When the game is paused
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED) # move mouse = move camera
	current_weapon = "sword"
	current_secondary = "hatchet"
	combo_count = -1 #attack functions adds +1, so it actuly starts at 0
	
	impact_mat = load("res://scenes/Char/main_char.tscn::ShaderMaterial_mkeho")
	impact_mat = impact_mat.duplicate() as ShaderMaterial
	parry_display.material_override = impact_mat

func _physics_process(delta: float) -> void:
	if movement_enabled:
		# Jump 
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_pow
			jumping = true
			jump_timer.start(jump_anim_time)
		
		#getting the direction to walk from camera
		var _dir = Input.get_vector("left", "right", "down_back", "up_forward")
		var forward = -camera_controller.global_transform.basis.z
		forward.y = 0
		forward = forward.normalized()

		var right = camera_controller.global_transform.basis.x
		right.y = 0
		right = right.normalized()

		# Combine input with camera direction
		var move_dir = (_dir.x * right + _dir.y * forward).normalized()
		
		# --- MOMENTUM-PRESERVING MOVEMENT ---
		var current_h_vel = Vector3(velocity.x, 0, velocity.z)
		var target_h_vel = move_dir * speed
		
		if is_on_floor():
			target_h_vel = target_h_vel.slide(get_floor_normal()).normalized() * speed
			current_h_vel = current_h_vel.lerp(target_h_vel, delta * 25)
		else:
			if current_h_vel.length() > speed:
				# Air Drag: Bleed off momentum using your new variable
				current_h_vel = current_h_vel.lerp(target_h_vel, delta * air_momentum_friction) 
			else:
				# Normal mid-air movement
				current_h_vel = current_h_vel.lerp(target_h_vel, delta * air_control)
		
		velocity.x = current_h_vel.x
		velocity.z = current_h_vel.z
		if move_dir.length() > 0.01:
			rotation.y = atan2(move_dir.x, move_dir.z)
	super._physics_process(delta)
	
	# Grapple hook
	if current_secondary == "grapple":
		# Check max distance (69 meters)
		if secondary.grappling and is_instance_valid(secondary.active_physical):
			if secondary.active_physical.global_transform.origin.distance_to(secondary.start_pos) >= secondary.max_distance:
				grapple_retract()
				
		# Handle dynamic retrieval pulling
		if secondary.is_pulling_back and is_instance_valid(secondary.active_physical):
			var target_pos = secondary_hand.global_transform.origin
			var current_distance = secondary.active_physical.global_transform.origin.distance_to(target_pos)
			var pull_dir = secondary.active_physical.global_transform.origin.direction_to(target_pos).normalized()
			
			secondary.active_physical.direction = pull_dir
			
			# SCALE SPEED: 
			var dynamic_speed = max(secondary.speed, current_distance * secondary.retrival_speed)
			secondary.active_physical.speed = dynamic_speed
			
			# Dynamic margin of error
			var catch_margin = max(2.0, dynamic_speed * delta * 1.5)
			
			# Check if it reached the player
			if current_distance < catch_margin:
				secondary.active_physical.queue_free()
				if is_instance_valid(secondary.rope_node):
					secondary.rope_node.queue_free()
					secondary.rope_node = null
					
				secondary.is_pulling_back = false
				secondary.active_physical = null
				secondary.node.visible = true
				grapple_cd_timer.start(secondary.cooldown)
	
	if current_state == "wendigo":
		wendigo_bar -= delta * wendigo_decay_rate
		if wendigo_bar <= 0:
			swap_wendigo()

func _process(delta: float) -> void:
	#_slide_camera_smooth_back_to_origin(delta)
	
	#Fov change and to make sure camera doesn't go where it shouldn't
	var target_fov = fov + clamp(velocity.length(), 0.5, speed)
	camera.fov = lerp(camera.fov, target_fov, delta * 10.0)
	# Update visual rope position
	if current_secondary == "grapple":
		if is_instance_valid(secondary.rope_node):
			var hand_pos = secondary_hand.global_transform.origin
			var hook_pos = secondary.active_physical.global_transform.origin
			var distance = hand_pos.distance_to(hook_pos)
			
			if distance > 0.5:
				secondary.rope_node.global_transform.origin = hand_pos.lerp(hook_pos, 0.5)
				
				# Use a fallback look_at to prevent errors if looking straight up/down
				var up_vec = Vector3.UP
				if abs(secondary.rope_node.global_transform.origin.direction_to(hook_pos).y) > 0.99:
					up_vec = Vector3.FORWARD
					
				secondary.rope_node.look_at(hook_pos, up_vec)
				secondary.rope_node.rotate_object_local(Vector3.RIGHT, PI / 2.0)
				secondary.rope_node.scale = Vector3(1, distance, 1)
	#attacking
	update_lunge()
	#Primary
	if Input.is_action_pressed("attack") and !attacking and can_atk: 
		if can_lunge:
			weapon.lunge_func.call()
			can_lunge = false
		elif can_uppercut:
			weapon.uppercut_func.call()
			can_uppercut = false
		else:
			movement_enabled = false
			velocity = Vector3.ZERO
			add_wendigo_meter({str(current_weapon) + " " + str(current_state) + " attack": wendigo_bar_mult_base})
			weapon["attack"].call()
	#Secondary
	if Input.is_action_pressed("attack secondary") and secondary.can_attack and sec_can_atk and !sec_attacking:
		main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		secondary["attack"].call()
	if Input.is_action_pressed("attack secondary") and can_sec_action:
		weapon["sec_action"].call()
	
	if Input.is_action_just_released("attack secondary") and secondary.can_attack and sec_can_atk:
		secondary["on_release"].call()
	
	#Past this point is camera code, if the camera can move it will continue
	if not camera_can_move or camera_controller.locked_on:
		return

	var look_vec := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down", joystick_deadzone)
	
	if look_vec != Vector2.ZERO:
		camera_controller.rotation.y -= look_vec.x * joy_sens * delta
		camera_controller.rotation.x -= look_vec.y * joy_sens * delta
		camera_controller.rotation.x = clampf(camera_controller.rotation.x, deg_to_rad(cam_clamp_down), deg_to_rad(cam_clamp_up))

func _input(event: InputEvent) -> void:
	#camera input
	if event is InputEventMouseMotion and camera_can_move and !camera_controller.locked_on: 
		camera_controller.rotation.y = (camera_controller.rotation.y - event.relative.x * sens)
		camera_controller.rotation.x = (camera_controller.rotation.x - event.relative.y * sens) 
		camera_controller.rotation.x = clampf(camera_controller.rotation.x, deg_to_rad(cam_clamp_down), deg_to_rad(cam_clamp_up))
	
	#Movement abilities
	if Input.is_action_just_pressed("dash") and can_dash: #dashing
		var input_vec := Input.get_vector("left", "right", "down_back", "up_forward")
		#getting the direction to walk from camera
		var forward = -camera_controller.global_transform.basis.z
		forward.y = 0
		forward = forward.normalized()

		var right = camera_controller.global_transform.basis.x
		right.y = 0
		right = right.normalized()

		# Combine input with camera direction
		var move_dir = (input_vec.x * right + input_vec.y * forward).normalized()
		velocity.x = move_dir.x * dash_speed
		velocity.z = move_dir.z * dash_speed
		velocity.y = camera.rotation.x * dash_speed
		dashing = true
		movement_enabled = false
		dash_timer.start(0.1)
		dash_cooldown_time.start(dash_cooldown)
		can_dash = false
	
	#two hand
	if Input.is_action_just_pressed("two hand") and can_switch and !sec_attacking and !attacking:
		switching_from = true
		sec_switching_from = true
		can_switch = false
		can_atk = false
		sec_can_atk = false
		sec_can_switch = false
		two_hand_from_timer.start(weapon.switch_time)
		
	#Wendigo mode (currently disabled)
	if (Input.is_action_just_pressed("wendigo") and can_switch and !sec_attacking and !attacking) and (wendigo_bar >= wendigo_bar_max or current_state == "wendigo"):
		#swap_wendigo()
		pass
	
	#weapon switching
	#For weapon switching with the keybind
	if event is InputEventKey and event.pressed and can_switch and !attacking:
		if InputMap.event_is_action(event, "equip weapon"):
			var keys = InputMap.action_get_events("equip weapon") # keys is an Array of InputEventKey assigned to the action
			for i in range(keys.size()):
				var mapped_event = keys[i]
				if event.physical_keycode == mapped_event.physical_keycode and i != current_weapon_index:
					main_body_anim_tree.set("parameters/Primary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
					switching_from = true
					can_switch = false
					switch_index = i
					break
	if event is InputEventKey and event.pressed and sec_can_switch and !attacking:
		# Is this key mapped to the "equip_weapon" action?
		if InputMap.event_is_action(event, "equip secondary"):
			var keys = InputMap.action_get_events("equip secondary") # keys is an Array of InputEventKey assigned to the action
			for i in range(keys.size()):
				var mapped_event = keys[i]
				if event.physical_keycode == mapped_event.physical_keycode and i != current_secondary_index:
					main_body_anim_tree.set("parameters/Secondary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
					sec_switching_from = true
					sec_can_switch = false
					sec_switch_index = i
					break
	#For switching with scroll wheel
	if Input.is_action_just_pressed("switch primary") and can_switch and !attacking:
		main_body_anim_tree.set("parameters/Primary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		can_switch = false
		switching_from = true
		switch_index = -1
	if Input.is_action_just_pressed("switch secondary") and sec_can_switch and !sec_attacking:
		main_body_anim_tree.set("parameters/Secondary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		sec_can_switch = false
		sec_switching_from = true
		sec_switch_index = -1

func update_lunge() -> void:
	var input_vec := Input.get_vector("left", "right", "down_back", "up_forward")
	var trackable_num = input_vec.y
	
	#if is_instance_valid(camera_controller.lock_on_main):
		#var to_target: Vector3 = camera_controller.lock_on_main.global_position - camera_controller.global_position
		#var yaw := wrapf(atan2(to_target.x, to_target.z) + PI, -PI, PI)
		#yaw = rad_to_deg(yaw)
		#if abs(yaw) >= lunge_rot_change and abs(yaw) < lunge_rot_change_end:
			#trackable_num = input_vec.x
	
	if trackable_num > joystick_deadzone:
		cur_dir_input = 1
		cur_dir_input_can_null = false
	elif trackable_num < -joystick_deadzone:
		cur_dir_input = 2
		cur_dir_input_can_null = false
	else:
		if cur_dir_input != 0:
			last_dir_input = cur_dir_input #On release, it stores last pressed direction
			movement_direction_delay_timer.stop()
			movement_direction_delay_timer.start(movement_direction_delay)
		cur_dir_input = 0
		if cur_dir_input_can_null:
			last_dir_input = 0
	
	if last_dir_input != 0 and cur_dir_input != 0:
		if last_dir_input == cur_dir_input: #same input pressed twice, enable lunge
			if cur_dir_input == 1:
				movement_direction_delay_timer.stop()
				can_lunge = true
				last_dir_input = 0
				movement_direction_delay_timer.start(movement_direction_delay)
			else: 
				movement_direction_delay_timer.stop()
				can_uppercut = true
				last_dir_input = 0
				movement_direction_delay_timer.start(movement_direction_delay)
		else: #different directions, drop the last direction
			last_dir_input = 0

func set_weapon_anim_speed() -> void:
	for i in weapon["max_combo"] + 1: #setting the secondary atk animation speed
		weapon.anim_tree.set(
			"parameters/" + weapon.bath + "/atk" + str(i+1) + "/TimeScale/scale",
			weapon.base_animation[i].length / attack_cooldown
		) 
	for i in weapon.switch_bath.size(): #Settings switch speed
		weapon.anim_tree.set(
			weapon.switch_bath[i],
			weapon.switch_base_anim[i].length / weapon.switch_time
		)

func set_secondary_anim_speed() -> void:
	for i in range(secondary.bath.size()): #setting the secondary atk animation speed
		main_body_anim_tree.set(
			"parameters/" + secondary.bath[i] + "/TimeScale/scale",
			secondary.base_animation[i].length / secondary.atk_time
		) 
	for i in secondary.switch_bath.size(): #Settings switch speed
		main_body_anim_tree.set(
			secondary.switch_bath[i],
			secondary.switch_base_anim[i].length / secondary.switch_time
		) 

func set_animation_speed() -> void:
	main_body_anim_tree.set("parameters/Movement/Jump/TimeScale/scale", main_body_anim.get("Jump").length / jump_anim_time)

func add_wendigo_meter(action : Dictionary) -> void:
	var action_name = action.keys()[0]
	var found = false
	
	for item in last_action:
		if item.has(action_name):
			found = true
			
			# lower multiplier
			item[action_name] -= 1
			item[action_name] = clamp(item[action_name], 0, INF)
			
			wendigo_bar += item[action_name]
			break
	
	if !found:
		add_wendigo_action(action)
		wendigo_bar += wendigo_bar_mult_base

func add_wendigo_action(action) -> void:
	if !last_action.has(action):
		last_action.push_back(action)
	if last_action.size() > max_actions:
		last_action.pop_front()

func swap_wendigo() -> void:
	var wendigo = false
	if current_state != "wendigo":
		wendigo = true
		current_state = "wendigo"
		main_body.visible = false
		wendigo_body.visible = true
		main_body.visible = false
		wendigo_body.visible = true
		sec_disabled = true
	else:
		current_state = last_state
		main_body.visible = true
		wendigo_body.visible = false
		main_body.visible = true
		wendigo_body.visible = false
		sec_disabled = false
		
	wendigo_shader.visible = wendigo

func connect_parry(_weapon: Node3D) -> void:
	_weapon.damage_node.connect("parried", Callable(self, "_on_parried"))

func equip_weapon(index) -> void:
	current_weapon = weapon_index_to_string[index]

func basic_swing() -> void:
	main_body_anim_tree.set("parameters/Primary attack oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	can_combo_timer.stop() #wouldn't affect atk anim mid animation
	#Combo management
	if combo_count < weapon["max_combo"]: 
		combo_count += 1
	else:
		combo_count = 0
	
	#Sets timers to end atk
	attacking = true
	gravity_enabled = false

func on_weapon_damage() -> void: #called by animationplayer
	weapon.damage_func.call()

func basic_primary_damage() -> void: #For enableing/disabling weapon hitbox
	weapon.node.col_box.disabled = !weapon.node.col_box.disabled

func basic_swing_end() -> void:
	weapon.node.col_box.disabled = true
	gravity_enabled = true

func on_two_hand_sword() -> void:
	#Parry anim speed
	weapon.anim_tree.set(
		"parameters/Sword-State/two hand state/parry/Parry start/TimeScale/scale",
		weapon.parry_start_animation.length / weapon.parry_time
	)
	
	#Parry end anim speed
	weapon.anim_tree.set(
		"parameters/Sword-State/two hand state/parry/Parry end/TimeScale/scale",
		weapon.parry_end_animation.length / weapon.parry_end_time
	)

func sword_sec_action() -> void:
	weapon.parrying = true
	can_sec_action = false
	add_to_group("parry")
	main_body_anim_tree.set("parameters/Primary sec action oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func sword_sec_parry() -> void:
	can_sec_action = true

func spear_sec_action() -> void:
	pass

func axe_sec_action() -> void:
	pass

func play_primary_sound_effect() -> void:
	weapon.sound_node.play()

func play_secondary_sound_effect() -> void:
	secondary.sound_node.play()

func wendigo_sword_sec_action() -> void:
	pass

func wendigo_spear_sec_action() -> void:
	pass

func wendigo_axe_sec_action() -> void:
	pass

func hatchet_charge() -> void:
	sec_attacking = true

func hatchet_throw() -> void:
	main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	add_wendigo_meter({str(current_secondary) + " attack": wendigo_bar_mult_base})
	secondaries[current_secondary].can_attack = false
	last_secondary = current_secondary
	can_sec_atk_timer.start(secondary["cooldown"])
	secondary_atk_timer.start(secondary["atk_time"])

func on_hatchet_throw() -> void:
	secondary.node.visible = false
	secondaries["hatchet"]["visible"] = false
	
	
	var projectile_scene: PackedScene = secondary["projectile"]
	var target_point: Vector3
	
	if not camera_controller.lock_on_targets.is_empty():
		var target = camera_controller.lock_on_main
		target_point = target.global_position + Vector3(0, target.height / 2.0, 0)
	else:
		# Raycast, center of the screen
		var dir = -camera.global_transform.basis.z.normalized()
		if ray.is_colliding() and ray.global_position.distance_to(ray.get_collision_point()) >= 2.0:
			target_point = ray.get_collision_point()
		else:
			target_point = ray.global_position + (dir * 50.0)
			
	var throw_dir = secondary_hand.global_transform.origin.direction_to(target_point).normalized()
	
	# Actuly spawn it
	var hatchet = projectile_scene.instantiate()
	hatchet.parent = self
	get_tree().current_scene.add_child(hatchet)
	
	# Place at hand
	hatchet.global_transform.origin = secondary_hand.global_transform.origin
	hatchet.look_at(hatchet.global_transform.origin + throw_dir, Vector3.UP)
	
	hatchet.direction = throw_dir
	hatchet.speed = secondary["speed"]
	hatchet.thrown = true
	hatchet.visible = true
	hatchet.col_box.disabled = false 
	
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func hatchet_cd_back() -> void:
	if (current_secondary == "hatchet") and !sec_disabled:
		secondary["node"].visible = true
	secondaries["hatchet"]["visible"] = true
	secondaries["hatchet"].can_attack = true

func hatchet_on_equip() -> void:
	if !secondaries["hatchet"]["visible"]:
		secondary.node.visible = false

func shield_block() -> void:
	if !secondary.blocking and !sec_attacking:
		add_to_group("parry")
		secondary.parrying = true
	sec_attacking = true
	
	if !secondary.can_atk_weapons.has(current_weapon):
		can_atk = false
	else:
		can_atk = true

func shield_stop_block_input() -> void:
	if secondary.parrying:
		secondary.stop_block = true
	else:
		remove_from_group("block")
		main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		secondary.blocking = false

func shield_parry_anim_speed() -> void:
	pass

func _on_enemy_spawned(enemy) -> void:
	connect_parry(enemy.weapon)

func _on_parried() -> void:
	sec_can_switch = false
	parried = true
	parry_anim = true
	parry_display.visible = true
	Engine.time_scale = parry_slow_value
	parry_timer.start(parry_slow_value/parry_slow_duration_divider)
	parry_anim_timer.start(main_body_anim.get_animation("shield parry").length)
	if can_sec_action: #primary secondary action
		weapon.parry_sound_node.play()
		
	else: 
		main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
		main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		secondary.sound_node.play()

func end_parry() -> void:
	sec_can_switch = true
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	remove_from_group("parry")

func end_block() -> void:
	secondary.blocking = false
	secondary.stop_block = false
	remove_from_group("block")
	main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func grapple_start() -> void:
	if !secondary.grappling and secondary.can_grapple:
		sec_attacking = true
		secondary.grappling = true
		var projectile_scene: PackedScene = secondary["projectile"]
		
		var target_point: Vector3
		
		# --- 1. DETERMINE TARGET POINT ---
		if not camera_controller.lock_on_targets.is_empty():
			# Lock-on target found, aim for center of mass
			var target = camera_controller.lock_on_main
			target_point = target.global_position + Vector3(0, target.height / 2.0, 0)
		else:
			# Fallback: Raycast aiming
			var dir = -camera.global_transform.basis.z.normalized()
			if ray.is_colliding() and ray.global_position.distance_to(ray.get_collision_point()) >= 2.0:
				target_point = ray.get_collision_point()
			else:
				target_point = ray.global_position + (dir * 50.0)
				
		# --- 2. CALCULATE THROW DIRECTION ---
		var throw_dir = secondary_hand.global_transform.origin.direction_to(target_point).normalized()
		
		# --- 3. SPAWN SINGLE PROJECTILE ---
		var grapple_hook = projectile_scene.instantiate()
		grapple_hook.parent = self
		get_tree().current_scene.add_child(grapple_hook)
		
		# Place at hand and aim
		grapple_hook.global_transform.origin = secondary_hand.global_transform.origin
		grapple_hook.look_at(grapple_hook.global_transform.origin + throw_dir, Vector3.UP)
		
		# Apply variables
		grapple_hook.direction = throw_dir
		grapple_hook.speed = secondary["speed"]
		grapple_hook.thrown = true
		
		# Both visible and physical now
		grapple_hook.visible = true
		grapple_hook.col_box.disabled = false 
		
		if "visual_node" in grapple_hook:
			grapple_hook.visual_node = grapple_hook
			
		grapple_hook.connect("hit", Callable(self, "_on_grapple_hit"))
		
		secondary.can_grapple = false
		secondary.node.visible = false
		
		# --- STORE TRACKING VARIABLES ---
		# Point both variables to the same node so your rope update logic doesn't break
		secondary.active_physical = grapple_hook
		secondary.start_pos = secondary_hand.global_transform.origin
		
		# --- CREATE THE ROPE ---
		var rope = MeshInstance3D.new()
		var cyl_mesh = CylinderMesh.new()
		cyl_mesh.top_radius = 0.015 # Thickness of the rope
		cyl_mesh.bottom_radius = 0.015
		cyl_mesh.height = 1.0
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.1, 0.1)
		cyl_mesh.material = mat
		
		rope.mesh = cyl_mesh
		get_tree().current_scene.add_child(rope)
		secondary.rope_node = rope

func grapple_retract() -> void:
	if secondary.grappling or secondary.is_pulling_back:
		main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		secondary.grappling = false
		secondary.is_pulling_back = true # Start physical return
		main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		secondary.retriving = true       # Trigger animation
		secondary.hit = false
		secondary.active_physical.col_box.set_deferred("disabled", true)
		# Turn your retrieve timer back on so the animation state resets properly
		grapple_retrive_timer.start(secondary.retrive_time)

func _on_death() -> void:
	ui_root.visible = false
	death_screen.visible = true
	can_do_anything = false
	global_script.emit_signal("player_died", self)
	global_script.player_dead()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE) # move mouse = move camera

func _on_grapple_hit(collider: Node3D) -> void:
	secondary.hit = true
	
	# Only do the pulling/flinging math if it's an actual enemy character
	if collider.is_in_group("enemy") and collider is CharacterBody3D:
		var enemy_weight = 50.0
		if "weight" in collider:
			enemy_weight = collider.weight
			
		var larger_weight = max(weight, enemy_weight)
		var smaller_weight = max(min(weight, enemy_weight), 0.1) 
		var ratio = larger_weight / smaller_weight
		var multiplier = 1.0 + ((ratio - 1.0) * 0.5)
		
		var current_force = secondary.fling_force * multiplier
		var current_uplift = secondary.uplift * multiplier
		
		if enemy_weight < weight:
			var pull_dir = collider.global_position.direction_to(global_position).normalized()
			pull_dir.y += current_uplift
			collider.velocity = pull_dir.normalized() * current_force
		else:
			var fling_dir = global_position.direction_to(collider.global_position).normalized()
			fling_dir.y += current_uplift 
			velocity = fling_dir.normalized() * current_force

	# --- START RETRIEVING THE HOOK ---
	grapple_retract()

func basic_lunge() -> void:
	attacking = true
	movement_enabled = false
	velocity = Vector3.ZERO
	main_body_anim_tree.set("parameters/Lunge oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	weapon.node.damage_node.damage = weapon.base_damage * weapon.damage_lunge_mult
	weapon.node.damage_node.stagger_force = weapon.base_stagger * weapon.stagger_lunge_mult
	weapon.node.col_box.shape.height = weapon.col_base_height * weapon.lunge_height_mult
	weapon.node.col_box.shape.radius = weapon.col_base_radius * weapon.lunge_radius_mult

func apply_lunge_speed() -> void:
	var move_dir : Vector3
	var input_vec := Input.get_vector("left", "right", "down_back", "up_forward")
	var forward = -camera_controller.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	
	var right = camera_controller.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	
	var input_move_dir = (input_vec.x * right + input_vec.y * forward)
	
	# If no input (released key), use player's current facing direction
	if input_move_dir.length() < 0.01:
		move_dir = global_transform.basis.z
		move_dir.y = 0
		move_dir = move_dir.normalized()
	else:
		move_dir = input_move_dir.normalized()
		look_at(global_position - move_dir, Vector3.UP)
	
	velocity.x = move_dir.x * weapon.lunge_speed
	velocity.z = move_dir.z * weapon.lunge_speed
	velocity.y = camera.rotation.x * dash_speed
	
	on_weapon_damage()

func finish_lunge() -> void:
	attacking = false
	movement_enabled = true
	velocity = Vector3.ZERO
	main_body_anim_tree.set("parameters/Lunge oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	weapon.node.damage_node.damage = weapon.base_damage
	weapon.node.damage_node.stagger_force = weapon.base_stagger
	weapon.node.col_box.shape.height = weapon.col_base_height
	weapon.node.col_box.shape.radius = weapon.col_base_radius
	on_weapon_damage()

func basic_uppercut() -> void:
	attacking = true
	movement_enabled = false
	rotate_y(PI)
	velocity = Vector3.ZERO
	weapon.node.damage_node.damage = weapon.base_damage * weapon.damage_uppercut_mult
	weapon.node.damage_node.stagger_force = weapon.base_stagger * weapon.stagger_uppercut_mult
	weapon.node.damage_node.uplift_force = weapon.uplift * weapon.uplift_uppercut_mult
	weapon.node.col_box.shape.height = weapon.col_base_height * weapon.uppercut_height_mult
	weapon.node.col_box.shape.radius = weapon.col_base_radius * weapon.uppercut_radius_mult
	main_body_anim_tree.set("parameters/Uppercut oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func apply_uppercut_speed() -> void:
	velocity.y = weapon.uplift * weapon.uplift_uppercut_mult
	
	on_weapon_damage()

func finish_uppercut() -> void:
	attacking = false
	movement_enabled = true
	velocity.y = 0
	main_body_anim_tree.set("parameters/Uppercut oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	weapon.node.damage_node.damage = weapon.base_damage
	weapon.node.damage_node.stagger_force = weapon.base_stagger
	weapon.node.damage_node.uplift_force = weapon.uplift
	weapon.node.col_box.shape.height = weapon.col_base_height
	weapon.node.col_box.shape.radius = weapon.col_base_radius
	on_weapon_damage()

func primary_attack_end() -> void:
	can_combo_timer.start(combo_end)
	attacking = false
	movement_enabled = true
	main_body_anim_tree.set("parameters/Primary attack oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	weapon["on_cd_end"].call()

func switch_to_end() -> void:
	switching_to = false
	main_body_anim_tree.set("parameters/Primary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	can_switch = true

func switch_from_end() -> void:
	switching_from = false
	if switch_index >= 0:
		equip_weapon(switch_index)
	else:
		if current_weapon_index >= (weapon_index_to_string.size()-1):
			current_weapon_index = 0
		else:
			current_weapon_index += 1
	switching_to = true

func sec_switch_to_end() -> void:
	main_body_anim_tree.set("parameters/Secondary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	sec_switching_to = false
	sec_can_switch = true

func sec_switch_from_end() -> void:
	sec_switching_from = false
	if sec_switch_index >= 0:
		current_secondary_index = sec_switch_index
	else:
		if current_secondary_index >= (secondary_index_to_string.size()-1):
			current_secondary_index = 0
		else:
			current_secondary_index += 1
	sec_switching_to = true

func shield_start_block() -> void:
	secondary.parrying = false
	remove_from_group("parry")
	if secondary.stop_block and !parry_anim:
		end_block()
	else:
		add_to_group("block")
		secondary.blocking = true

func shield_stop_block() -> void:
	sec_attacking = false
	can_atk = true
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func parry_impact_end() -> void:
	Engine.time_scale = 1
	parried = false
	parry_display.visible = false

	if impact_mat:
		impact_mat.set_shader_parameter("threshold", parry_original_threshold)

func _on_combo_end_timeout() -> void:
	combo_count = -1 #just to end combo, combo 0 is first attack

func _on_secondary_atk_timeout() -> void:
	sec_attacking = false

func _on_can_secondary_atk_timeout() -> void:
	secondaries[last_secondary]["on_cd_end"].call()

func _on_dash_timer_timeout() -> void:
	velocity = Vector3(0.0, 0.0, 0.0) #reset momentum after dash
	dashing = false
	movement_enabled = true

func _on_dash_cooldown() -> void:
	can_dash = true

func _on_two_hand_to_timeout() -> void:
	switching_to = false
	sec_switching_to = false
	can_atk = true
	can_switch = true

func _on_two_hand_from_timeout() -> void:
	if current_state == "two handing":
		current_state = "normal"
	else:
		current_state = "two handing"
	sec_disabled = not sec_disabled
	switching_to = true
	switching_from = false
	sec_switching_to = true
	sec_switching_from = false
	two_hand_to_timer.start(weapon.switch_time)

func _on_parry_anim_timer_timeout() -> void:
	parry_anim = false
	sec_attacking = false
	can_atk = true
	remove_from_group("block")

func _on_grapple_retrived_timeout() -> void:
	secondary.can_grapple = false
	secondary.retriving = false
	sec_attacking = false
	grapple_cd_timer.start(secondary.cooldown)
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func _on_grapple_cd_timeout() -> void:
	secondary.can_grapple = true

func two_hand_sword_parry() -> void:
	remove_from_group("parry")
	weapon.parrying = false
	weapon.parry_end_anim = true
	can_sec_action = true

func two_hand_sword_parry_end() -> void:
	weapon.parry_end_anim = false
	can_sec_action = true
	main_body_anim_tree.set("parameters/Primary sec action oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func _on_jump_timer_timeout() -> void:
	jumping = false

func _on_movement_direction_delay_timeout() -> void:
	cur_dir_input_can_null = true
	if can_lunge:
		can_lunge = false
