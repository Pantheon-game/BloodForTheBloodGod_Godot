extends Node

class_name Wave

var enemies : Array[Node]

func _ready() -> void:
	enemies = get_children()
