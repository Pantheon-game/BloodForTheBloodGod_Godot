extends CanvasLayer

@export var main_pause_menu : Control
@export var loading_screen : Control
@export var options_menu : Control
@export var choose_save_menu : Control
@export var save_button_container : VBoxContainer

var save_button = preload("res://scenes/UI/save_button.tscn")

var main_scene = "res://scenes/Levels/test_level.tscn"
var in_main_menu = true:
	set(value):
		in_main_menu = value
		global_script.can_pause = value

func _ready() -> void:
	#sorting the save list:
	var sorted_list : Array[String]
	for i in global_script.last_used_save_list:
		sorted_list.push_back(global_script.save_list[i])
	global_script.save_list = sorted_list
	for i in range(global_script.save_list.size()):
		create_new_save_button(i)
	
	global_script.in_main_menu = true
	global_script.connect("paused", Callable(self, "_on_pause"))

func _load_selected_save(save_index: int) -> void:
	global_script.can_pause = true
	choose_save_menu.visible = false
	loading_screen.visible = true
	
	await global_script.launch_game(main_scene)
	global_script.load_game(save_index)

func create_new_save_button(index : int) -> void:
	if global_script.save_list.size() > index:
		var new_save_btn = save_button.instantiate()
		
		var save_text = global_script.save_list[index].get_basename().replace("save", "Save ")
		save_text = save_text.get_basename().replace(".txt", "")
		new_save_btn.label.text = save_text
		
		new_save_btn.button.pressed.connect(func(): _load_selected_save(index))
		save_button_container.add_child(new_save_btn)

func _on_pause(_value) -> void:
	if !in_main_menu:
		options_menu.visible = false
		choose_save_menu.visible = false
		main_pause_menu.visible = true
		in_main_menu = true

func _on_continue_pressed() -> void:
	main_pause_menu.visible = false
	loading_screen.visible = true
	
	await global_script.launch_game(main_scene)
	
	if global_script.last_used_save < global_script.save_list.size():
		global_script.load_game(global_script.last_used_save)
	else:
		global_script.load_game(0)

func _on_choose_save_pressed() -> void:
	main_pause_menu.visible = false
	choose_save_menu.visible = true
	in_main_menu = false

func _on_new_save_pressed() -> void:
	global_script.save_count += 1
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
