extends MeshInstance3D

class_name Weapon

@export var parent : Node3D
@export var col_box : CollisionShape3D
@export var damage_node : Area3D

func on_atk() -> void:
	pass
