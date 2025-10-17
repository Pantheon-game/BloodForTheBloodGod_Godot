extends Area3D

@export var damage = 5.0
@onready var parent = get_parent().get_owner()
var hit_list : Array[Node3D]

func _ready() -> void:
	parent.connect("atk", Callable(self, "_on_atk"))

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("damagable") and body != parent	and  parent.attacking and !hit_list.has(body):
		print("hit and damagable")
		hit_list.push_back(body)
		var health_comp = body.find_child("health_comp", true, false)
		if health_comp:
			health_comp.health = health_comp.health - damage

func _on_atk() -> void:
	hit_list.clear()
