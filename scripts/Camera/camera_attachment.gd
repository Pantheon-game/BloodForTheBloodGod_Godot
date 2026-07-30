extends Node3D

@export var player : Player
@export var Height : float = 1.65

func _physics_process(delta: float) -> void:
	global_position = player.global_position
	global_position.y = player.global_position.y + Height
