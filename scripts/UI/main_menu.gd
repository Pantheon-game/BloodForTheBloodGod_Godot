extends CanvasLayer

@export var main_pause_menu : Control
@export var loading_screen : Control

var main_scene = "res://scenes/Levels/test_level.tscn"

func launch_game() -> void:
	var scene_path = "res://scenes/Levels/test_level.tscn"
	ResourceLoader.load_threaded_request(scene_path)
	
	# Check progress in a loop or _process
	while ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		# You could update a progress bar here!
		await get_tree().process_frame 
	
	var new_scene = ResourceLoader.load_threaded_get(scene_path)
	get_tree().change_scene_to_packed(new_scene)

func _on_continue_pressed() -> void:
	main_pause_menu.visible = false
	loading_screen.visible = true
	
	launch_game()

func _on_choose_save_pressed() -> void:
	pass # Replace with function body.

func _on_new_save_pressed() -> void:
	pass # Replace with function body.

func _on_options_pressed() -> void:
	pass # Replace with function body.

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()
