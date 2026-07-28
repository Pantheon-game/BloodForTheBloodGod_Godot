extends Entity
class_name Player

@export_group("Timers")
@export var dash_timer : Timer
@export var dash_cooldown_time : Timer
@export var attack_timer : Timer
@export var damage_timer : Timer #when primary hitbox actuly becomes enabled
@export var can_combo_timer : Timer
@export var switch_to_timer : Timer
@export var switch_from_timer : Timer
@export var sec_switch_to_timer : Timer
@export var sec_switch_from_timer : Timer
@export var secondary_atk_timer : Timer
@export var can_sec_atk_timer : Timer
@export var hatchet_throw_timer : Timer
@export var shield_start_block_timer : Timer
@export var shield_stop_block_timer : Timer
@export var parry_timer : Timer
@export var parry_anim_timer : Timer
@export var two_hand_to_timer : Timer
@export var two_hand_from_timer : Timer
@export var slam_recover_timer : Timer
@export var grapple_retrive_timer : Timer
@export var grapple_cd_timer : Timer
@export var two_hand_sword_parry_timer : Timer
@export var two_hand_sword_parry_end_timer : Timer
@export var jump_timer : Timer

@export_group("Shaders")
@export var wendigo_shader : MeshInstance3D

@export_group("Body parts")
@export var weapon_hand : Node3D
@export var secondary_hand : Node3D
@export var hands : Node3D
@export var wendigo_hands : Node3D
@export var head : Node3D
@export var wendigo_head : Node3D
@export var main_body : Node3D
@export var wendigo_body : Node3D

@export_group("Animation")
@export var main_body_anim_tree : AnimationTree
@export var weapon_hand_anim : AnimationPlayer
@export var weapon_hand_anim_tree : AnimationTree
@export var secondary_hand_anim : AnimationPlayer
@export var secondary_hand_anim_tree : AnimationTree
@export var wendigo_weapon_hand : Node3D
@export var wendigo_weapon_hand_anim : AnimationPlayer
@export var wendigo_weapon_hand_anim_tree : AnimationTree
@export var wendigo_secondary_hand_anim_tree : AnimationTree

@export_group("Momentum Settings")
@export var ground_momentum_friction := 5.0
@export var air_momentum_friction := 2.0 

@export_group("UI")
@export var ui_root : Control
@export var death_screen : Control

@export_group("Other")
@export var camera : Camera3D
@export var camera_arm : SpringArm3D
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
var jump_pow := 8.0
var jump_anim_time = 0.28
var jumping = false

