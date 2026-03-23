extends CharacterBody3D
class_name Entity

@export var weight : int = 3
@export var health_comp : Node3D

func _ready() -> void:
	health_comp.connect("died", Callable(self, "_on_death"))

func _on_death() -> void:
	pass
