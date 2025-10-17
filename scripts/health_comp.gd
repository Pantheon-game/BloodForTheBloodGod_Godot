extends Node3D

var dead := false
@export var max_health := 100.0
var health : float:
	set(value):
		health = value
		print("took damage, health:" + str(health))
		if (value <= 0):
			dead = true

func _ready() -> void:
	health = max_health
	get_parent().add_to_group("damagable")
	add_to_group("damagable")
