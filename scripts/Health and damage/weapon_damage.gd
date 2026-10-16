extends Area3D

@export var damage = 5.0
@export var weapon : Node3D
@export var damage_block_mult = 0.05
@export var stagger_block_mult = 0.1
@export var parryable = true
@export var blockable = true
@onready var parent = weapon.parent
var group : String
var hit_list : Array[Node3D]
signal parried
var stagger_force := 10.0 #Base stagger force, changed by the parent
var uplift_force := 10.0 #Same as stagger, shouldn't be hard to understand

func _ready() -> void:
	if parent.get_groups().has("player"):
		group = "player"
	else:
		group = "enemy"
	
	parent.connect("atk", Callable(self, "_on_atk"))

func _on_body_entered(body: Node3D) -> void:
	if body == parent or hit_list.has(body):
		return
	if body.is_in_group("parry") and parryable:
		hit_list.push_back(body)
		emit_signal("parried")
		return
	elif body.is_in_group("block") and blockable:
		damage_func(damage * damage_block_mult, body, stagger_force * stagger_block_mult, 1) #when blocking, the enemy can't be lifted upwards
		return
	elif body.is_in_group("damageable"):
		damage_func(damage, body, stagger_force, uplift_force)
		weapon.on_atk()

func damage_func(dmg: float, body: Node3D, stagger: float, uplift: float) -> void:
	hit_list.push_back(body)
	var health_comp = body.find_child("health_comp", true, false)
	if health_comp and !body.is_in_group(group):
		health_comp.health = health_comp.health - dmg
		body.stagger_check(stagger, uplift)

func _on_atk() -> void:
	hit_list.clear()
