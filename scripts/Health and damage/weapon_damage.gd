extends Area3D

@export var damage = 5.0
@export var weapon : Node3D
@onready var parent = weapon.parent
var attacking = false
var group : String

var hit_list : Array[Node3D]

func _ready() -> void:
	if parent.get_groups().has("player"):
		group = "player"
	else:
		group = "enemy"
	
	parent.connect("atk", Callable(self, "_on_atk"))

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("damagable") and body != parent	and attacking and !hit_list.has(body):
		hit_list.push_back(body)
		var health_comp = body.find_child("health_comp", true, false)
		if health_comp and !body.is_in_group(group):
			health_comp.health = health_comp.health - damage
			weapon.on_atk()

func _on_atk() -> void:
	hit_list.clear()
