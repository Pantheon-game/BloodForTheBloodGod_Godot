extends Node3D

signal died
var dead := false:
	set(value):
		dead = value
		if dead:
			emit_signal("died")

signal max_hp_change
@export var max_health := 100.0:
	set (value):
		max_health = value
		emit_signal("max_hp_change")

signal health_change
var health : float:
	set(value):
		health = value
		emit_signal("health_change")
		if (value <= 0):
			dead = true
			get_parent().queue_free() #deletes the parent

func _ready() -> void:
	health = max_health
	get_parent().add_to_group("damagable") #makes the enemy / player damagable
