extends CanvasLayer

@export var main_pause_menu : Control
@export var loading_screen : Control
@export var options_menu : Control
@export var choose_save_menu : Control
@export var save_button_container : VBoxContainer

@export_group("buttons")
@export var continue_button : Button
@export var choose_save_button : Button

var save_button = preload("res://scenes/UI/save_button.tscn")

var main_scene = "res://scenes/Levels/test_level.tscn"
var in_main_menu = true:
	set(value):
		in_main_menu = value
		global_script.can_pause = value

func _ready() -> void:
	global_script.in_main_menu = true
	global_script.connect("paused", Callable(self, "_on_pause"))
	global_script.get_save_count()
	create_new_save_button()

func _load_selected_save(save_index: int) -> void:
	global_script.can_pause = true
	choose_save_menu.visible = false
	loading_screen.visible = true
	global_script.current_save = global_script.save_list[save_index].to_int()
	await global_script.launch_game(main_scene)
	global_script.load_game(global_script.current_save)

func _delete_selected_save(index : int) -> void:
	global_script.delete_save(index)
	create_new_save_button()

func create_new_save_button() -> void:
	for child in save_button_container.get_children():
		save_button_container.remove_child(child)
	
	for index in range(global_script.save_list.size()):
		var new_save_btn = save_button.instantiate()
		
		var save_text = "Save " + str(global_script.save_list[index].to_int()+1)
		new_save_btn.label.text = save_text
		
		new_save_btn.button.pressed.connect(func(): _load_selected_save(index))
		new_save_btn.delete_button.pressed.connect(func(): _delete_selected_save(index))
		save_button_container.add_child(new_save_btn)
	
	var has_saves = global_script.save_list.size() > 0
	continue_button.disabled = !has_saves
	choose_save_button.disabled = !has_saves
	continue_button.modulate = Color(1, 1, 1, 1) if has_saves else Color(0.5, 0.5, 0.5, 1)
	choose_save_button.modulate = Color(1, 1, 1, 1) if has_saves else Color(0.5, 0.5, 0.5, 1)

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
	
	global_script.load_game(global_script.last_used_save)

func _on_choose_save_pressed() -> void:
	main_pause_menu.visible = false
	choose_save_menu.visible = true
	in_main_menu = false

func _on_new_save_pressed() -> void:
	global_script.current_save = global_script.get_save_first_int()
	global_script.save_count += 1
	global_script.make_new_save()
	
	main_pause_menu.visible = false
	loading_screen.visible = true
	await global_script.launch_game(main_scene)

func _on_options_pressed() -> void:
	for i in options_menu.elements:
		options_menu.elements[i].visible = false
	options_menu.visible = true
	options_menu.elements.Display.visible = true
	main_pause_menu.visible = false
	in_main_menu = false

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()
