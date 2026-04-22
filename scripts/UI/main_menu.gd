extends CanvasLayer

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

func launch_game() -> void:
	var scene_path = "res://scenes/Levels/test_level.tscn"
	ResourceLoader.load_threaded_request(scene_path)
	
	# Check progress in a loop or _process
	while ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		# You could update a progress bar here!
		await get_tree().process_frame 
	
	global_script.in_main_menu = false
	var new_scene = ResourceLoader.load_threaded_get(scene_path)
	get_tree().change_scene_to_packed(new_scene)

func _on_pause(_value) -> void:
	if !in_main_menu:
		options_menu.visible = false
		main_pause_menu.visible = true
		in_main_menu = true

func _on_continue_pressed() -> void:
	main_pause_menu.visible = false
	loading_screen.visible = true
	
	launch_game()

func _on_choose_save_pressed() -> void:
	pass # Replace with function body.

func _on_new_save_pressed() -> void:
	pass # Replace with function body.

func _on_options_pressed() -> void:
	for i in options_menu.elements:
		options_menu.elements[i].visible = false
	options_menu.visible = true
	options_menu.elements.Display.visible = true
	main_pause_menu.visible = false
	in_main_menu = false

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()
