extends Control
 
@export var canvas : CanvasLayer
@export var options_menu : Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	global_script.connect("paused", Callable(self, "_on_pause"))

func _on_pause(value) -> void:
	canvas.visible = not value

func _on_continue_pressed() -> void:
	_on_pause(get_tree().paused)
	global_script.pause()

func _on_options_pressed() -> void:
	for i in options_menu.elements:
		i.visible = false
	options_menu.visible = true

func _on_reset_from_last_check_pressed() -> void:
	pass # Replace with function body.

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()

func _on_quit_to_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(global_script.main_menu)
