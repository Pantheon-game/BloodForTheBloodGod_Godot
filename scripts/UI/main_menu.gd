extends CanvasLayer

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Levels/test_level.tscn")

func _on_choose_save_pressed() -> void:
	pass # Replace with function body.

func _on_new_save_pressed() -> void:
	pass # Replace with function body.

func _on_options_pressed() -> void:
	pass # Replace with function body.

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()
