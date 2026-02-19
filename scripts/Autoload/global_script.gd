extends Node

signal enemy_spawned(enemy)
signal paused(value)
signal tabbed(value)

var main_menu = "res://scenes/UI/main_menu.tscn"
var can_pause = true

func _input(_event: InputEvent) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Input.is_action_just_pressed("Pause"):
		if can_pause:
			emit_signal("paused", get_tree().paused)
			pause()
		else:
			emit_signal("paused", get_tree().paused)
		
	if Input.is_action_just_pressed("tab"):
		emit_signal("tabbed", get_tree().paused)
		pause()

func pause() -> void:
	if (get_tree().current_scene.scene_file_path != main_menu) and can_pause:
		get_tree().paused = not get_tree().paused
		var mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_CAPTURED
		Input.set_mouse_mode(mouse_mode) # move mouse = move camera
