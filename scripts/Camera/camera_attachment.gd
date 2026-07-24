extends Node3D

@export var Player : CharacterBody3D
@export var Height : float = 1.65

func _physics_process(delta: float) -> void:
	global_position = Player.global_position
	global_position.y = Player.global_position.y + Height
