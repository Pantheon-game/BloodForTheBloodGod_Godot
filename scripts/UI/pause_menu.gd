extends Control
 
@export var canvas : CanvasLayer
@export var options_menu : Control
@export var main_pause_menu : Control

var in_main_menu = true:
	set(value):
		in_main_menu = value
		global_script.can_pause = value

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	global_script.connect("paused", Callable(self, "_on_pause"))

func _on_pause(value) -> void:
	if in_main_menu:
		canvas.visible = not value
	else:
		options_menu.visible = false
		main_pause_menu.visible = true
		in_main_menu = true

func _on_continue_pressed() -> void:
	_on_pause(get_tree().paused)
	global_script.pause()

func _on_options_pressed() -> void:
	for i in options_menu.elements:
		options_menu.elements[i].visible = false
	options_menu.visible = true
	options_menu.elements.Display.visible = true
	main_pause_menu.visible = false
	in_main_menu = false

func _on_reset_from_last_check_pressed() -> void:
	pass # Replace with function body.

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()

func _on_quit_to_main_menu_pressed() -> void:
	get_tree().paused = false
	#get_tree().reload_current_scene()
	get_tree().change_scene_to_file(global_script.main_menu)

func _on_continue_visibility_changed(button_path: NodePath) -> void:
	var button: Button = get_node(button_path)
	if button.is_visible_in_tree():
		button.grab_focus()
