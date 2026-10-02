extends CanvasLayer

@export var menus : Dictionary[String, Control]
@export var loading_screen : Control
@export var save_button_container : VBoxContainer

@export_group("buttons")
@export var continue_button : Button
@export var choose_save_button : Button
@export var new_save_button : Button

@export_group("confirm delete")
@export var confirm_delete : Control
@export var confirm_label : Label
@export var confirm_button : Button
@export var decline_button : Button
var confirm_label_base_text : String

var save_button = preload("res://scenes/UI/save_button.tscn")

var previous_menu_list = {
	"choose_save_menu": "main_pause_menu",
	"confirm_delete": "choose_save_menu",
	"options_menu": "main_pause_menu",
}
var current_menu : String = "main_pause_menu"

var selected_save_index : int = 0

var main_scene = "res://scenes/Levels/test_level.tscn"
var in_main_menu = true:
	set(value):
		in_main_menu = value
		global_script.can_pause = value

func _ready() -> void:
	confirm_label_base_text = confirm_label.text
	global_script.in_main_menu = true
	global_script.completed_spawners.clear()
	print(global_script.completed_spawners)
	global_script.connect("paused", Callable(self, "_on_pause"))
	global_script.get_save_count()
	create_new_save_button()
	if !continue_button.disabled:
		continue_button.grab_focus()
	else:
		new_save_button.grab_focus()

func _load_selected_save(save_index: int) -> void:
	global_script.can_pause = true
	menus.choose_save_menu.visible = false
	loading_screen.visible = true
	global_script.current_save = global_script.save_list[save_index].to_int()
	await global_script.launch_game(main_scene)
	global_script.load_game(global_script.current_save)

func _delete_selected_save(index : int) -> void:
	selected_save_index = index
	confirm_label.text = confirm_label_base_text + "Save " + str(global_script.save_list[index].to_int()+1)
	confirm_delete.visible = true
	menus[current_menu].visible = false
	current_menu = "confirm_delete"

func create_new_save_button() -> void:
	for child in save_button_container.get_children(): #removes preexisting buttons
		save_button_container.remove_child(child)
	
	for index in range(global_script.save_list.size()):
		var new_save_btn : SaveButton = save_button.instantiate()
		
		var save_text = "   Save " + str(global_script.save_list[index].to_int()+1)
		new_save_btn.button.text = save_text
		
		new_save_btn.button.pressed.connect(func(): _load_selected_save(index))
		new_save_btn.delete_button.pressed.connect(func(): _delete_selected_save(index))
		save_button_container.add_child(new_save_btn)
	
	var has_saves = global_script.save_list.size() > 0
	if has_saves:
		var _save_button = save_button_container.get_children()[0]
		_save_button.connect("visibility_changed", Callable(self, "_on_save_file_visibility_changed").bind(_save_button))
	continue_button.disabled = !has_saves
	choose_save_button.disabled = !has_saves
	continue_button.modulate = Color(1, 1, 1, 1) if has_saves else Color(0.5, 0.5, 0.5, 1)
	choose_save_button.modulate = Color(1, 1, 1, 1) if has_saves else Color(0.5, 0.5, 0.5, 1)

func _on_pause(_value) -> void:
	if !in_main_menu:
		menus[previous_menu_list[current_menu]].visible = true
		menus[current_menu].visible = false
		
		current_menu = previous_menu_list[current_menu]
		
		if current_menu == "main_pause_menu":
			in_main_menu = true

func _on_continue_pressed() -> void:
	menus.main_pause_menu.visible = false
	loading_screen.visible = true
	
	await global_script.launch_game(main_scene)
	
	global_script.load_game(global_script.last_used_save)

func _on_choose_save_pressed() -> void:
	menus.main_pause_menu.visible = false
	menus.choose_save_menu.visible = true
	current_menu = "choose_save_menu"
	menus.current_menu = menus.choose_save_menu
	in_main_menu = false

func _on_new_save_pressed() -> void:
	global_script.current_save = global_script.get_save_first_int()
	global_script.save_count += 1
	global_script.make_new_save()
	
	menus.main_pause_menu.visible = false
	loading_screen.visible = true
	await global_script.launch_game(main_scene)

func _on_options_pressed() -> void:
	for i in menus.options_menu.elements:
		menus.options_menu.elements[i].visible = false
	menus.options_menu.visible = true
	menus.options_menu.elements.Display.visible = true
	menus.main_pause_menu.visible = false
	current_menu = "options_menu"
	in_main_menu = false

func _on_quit_to_desktop_pressed() -> void:
	get_tree().quit()

func _on_decline_pressed() -> void:
	confirm_label.text = confirm_label_base_text
	_on_pause(get_tree().paused)

func _on_confirm_pressed() -> void:
	global_script.delete_save(selected_save_index)
	create_new_save_button()
	_on_pause(get_tree().paused)
	if global_script.save_count <= 0:
		_on_pause(get_tree().paused)

func _on_choose_save_back_pressed() -> void:
	_on_pause(get_tree().paused)

#For focusing on the buttons
func _on_save_delete_decline_visibility_changed(button_path: NodePath) -> void:
	var button: Button = get_node(button_path)
	if button.is_visible_in_tree():
		button.grab_focus()

func _on_options_window_mode_visibility_changed(button_path: NodePath) -> void:
	var button: OptionButton = get_node(button_path)
	if button.is_visible_in_tree():
		button.grab_focus()

func _on_volume_masterslider_visibility_changed(button_path: NodePath) -> void:
	var button: HSlider = get_node(button_path)
	if button.is_visible_in_tree():
		button.grab_focus()

func _on_new_save_visibility_changed(button_path: NodePath) -> void:
	var button: Button = get_node(button_path)
	if button.is_visible_in_tree():
		if !continue_button.disabled:
			continue_button.grab_focus()
		else:
			button.grab_focus()

func _on_save_file_visibility_changed(button: SaveButton):
	print("Save button visibility changed")
	if button.is_visible_in_tree():
		button.button.grab_focus()
		print("Save button has focus")
