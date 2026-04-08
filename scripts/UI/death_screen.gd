extends Control

var menu_path = "res://scenes/UI/main_menu.tscn"

func _on_continue_pressed() -> void:
	pass # Replace with function body.

func _on_quit_to_menu_pressed() -> void:
	global_script.cant_menu = false
	get_tree().paused = false
	global_script.can_pause = true
	get_tree().change_scene_to_file(global_script.main_menu)

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()
