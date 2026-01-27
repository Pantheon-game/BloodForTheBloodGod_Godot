extends Node

signal enemy_spawned(enemy)
signal paused(value)

func _input(_event: InputEvent) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Input.is_action_just_pressed("Pause"):
		emit_signal("paused", get_tree().paused)
		get_tree().paused = not get_tree().paused
		
