extends Node3D

var dead := false
signal max_hp_change
@export var max_health := 100.0:
	set (value):
		emit_signal("max_hp_change")

signal health_change
var health : float:
	set(value):
		health = value
		print("Health changed, current: " + str(value))
		emit_signal("health_change")
		if (value <= 0):
			dead = true
			get_parent().queue_free()

func _ready() -> void:
	health = max_health
	get_parent().add_to_group("damagable")
	add_to_group("damagable")
