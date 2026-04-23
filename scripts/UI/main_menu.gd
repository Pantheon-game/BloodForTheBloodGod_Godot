extends CanvasLayer

@export var main_menu_vid : AnimatedSprite2D
@export var main_pause_menu : Control
@export var loading_screen : Control
@export var options_menu : Control

var main_scene = "res://scenes/Levels/test_level.tscn"
var in_main_menu = true:
	set(value):
		in_main_menu = value
		global_script.can_pause = value

func _ready() -> void:
	global_script.in_main_menu = true
	global_script.connect("paused", Callable(self, "_on_pause"))

func _on_pause(_value) -> void:
	if !in_main_menu:
		options_menu.visible = false
		main_pause_menu.visible = true
		in_main_menu = true

func _on_continue_pressed() -> void:
	main_pause_menu.visible = false
	loading_screen.visible = true
	
	await global_script.launch_game(main_scene)
	
	if global_script.last_used_save < global_script.save_list.size():
		global_script.load_game(global_script.last_used_save)
	else:
		global_script.load_game(1)
	
func _on_choose_save_pressed() -> void:
	pass # Replace with function body.

func _on_new_save_pressed() -> void:
	global_script.save_count += 1
	global_script.current_save = global_script.save_count
	global_script.make_new_save()
	
	main_pause_menu.visible = false
	loading_screen.visible = true
	global_script.launch_game(main_scene)

func _on_options_pressed() -> void:
	for i in options_menu.elements:
		options_menu.elements[i].visible = false
	options_menu.visible = true
	options_menu.elements.Display.visible = true
	main_pause_menu.visible = false
	in_main_menu = false

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()
