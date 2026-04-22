extends Node

signal enemy_spawned(enemy)
signal player_died(player)
signal paused(value)
signal tabbed(value)

#Saving variables
var in_main_menu = true
var current_save = 0
var last_used_save = 0
var last_used_save_dir = "user://last_save.json"

var player = null
var main_menu = "res://scenes/UI/main_menu.tscn"
var can_pause = true
var cant_menu = false:
	set(value):
		cant_menu = value
		can_pause = value

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if FileAccess.file_exists(last_used_save_dir):
		var file = FileAccess.open(last_used_save_dir, FileAccess.READ)
		var data = JSON.parse_string(file.get_as_text())
		
		last_used_save = data.save

func _input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("Pause"):
		if can_pause and !cant_menu:
			emit_signal("paused", get_tree().paused)
			pause()
		elif !cant_menu and !can_pause:
			emit_signal("paused", get_tree().paused)
		
	if Input.is_action_just_pressed("tab"):
		emit_signal("tabbed", get_tree().paused)
		pause()

func pause() -> void:
	if (get_tree().current_scene.scene_file_path != main_menu) and can_pause:
		get_tree().paused = not get_tree().paused
		var mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_CAPTURED
		Input.set_mouse_mode(mouse_mode) # move mouse = move camera

func player_dead() -> void:
	cant_menu = true

func save_game() -> void:
	if player:
		var _data = {
			"save": current_save
		}
		var _file = FileAccess.open(last_used_save_dir, FileAccess.WRITE)
		_file.store_string(JSON.stringify(_data, "\t"))
		_file.close()
		
		
func load_save_data():
	var file_name = "user://save" + str(current_save) + ".json"
	if !FileAccess.file_exists(file_name):
		return
	var file = FileAccess.open(file_name, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	
	return data

func load_game() -> void:
	pass