#Camera
var camera_can_move = true
var sens := 0.002
const cam_clamp_down := -75
const cam_clamp_up := 90
var fov := 90
const fov_mult := 1.5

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
			"node": $Weapon_hand/Weapons/sword,
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("sword_atk/Armature"), 
				weapon_hand_anim.get_animation("sword_atk_2/Armature")
				],
			"bath": "Sword-State/atk state/regular atk/",
			"switch_bath": "Sword-State/switch logic/",
			"sec_bath": "Other-State/sword/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/single",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/single",
			"cooldown": 0.7,
			"damage_start": 0.2,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/sword_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			},
		"spear" = {
			"node": $Weapon_hand/Weapons/spear,
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				weapon_hand_anim.get_animation("spear_attack_0/Armature"),
				weapon_hand_anim.get_animation("spear_attack_1/Armature"),
			],
			"bath": "Spear-State/atk state/regular atk/",
			"switch_bath": "Spear-State/switch logic/",
			"sec_bath": "Other-State/sword/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/single",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/single",
			"cooldown": 0.5,
			"damage_start": 0.15,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/spear_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			},
		"axe" = {
			"node": $Weapon_hand/Weapons/axe,
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("sword_atk/Armature"), 
				weapon_hand_anim.get_animation("sword_atk_2/Armature")
				],
			"bath": "Axe-State/atk state/regular atk/",
			"switch_bath": "Axe-State/switch logic/",
			"sec_bath": "Other-State/sword/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.15,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/single",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/single",
			"cooldown": 0.8,
			"damage_start": 0.25,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/axe_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			},
		},
	"two handing" = { #Holding primary with 2 hands, simple
		"sword" = {
			"node": $"Weapon_hand/Weapons/two handed sword",
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("two_hand/swing 1"), 
				weapon_hand_anim.get_animation("two_hand/swing 2"),
				],
			"bath": "Sword-State/two hand state/regular atk/",
			"switch_bath": "Sword-State/switch logic/",
			"sec_bath": "Other-State/sword/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/double",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/double",
			"cooldown": 1.0,
			"damage_start": 0.4,
			"on_equip": func():
				on_two_hand_sword(),
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/two_hand_sword_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			#Here are some variables for the secondary action
			"sec_action": func():
				sword_sec_action(),
			"parry_time": 0.2,
			"parry_end_time": 0.5,
			"parry_end_anim": false,
			"parrying": false,
			"parry_start_animation": weapon_hand_anim.get_animation("two_hand/parry start"),
			"parry_end_animation": weapon_hand_anim.get_animation("two_hand/parry end"),
		},
		"spear" = {
			"node": $"Weapon_hand/Weapons/two handed spear",
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				weapon_hand_anim.get_animation("two_hand/swing 1"), 
				weapon_hand_anim.get_animation("two_hand/swing 2"),
			],
			"bath": "Spear-State/two hand state/regular atk/",
			"switch_bath": "Spear-State/switch logic/",
			"sec_bath": "Other-State/spear/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.3,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/double",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/double",
			"cooldown": 0.9,
			"damage_start": 0.25,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/two_hand_spear_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			#Here are some variables for the secondary action
			"sec_action": func():
				spear_sec_action(),
		},
		"axe" = {
			"node": $"Weapon_hand/Weapons/two handed axe",
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("two_hand/swing 1"), 
				weapon_hand_anim.get_animation("two_hand/swing 2"),
				],
			"bath": "Axe-State/two hand state/regular atk/",
			"switch_bath": "Axe-State/switch logic/",
			"sec_bath": "Other-State/axe/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/double",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/double",
			"cooldown": 1.1,
			"damage_start": 0.3,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/two_hand_axe_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			#Here are some variables for the secondary action
			"sec_action": func():
				axe_sec_action(),
			},
		},
	"wendigo" = { #Transformation
		"sword" = {
			"node": $"wendigo-weapon-hand/weapons/wendigo-sword",
			"anim_tree": wendigo_weapon_hand_anim_tree,
			"sec_anim_tree": wendigo_secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("two_hand/swing 1"), 
				weapon_hand_anim.get_animation("two_hand/swing 2"),
				],
			"bath": "Sword-State/regular state/regular atk/",
			"switch_bath": "switch logic/",
			"sec_bath": "Sword-State/regular state/regular atk/",
			"sec_switch_bath": "switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/sword",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/sword",
			"cooldown": 1.0,
			"damage_start": 0.4,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/two_hand_sword_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			"sec_action": func():
				wendigo_sword_sec_action(),
		},
		"spear" = {
			"node": $"wendigo-weapon-hand/weapons/wendigo-spear",
			"anim_tree": wendigo_weapon_hand_anim_tree,
			"sec_anim_tree": wendigo_secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				weapon_hand_anim.get_animation("two_hand/swing 1"), 
				weapon_hand_anim.get_animation("two_hand/swing 2"),
			],
			"bath": "Spear-State/regular state/regular atk/",
			"switch_bath": "switch logic/",
			"sec_bath": "Spear-State/regular state/regular atk/",
			"sec_switch_bath": "switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.3,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/spear",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/spear",
			"cooldown": 0.9,
			"damage_start": 0.25,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/two_hand_spear_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			"sec_action": func():
				wendigo_spear_sec_action(),
		},
		"axe" = {
			"node": $"wendigo-weapon-hand/weapons/wendigo-axe",
			"anim_tree": wendigo_weapon_hand_anim_tree,
			"sec_anim_tree": wendigo_secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("two_hand/swing 1"), 
				weapon_hand_anim.get_animation("two_hand/swing 2"),
				],
			"bath": "Axe-State/regular state/regular atk/",
			"switch_bath": "switch logic/",
			"sec_bath": "Axe-State/regular state/regular atk/",
			"sec_switch_bath": "switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/axe",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/axe",
			"cooldown": 1.1,
			"damage_start": 0.3,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/two_hand_axe_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			"sec_action": func():
				wendigo_axe_sec_action(),
			},
		},
	"special stance" = { #either dual wield or something special
		"sword" = {
			"node": $"Weapon_hand/Weapons/special-sword",
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("sword_atk/Armature"), 
				weapon_hand_anim.get_animation("sword_atk_2/Armature")
				],
			"bath": "Sword-State/atk state/regular atk/",
			"switch_bath": "Sword-State/switch logic/",
			"sec_bath": "Other-State/sword/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.1,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/single",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/single",
			"cooldown": 0.7,
			"damage_start": 0.2,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/sword_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			},
		"spear" = {
			"node": $"Weapon_hand/Weapons/special-spear",
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [
				weapon_hand_anim.get_animation("spear_attack_0/Armature"),
				weapon_hand_anim.get_animation("spear_attack_1/Armature"),
			],
			"bath": "Spear-State/atk state/regular atk/",
			"switch_bath": "Spear-State/switch logic/",
			"sec_bath": "Other-State/sword/two hand/regular atk/",
			"sec_switch_bath": "Other-State/switch logic/",
			"max_combo": 1, #-1 of the actual count (starts from 0)
			"switch_time": 0.2,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/single",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/single",
			"cooldown": 0.5,
			"damage_start": 0.15,
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/spear_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
			},
		"axe" = {
			"node": $"Weapon_hand/Weapons/special-axe",
			"anim_tree": weapon_hand_anim_tree,
			"sec_anim_tree": secondary_hand_anim_tree,
			"sound_node": $sounds/swing,
			"base_animation": [ #just for getting the length of the animation
				weapon_hand_anim.get_animation("special-axe/attack")
				],
			"bath": "Axe-State/special stance/regular atk/",
			"switch_bath": "Axe-State/switch logic/",
			"max_combo": 0, #-1 of the actual count (starts from 0)
			"switch_time": 0.15,
			"switch_to_base_anim": weapon_hand_anim.get_animation("switch_to_primary/Armature"),
			"switch_to_anim": "switch to/special",
			"switch_from_base_anim": weapon_hand_anim.get_animation("switch_from_primary/Armature"),
			"switch_from_anim": "switch from/special",
			"cooldown": 0.8,
			"damage_start": [[0.2, 0.4]],
			"on_equip": func():
				pass,
			"attack": func(): 
				basic_swing(),
			"on_cd_end": func():
				basic_swing_end(),
			"slam_node": $Slams/axe_slam_wave,
			"on_slam": func():
				basic_slam(),
			"on_slam_end": func():
				basic_on_slam_end(),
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
		
		weapon.node.visible = true
		
		#set_weapon_anim_speed()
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
	
		#set_weapon_anim_speed()
var last_state : String = "normal"

# Secondary
var sec_disabled = false:
	set(value):
		sec_disabled = value
		secondary.node.visible = not value
		if (secondaries["hatchet"]["visible"]):
			secondary.node.visible = not value
var parry_slow_value = 0.05 #how much is the time slowed
var parry_slow_duration_divider = 4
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
		"base_animation": [secondary_hand_anim.get_animation("hatchet-throw/Armature")],
		"bath": "Secondary-State/Hatchet-State/regular atk/",
		"animation": ["hatchet throw"],
		"cooldown": 5,
		"atk_time": 0.69,
		"can_attack": true,
		"visible": true,
		"switch_time": 0.25,
		"switch_bath": "Secondary-State/switch logic/",
		"switch_base_anim": [
			secondary_hand_anim.get_animation("switch_to_secondary/Armature"),
			secondary_hand_anim.get_animation("switch_from_secondary/Armature"),
			],
		"switch_anim": ["switch to/hatchet", "switch from/hatchet"],
		#Here are some hatchet specific variables
		"throw_time": 0.2, #when hatchet spawns
		"projectile": preload("res://scenes/Weapons/secondaries/hatchet.tscn"), #the hatchet scene
		"speed": 69, #the speed of the hatchet
		#
		"on_equip": func():
			pass,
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
		"bath": "Secondary-State/Shield-State/regular atk/",
		"base_animation": [
			secondary_hand_anim.get_animation("shield_going_block/Armature"),
			secondary_hand_anim.get_animation("shield_going_from_block/Armature")
			],
		"animation": ["shield going block", "shield stop block"],
		"cooldown": 5,
		"atk_time": 0.3, #in this cases amount of time parry lasts and time to put shield back
		"can_attack": true,
		"visible": true,
		"switch_time": 0.25,
		"switch_bath": "Secondary-State/switch logic/",
		"switch_base_anim": [
			secondary_hand_anim.get_animation("switch_to_secondary/Armature"),
			secondary_hand_anim.get_animation("switch_from_secondary/Armature"),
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
			shield_stop_block(),
	},
	"grapple" = {
		"node": $"secondary-hand/secondaries/Grapple",
		"sound_node": $sounds/swing,
		"base_animation": [secondary_hand_anim.get_animation("grapple/launch")],
		"bath": "Secondary-State/Grapple-State/regular atk/",
		"animation": ["hatchet throw"], # Make sure this points to the right animation if needed
		"cooldown": 0.25,
		"atk_time": 0.69,
		"can_attack": true,
		"visible": true,
		"switch_time": 0.25,
		"switch_bath": "Secondary-State/switch logic/",
		"switch_base_anim": [
			secondary_hand_anim.get_animation("switch_to_secondary/Armature"),
			secondary_hand_anim.get_animation("switch_from_secondary/Armature"),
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
		"active_visual": null,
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
		
		#set_secondary_anim_speed()
		secondary.on_equip.call()
	get:
		return _current_secondary
var last_secondary : String

#Parry
var impact_mat: ShaderMaterial
var parry_original_threshold = 0.5
var parry_1_threshold = 0.01
var parry_2_threshold = 0.3

#Slam 
var slam_dir = Vector3.DOWN #Just to set the variable, also nice if setting the dir doesn't work
var slamming = false
var slam_recovering = false
var slam_speed = 96.0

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
	#get_tree().debug_collisions_hint = true #makes hitboxes visible
	global_script.connect("enemy_spawned", Callable(self, "_on_enemy_spawned")) #when enemy spawns it triggers the function
	global_script._on_level_entered()
	global_script.player = self
	#global_script.connect("paused", Callable(self, "_on_pause")) #When the game is paused
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED) # move mouse = move camera
	current_weapon = "sword"
	current_secondary = "hatchet"
	combo_count = -1 #just so that combo doesn't start at second anim
	
	impact_mat = load("res://scenes/Char/main_char.tscn::ShaderMaterial_mkeho")
	impact_mat = impact_mat.duplicate() as ShaderMaterial
	parry_display.material_override = impact_mat

func _physics_process(delta: float) -> void:
	#print_primary_animation_state()
	if slamming: #Touch floor = slam finishes
		if is_on_floor():
			slamming = false
			slam_recovering = true
			slam_recover_timer.start(0.5);
			velocity = Vector3.ZERO
			slam_finish()
		else:
			move_and_slide()
	
	if movement_enabled:
		# Jump 
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_pow
			jumping = true
			jump_timer.start(jump_anim_time)
		
		#getting the direction to walk from camera
		var _dir = Input.get_vector("left", "right", "down_back", "up_forward")
		var forward = -camera_arm.global_transform.basis.z
		forward.y = 0
		forward = forward.normalized()

		var right = camera_arm.global_transform.basis.x
		right.y = 0
		right = right.normalized()

		# Combine input with camera direction
		var move_dir = (_dir.x * right + _dir.y * forward).normalized()
		
		# --- MOMENTUM-PRESERVING MOVEMENT ---
		var current_h_vel = Vector3(velocity.x, 0, velocity.z)
		var target_h_vel = move_dir * speed
		
		if is_on_floor():
			target_h_vel = target_h_vel.slide(get_floor_normal()).normalized() * speed
		
		if not dashing:
			if is_on_floor():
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
		
		if Input.is_action_just_pressed("dash") and can_dash: #dashing
			velocity.x = move_dir.x * dash_speed
			velocity.z = move_dir.z * dash_speed
			velocity.y = camera.rotation.x * dash_speed
			dashing = true
			dash_timer.start(0.1)
			dash_cooldown_time.start(dash_cooldown)
			can_dash = false
		
		super._physics_process(delta)
	
		# Grapple hook
	
	if current_secondary == "grapple":
		# Check max distance (69 meters)
		if secondary.grappling and is_instance_valid(secondary.active_physical):
			if secondary.active_physical.global_transform.origin.distance_to(secondary.start_pos) >= secondary.max_distance:
				grapple_retract()
				
		# Handle dynamic retrieval pulling
		if secondary.is_pulling_back and is_instance_valid(secondary.active_physical) and is_instance_valid(secondary.active_visual):
			var target_pos = secondary_hand.global_transform.origin
			var current_distance = secondary.active_physical.global_transform.origin.distance_to(target_pos)
			var pull_dir = secondary.active_physical.global_transform.origin.direction_to(target_pos).normalized()
			
			secondary.active_physical.direction = pull_dir
			secondary.active_visual.direction = pull_dir
			
			# SCALE SPEED: 
			var dynamic_speed = max(secondary.speed, current_distance * secondary.retrival_speed)
			secondary.active_physical.speed = dynamic_speed
			secondary.active_visual.speed = dynamic_speed
			
			# Dynamic margin of error
			var catch_margin = max(2.0, dynamic_speed * delta * 1.5)
			
			# Check if it reached the player
			if current_distance < catch_margin:
				secondary.active_physical.queue_free()
				secondary.active_visual.queue_free()
				if is_instance_valid(secondary.rope_node):
					secondary.rope_node.queue_free()
					secondary.rope_node = null
					
				secondary.is_pulling_back = false
				secondary.active_physical = null
				secondary.active_visual = null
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
		if is_instance_valid(secondary.rope_node) and is_instance_valid(secondary.active_visual):
			var hand_pos = secondary_hand.global_transform.origin
			var hook_pos = secondary.active_visual.global_transform.origin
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
	#Primary
	if Input.is_action_pressed("attack") and !attacking and can_atk: 
		add_wendigo_meter({str(current_weapon) + " " + str(current_state) + " attack": wendigo_bar_mult_base})
		weapon["attack"].call()
	#Secondary
	if Input.is_action_pressed("attack secondary") and secondary.can_attack and sec_can_atk:
		if !sec_attacking:
			main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		secondary["attack"].call()
	if Input.is_action_pressed("attack secondary") and can_sec_action:
		weapon["sec_action"].call()
	
	if Input.is_action_just_released("attack secondary") and secondary.can_attack and sec_can_atk:
		secondary["on_release"].call()
		main_body_anim_tree.set("parameters/Secondary press oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func _input(event: InputEvent) -> void:
	#camera input
	if event is InputEventMouseMotion and camera_can_move: 
		camera_arm.rotation.y = (camera_arm.rotation.y - event.relative.x * sens)
		camera_arm.rotation.x = (camera_arm.rotation.x - event.relative.y * sens) 
		camera_arm.rotation.x = clampf(camera_arm.rotation.x, deg_to_rad(cam_clamp_down), deg_to_rad(cam_clamp_up))
	
	#Slam attack
	var floor_distance = global_position.distance_to(floor_ray.get_collision_point())
	if Input.is_action_just_pressed("attack") and can_switch and camera.rotation_degrees.x <= -35 and !slamming and floor_distance >= 2 and !sec_attacking:
		slam()
		add_wendigo_meter({str(current_weapon) + " " + str(current_state) + "slam": wendigo_bar_mult_base})
	
	#two hand
	if Input.is_action_just_pressed("two hand") and can_switch and !sec_attacking and !attacking:
		switching_from = true
		sec_switching_from = true
		can_switch = false
		can_atk = false
		sec_can_atk = false
		sec_can_switch = false
		two_hand_from_timer.start(weapon.switch_time)
		
	#Wendigo mode
	if (Input.is_action_just_pressed("wendigo") and can_switch and !sec_attacking and !attacking) and (wendigo_bar >= wendigo_bar_max or current_state == "wendigo"):
		swap_wendigo()
	
	#weapon switching
	#For weapon switching with the keybind
	if event is InputEventKey and event.pressed and can_switch and !attacking:
		if InputMap.event_is_action(event, "equip weapon"):
			var keys = InputMap.action_get_events("equip weapon") # keys is an Array of InputEventKey assigned to the action
			for i in range(keys.size()):
				var mapped_event = keys[i]
				if event.physical_keycode == mapped_event.physical_keycode and i != current_weapon_index:
					main_body_anim_tree.set("parameters/Primary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
					switch_from_timer.start(weapon.switch_time)
					switching_from = true
					can_switch = false
					switch_index = i
					break
	if event is InputEventKey and event.pressed and can_switch and !attacking:
		# Is this key mapped to the "equip_weapon" action?
		if InputMap.event_is_action(event, "equip secondary"):
			var keys = InputMap.action_get_events("equip secondary") # keys is an Array of InputEventKey assigned to the action
			for i in range(keys.size()):
				var mapped_event = keys[i]
				if event.physical_keycode == mapped_event.physical_keycode and i != current_secondary_index:
					sec_switch_from_timer.start(secondary.switch_time)
					sec_switching_from = true
					sec_can_switch = false
					sec_switch_index = i
					break
	#For switching with scroll wheel
	if Input.is_action_just_pressed("switch primary") and can_switch and !attacking:
		main_body_anim_tree.set("parameters/Primary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		can_switch = false
		switch_from_timer.start(weapon.switch_time)
		switching_from = true
		switch_index = -1
	if Input.is_action_just_pressed("switch secondary") and sec_can_switch and !sec_attacking:
		sec_can_switch = false
		sec_switching_from = true
		sec_switch_index = -1
		sec_switch_from_timer.start(secondary.switch_time)

func print_primary_animation_state():
	var current_path_str = "parameters/playback"
	var playback = wendigo_secondary_hand_anim_tree.get(current_path_str)
	var path_names = []

	while playback:
		# 1. Get the name of the current node playing in this machine
		var current_node_name = playback.get_current_node()
		
		# If the machine is just starting/transitioning, it might return empty
		if current_node_name == "":
			path_names.append("[Transitioning...]")
			break
			
		path_names.append(current_node_name)

		# 2. Construct the path to check if this node IS another StateMachine
		var next_path_str = "parameters/" + "/".join(path_names) + "/playback"
		var next_playback = wendigo_secondary_hand_anim_tree.get(next_path_str)

		if next_playback:
			# It IS a StateMachine, so we dig deeper
			playback = next_playback
		else:
			# It is NOT a StateMachine (it's an Animation, BlendSpace, or BlendTree)
			# We are at the end of the chain.
			break

	print("Current Animation Path: ", " -> ".join(path_names))

func set_weapon_anim_speed() -> void:
	for i in weapon["max_combo"] + 1:
		weapon.anim_tree.set(
			"parameters/" + weapon.bath + "atk" + str(i+1) + "/TimeScale/scale",
			weapon.base_animation[i].length / attack_cooldown
		) #setting the atk animation speed (primary hand)
		weapon.sec_anim_tree.set(
			"parameters/" + weapon.sec_bath + "atk" + str(i+1) + "/TimeScale/scale",
			weapon.base_animation[i].length / attack_cooldown
		) #setting the atk animation speed (secondary hand)
	#Setting the switch speeds
	weapon.anim_tree.set(
		"parameters/" + weapon.switch_bath + weapon.switch_to_anim + "/TimeScale/scale",
		weapon.switch_to_base_anim.length / weapon.switch_time
	) 
	weapon.anim_tree.set(
		"parameters/" + weapon.switch_bath + weapon.switch_from_anim + "/TimeScale/scale",
		weapon.switch_from_base_anim.length / weapon.switch_time
	) 
	weapon.sec_anim_tree.set(
		"parameters/" + weapon.sec_switch_bath + weapon.switch_to_anim + "/TimeScale/scale",
		weapon.switch_to_base_anim.length / weapon.switch_time
	) 
	weapon.sec_anim_tree.set(
		"parameters/" + weapon.sec_switch_bath + weapon.switch_from_anim + "/TimeScale/scale",
		weapon.switch_from_base_anim.length / weapon.switch_time
	) 
	
	if secondary:
		pass
		#set_secondary_anim_speed()

func set_secondary_anim_speed() -> void:
	for i in range(secondary.animation.size()):
		secondary_hand_anim_tree.set(
			"parameters/" + secondary.bath + secondary.animation[i] + "/TimeScale/scale",
			secondary.base_animation[i].length / secondary.atk_time
		) #setting the secondary atk animation speed
	for i in range(secondary.switch_anim.size()):
		secondary_hand_anim_tree.set(
			"parameters/" + secondary.switch_bath + secondary.switch_anim[i] + "/TimeScale/scale",
			secondary.switch_base_anim[i].length / secondary.switch_time
		) #setting the secondary switch speed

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
		hands.visible = false
		wendigo_hands.visible = true
		main_body.visible = false
		wendigo_body.visible = true
		sec_disabled = true
		camera_arm.reparent(wendigo_head, false)
	else:
		current_state = last_state
		hands.visible = true
		wendigo_hands.visible = false
		main_body.visible = true
		wendigo_body.visible = false
		sec_disabled = false
		camera_arm.reparent(head, false)
		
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
	damage_timer.start(weapon["damage_start"])
	attacking = true
	weapon.sound_node.play()
	attack_timer.start(attack_cooldown)

func basic_swing_end() -> void:
	weapon.node.col_box.disabled = true

func on_two_hand_sword() -> void:
	print("Ran parry speed func")
	#Parry anim speed
	weapon.anim_tree.set(
		"parameters/Sword-State/two hand state/parry/Parry start/TimeScale/scale",
		weapon.parry_start_animation.length / weapon.parry_time
	)
	
	secondary_hand_anim_tree.set(
		"parameters/Other-State/sword/two hand/Parry/Parry start/TimeScale/scale",
		weapon.parry_start_animation.length / weapon.parry_time
	)
	
	#Parry end anim speed
	weapon.anim_tree.set(
		"parameters/Sword-State/two hand state/parry/Parry end/TimeScale/scale",
		weapon.parry_end_animation.length / weapon.parry_end_time
	)
	
	secondary_hand_anim_tree.set(
		"parameters/Other-State/sword/two hand/Parry/Parry end/TimeScale/scale",
		weapon.parry_end_animation.length / weapon.parry_end_time
	)

func sword_sec_action() -> void:
	weapon.parrying = true
	can_sec_action = false
	add_to_group("parry")
	two_hand_sword_parry_timer.start(weapon.parry_time)

func spear_sec_action() -> void:
	pass

func axe_sec_action() -> void:
	pass

func wendigo_sword_sec_action() -> void:
	pass

func wendigo_spear_sec_action() -> void:
	pass

func wendigo_axe_sec_action() -> void:
	pass

func slam() -> void:
	can_atk = false
	sec_can_atk = false
	movement_enabled = false
	camera_can_move = false
	slamming = true
	weapon.node.col_box.disabled = false
	
	if ray.is_colliding():
		var target_point = ray.get_collision_point()
		#Use rays origin, otherwise you might go flying
		slam_dir = ray.global_position.direction_to(target_point)
	else:
		slam_dir = -ray.global_transform.basis.z.normalized()
		slam_dir.y = -0.5
		slam_dir = slam_dir.normalized()
	
	velocity = slam_dir * slam_speed
	weapon.on_slam.call()

func slam_finish() -> void:
	weapon.node.col_box.disabled = true
	weapon.on_slam_end.call()

func basic_slam() -> void:
	pass

func basic_on_slam_end() -> void:
	emit_signal("atk")
	weapon.slam_node.visible = true

func hatchet_charge() -> void:
	sec_attacking = true

func hatchet_throw() -> void:
	add_wendigo_meter({str(current_secondary) + " attack": wendigo_bar_mult_base})
	secondaries[current_secondary].can_attack = false
	last_secondary = current_secondary
	can_sec_atk_timer.start(secondary["cooldown"])
	secondary_atk_timer.start(secondary["atk_time"])
	hatchet_throw_timer.start(secondary["throw_time"])

func hatchet_cd_back() -> void:
	if (current_secondary == "hatchet") and !sec_disabled:
		secondary["node"].visible = true
	secondaries["hatchet"]["visible"] = true
	secondaries["hatchet"].can_attack = true

func shield_block() -> void:
	if !secondary.blocking and !sec_attacking:
		add_to_group("parry")
		secondary.parrying = true
		shield_start_block_timer.start(secondary.atk_time)
	sec_attacking = true
	
	if !secondary.can_atk_weapons.has(current_weapon):
		can_atk = false
	else:
		can_atk = true

func shield_stop_block() -> void:
	if secondary.parrying:
		secondary.stop_block = true
	else:
		remove_from_group("block")
		secondary.blocking = false
		shield_stop_block_timer.start(secondary.atk_time)

func shield_parry_anim_speed() -> void:
	pass

func _on_enemy_spawned(enemy) -> void:
	connect_parry(enemy.weapon)

func _on_parried() -> void:
	secondary.sound_node.play()
	parried = true
	parry_anim = true
	parry_display.visible = true
	Engine.time_scale = parry_slow_value
	parry_timer.start(parry_slow_value/parry_slow_duration_divider)
	parry_anim_timer.start(secondary_hand_anim.get_animation("shield_parry/Armature").length)
	
	await get_tree().create_timer(parry_slow_value/parry_slow_duration_divider*3).timeout
	impact_mat.set_shader_parameter("threshold", parry_1_threshold)
	await get_tree().create_timer(parry_slow_value/parry_slow_duration_divider*3).timeout
	impact_mat.set_shader_parameter("threshold", parry_2_threshold)

func end_block() -> void:
	secondary.blocking = false
	secondary.stop_block = false
	remove_from_group("block")
	shield_stop_block_timer.start(secondary.atk_time)

func grapple_start() -> void:
	if !secondary.grappling and secondary.can_grapple:
		secondary.grappling = true
		var projectile_scene: PackedScene = secondary["projectile"]
		var dir = -camera.global_transform.basis.z.normalized()
		
		var target_point: Vector3
		if ray.is_colliding() and ray.global_position.distance_to(ray.get_collision_point()) >= 2.0:
			target_point = ray.get_collision_point()
		else:
			target_point = ray.global_position + (dir * 50.0)
			
		var visual_dir = secondary_hand.global_transform.origin.direction_to(target_point).normalized()
		
		var proj_visual = projectile_scene.instantiate()
		proj_visual.parent = self
		get_tree().current_scene.add_child(proj_visual)
		
		proj_visual.global_transform.origin = secondary_hand.global_transform.origin
		proj_visual.look_at(proj_visual.global_transform.origin + visual_dir, Vector3.UP)
		proj_visual.direction = visual_dir
		proj_visual.speed = secondary["speed"]
		proj_visual.thrown = true
		proj_visual.visible = true
		proj_visual.col_box.disabled = true 
		
		var proj_physical = projectile_scene.instantiate()
		proj_physical.parent = self
		get_tree().current_scene.add_child(proj_physical)
		
		proj_physical.global_transform.origin = camera.global_transform.origin
		proj_physical.look_at(proj_physical.global_transform.origin + dir, Vector3.UP)
		proj_physical.direction = dir
		proj_physical.speed = secondary["speed"]
		proj_physical.thrown = true
		proj_physical.visual_node = proj_visual
		proj_physical.visible = false 
		proj_physical.col_box.disabled = false 
		
		proj_physical.connect("hit", Callable(self, "_on_grapple_hit"))
		
		secondary.can_grapple = false
		secondary.node.visible = false
		
		# --- STORE TRACKING VARIABLES ---
		secondary.active_physical = proj_physical
		secondary.active_visual = proj_visual
		secondary.start_pos = secondary_hand.global_transform.origin
		
		# --- CREATE THE ROPE ---
		var rope = MeshInstance3D.new()
		var cyl_mesh = CylinderMesh.new()
		cyl_mesh.top_radius = 0.015 # Thickness of the rope
		cyl_mesh.bottom_radius = 0.015
		cyl_mesh.height = 1.0 # Base height, we scale this later
		
		# Optional: Add a dark material to the rope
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

func _on_attack_timer_timeout() -> void:
	can_combo_timer.start(combo_end)
	attacking = false
	main_body_anim_tree.set("parameters/Primary attack oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	weapon["on_cd_end"].call()

func _on_combo_end_timeout() -> void:
	combo_count = -1 #just to end combo, combo 0 is first attack

func _on_secondary_atk_timeout() -> void:
	sec_attacking = false

func _on_can_secondary_atk_timeout() -> void:
	secondaries[last_secondary]["on_cd_end"].call()

func _on_dash_timer_timeout() -> void:
	velocity = Vector3(0.0, 0.0, 0.0) #reset momentum after dash
	dashing = false 

func _on_dash_cooldown() -> void:
	can_dash = true

func _on_hatchet_throw_timeout() -> void:
	# Disable the one in the hand
	secondary.node.visible = false
	secondaries["hatchet"]["visible"] = false
	secondary.sound_node.play()
	
	var projectile_scene: PackedScene = secondary["projectile"]
	var dir = -camera.global_transform.basis.z.normalized() # Shared direction for physical
	
	# Determine target point for the visual projectile based on raycast
	var target_point: Vector3
	# Check if colliding AND distance is at least 2 meters
	if ray.is_colliding() and ray.global_position.distance_to(ray.get_collision_point()) >= 2.0:
		target_point = ray.get_collision_point()
	else:
		# If hitting nothing or collision is too close, project 50 forward from the ray's position
		target_point = ray.global_position + (dir * 50.0)
		
	# Calculate the direction from the hand to the target point
	var visual_dir = secondary_hand.global_transform.origin.direction_to(target_point).normalized()
	
	# --- 1. VISUAL PROJECTILE (From Hand, No Collision) ---
	var proj_visual = projectile_scene.instantiate()
	proj_visual.parent = self
	get_tree().current_scene.add_child(proj_visual)
	
	proj_visual.global_transform.origin = secondary_hand.global_transform.origin
	proj_visual.look_at(proj_visual.global_transform.origin + visual_dir, Vector3.UP)
	proj_visual.direction = visual_dir
	proj_visual.speed = secondary["speed"]
	proj_visual.thrown = true
	
	# Specifics for Visual only:
	proj_visual.visible = true
	proj_visual.col_box.disabled = true # No physics for the visual representation
	
	# --- 2. PHYSICAL PROJECTILE (From Camera, Invisible, Has Collision) ---
	var proj_physical = projectile_scene.instantiate()
	proj_physical.parent = self
	get_tree().current_scene.add_child(proj_physical)
	
	proj_physical.global_transform.origin = camera.global_transform.origin
	proj_physical.look_at(proj_physical.global_transform.origin + dir, Vector3.UP)
	proj_physical.direction = dir
	proj_physical.speed = secondary["speed"]
	proj_physical.thrown = true
	proj_physical.visual_node = proj_visual
	
	# Specifics for Physical only:
	proj_physical.visible = false # Invisible hitbox
	proj_physical.col_box.disabled = false # Active physics
	
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func _on_switch_to_timeout() -> void:
	switching_to = false
	main_body_anim_tree.set("parameters/Primary switch oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	can_switch = true

func _on_switch_from_timeout() -> void:
	switching_from = false
	if switch_index >= 0:
		equip_weapon(switch_index)
	else:
		if current_weapon_index >= (weapon_index_to_string.size()-1):
			current_weapon_index = 0
		else:
			current_weapon_index += 1
	switching_to = true
	switch_to_timer.start(weapon.switch_time)

func _on_sec_switch_to_timeout() -> void:
	sec_switching_to = false
	sec_can_switch = true

func _on_sec_switch_from_timeout() -> void:
	sec_switching_from = false
	if sec_switch_index >= 0:
		current_secondary_index = sec_switch_index
	else:
		if current_secondary_index >= (secondary_index_to_string.size()-1):
			current_secondary_index = 0
		else:
			current_secondary_index += 1
	sec_switching_to = true
	sec_switch_to_timer.start(weapon.switch_time)

func _on_shield_start_block_timeout() -> void:
	secondary.parrying = false
	remove_from_group("parry")
	if secondary.stop_block and !parry_anim:
		end_block()
	else:
		add_to_group("block")
		secondary.blocking = true

func _on_shield_stop_block_timeout() -> void:
	sec_attacking = false
	can_atk = true
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func _on_parry_timer_timeout() -> void:
	Engine.time_scale = 1
	parried = false
	parry_display.visible = false

	if impact_mat:
		impact_mat.set_shader_parameter("threshold", parry_original_threshold)
	
func _on_damage_timer_timeout() -> void:
	weapon.node.col_box.disabled = false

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

func _on_slam_recovery_timeout() -> void:
	slam_recovering = false
	movement_enabled = true
	can_atk = true
	camera_can_move = true
	sec_can_atk = true

func _on_grapple_retrived_timeout() -> void:
	secondary.can_grapple = false
	secondary.retriving = false
	grapple_cd_timer.start(secondary.cooldown)
	main_body_anim_tree.set("parameters/Secondary release oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func _on_grapple_cd_timeout() -> void:
	secondary.can_grapple = true

func _on_two_hand_sword_parry_timeout() -> void:
	remove_from_group("parry")
	weapon.parrying = false
	weapon.parry_end_anim = true
	two_hand_sword_parry_end_timer.start(weapon.parry_end_time)

func _on_two_hand_sword_parry_end_timeout() -> void:
	weapon.parry_end_anim = false
	can_sec_action = true

func _on_jump_timer_timeout() -> void:
	jumping = false
