extends Node3D

var dead := false
@export var max_health := 100.0
var health : float:
	set(value):
		if (value <= 0):
			dead = true

func _ready() -> void:
	health = max_health
