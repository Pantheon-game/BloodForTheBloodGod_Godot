extends Area3D

@export var damage = 5.0
@export var weapon : Node3D
@export var damage_block_mult = 0.05
@export var parryable = true
@export var blockable = true
@onready var parent = weapon.parent
var group : String
var hit_list : Array[Node3D]
signal parried

func _ready() -> void:
	if parent.get_groups().has("player"):
		group = "player"
	else:
		group = "enemy"
	
	parent.connect("atk", Callable(self, "_on_atk"))

func _on_body_entered(body: Node3D) -> void:
	#Parry
	if body.is_in_group("parry") and body != parent and !hit_list.has(body) and parryable:
		hit_list.push_back(body)
		emit_signal("parried")
	#Block
	elif body.is_in_group("block") and body != parent and !hit_list.has(body) and blockable:
		hit_list.push_back(body)
		var health_comp = body.find_child("health_comp", true, false)
		if health_comp and !body.is_in_group(group):
			health_comp.health = health_comp.health - (damage * damage_block_mult)
	#If all above fail, just do damage
	if body.is_in_group("damagable") and body != parent and !hit_list.has(body):
		hit_list.push_back(body)
		var health_comp = body.find_child("health_comp", true, false)
		if health_comp and !body.is_in_group(group):
			health_comp.health = health_comp.health - damage
			weapon.on_atk()


func _on_atk() -> void:
	hit_list.clear()
