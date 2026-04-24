extends Node

signal enemy_spawned(enemy)
signal player_died(player)
signal paused(value)
signal tabbed(value)

var save_list : Array[String] = []
var save_count = 0
var in_main_menu = true
var last_used_save : int = 0
var last_used_save_list : Array[int]
var current_save : int = 0:
	set(value):
		last_used_save = value
		current_save = value
		if last_used_save_list.has(value):
			last_used_save_list.erase(value)
		last_used_save_list.push_front(current_save)
var last_used_save_dir = "user://last_save.txt"

var player : Player = null
var main_menu = "res://scenes/UI/main_menu.tscn"
var can_pause = true
var cant_menu = false:
	set(value):
		cant_menu = value
		can_pause = value

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	var dir_path = "user://saves/"
	if !DirAccess.dir_exists_absolute(dir_path):
		DirAccess.make_dir_absolute(dir_path)
	
	var dir = DirAccess.open(dir_path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		
		while file_name != "":
			if !dir.current_is_dir():
				save_list.push_front(file_name)
				save_count += 1
			file_name = dir.get_next()
	
	if FileAccess.file_exists(last_used_save_dir):
		var file = FileAccess.open(last_used_save_dir, FileAccess.READ)
		var data = JSON.parse_string(file.get_as_text())
		if data and data.has("save"):
			last_used_save_list.assign(data.save)
			last_used_save = last_used_save_list[0]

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
		Input.set_mouse_mode(mouse_mode)

func player_dead() -> void:
	cant_menu = true

func get_save_first_int() -> int:
	var existing_indices = []
	
	for file_name in save_list:
		var numeric_part = file_name.get_basename().replace("save", "")
		if numeric_part.is_valid_int():
			existing_indices.append(numeric_part.to_int())
	
	existing_indices.sort()
	
	var target = 1
	for index in existing_indices:
		if index == target:
			target += 1
		elif index > target:
			break
			
	return target

func make_new_save():
	save_list.push_front("save" + str(get_save_first_int()) + ".txt")
	current_save = 0
	var file_name = "user://saves/" + save_list[current_save]
	var file = FileAccess.open(file_name, FileAccess.WRITE)
	file.close()

func save_game() -> void:
	last_used_save = current_save
	var _data = {
		"save": last_used_save_list
	}
	var _file = FileAccess.open(last_used_save_dir, FileAccess.WRITE)
	_file.store_string(JSON.stringify(_data, "\t"))
	_file.close()
	
	var data = {
		"max_hp": player.health_comp.max_health,
		"level_scene_dir": "res://scenes/Levels/test_level.tscn",
	}
	
	if current_save >= save_list.size():
		save_list.push_front("save" + str(get_save_first_int()) + ".txt")
		current_save = 0
	var file_name = "user://saves/" + save_list[current_save]
	var file = FileAccess.open(file_name, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func launch_game(scene_path : String) -> void:
	ResourceLoader.load_threaded_request(scene_path)
	
	while ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame 
	
	in_main_menu = false
	var new_scene = ResourceLoader.load_threaded_get(scene_path)
	get_tree().change_scene_to_packed(new_scene)

func load_save_data():
	if current_save >= save_list.size():
		return
	var file_name = "user://saves/" + save_list[current_save]
	if !FileAccess.file_exists(file_name):
		return
	var file = FileAccess.open(file_name, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	
	return data

func load_game(save: int) -> void:
	current_save = save
	var data = load_save_data()
	
	if data:
		await launch_game(data.level_scene_dir)
		await get_tree().process_frame
		player.health_comp.max_health = data.max_hp
	else:
		save_count += 1
		make_new_save()
