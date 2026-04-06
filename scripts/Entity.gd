extends CharacterBody3D
class_name Entity

@export var weight : int = 3
@export var health_comp : Node3D

const gravity := 20.0

func _ready() -> void:
	floor_snap_length = 0.69 #reduce snapping
	health_comp.connect("died", Callable(self, "_on_death"))

func _on_death() -> void:
	pass
