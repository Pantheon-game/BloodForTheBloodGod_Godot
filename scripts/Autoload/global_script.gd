extends Node

signal enemy_spawned(enemy)
signal player_died(player)
signal wave_started
signal wave_ended
signal paused(value)
signal tabbed(value)

#Save vars
const save_dir_path = "user://saves/"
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


#Other vars
var completed_spawners : Array[String]
var player : Player = null
var main_menu = "res://scenes/UI/main_menu.tscn"
var can_pause = true
var cant_menu = false:
	set(value):
		cant_menu = value
		can_pause = value

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if !DirAccess.dir_exists_absolute(save_dir_path):
		DirAccess.make_dir_absolute(save_dir_path)

func _unhandled_input(_event: InputEvent) -> void:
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

func string_to_vector3(s: String) -> Vector3:
	s = s.replace("(", "").replace(")", "")
	var parts = s.split(",")
	return Vector3(
		parts[0].strip_edges().to_float(),
		parts[1].strip_edges().to_float(),
		parts[2].strip_edges().to_float()
	)

func _on_level_entered() -> void:
	for i in get_tree().get_nodes_in_group("enemy-spawner"):
		if completed_spawners.has(i.spawner_id):
			i.col_box.disabled = true
		else:
			i.col_box.disabled = false

func get_save_count() -> void:
	save_list.clear()
	save_count = 0
	var dir = DirAccess.open(save_dir_path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		
		while file_name != "":
			if !dir.current_is_dir():
				save_list.push_back(file_name)
				save_count += 1
			file_name = dir.get_next()
	
	save_list.sort_custom(func(a, b):
		return a.to_int() < b.to_int()
	)
	
	if FileAccess.file_exists(last_used_save_dir):
		var file = FileAccess.open(last_used_save_dir, FileAccess.READ)
		var data = JSON.parse_string(file.get_as_text())
		if !data or !data.has("save"):
			return
		if data.save != []:
			last_used_save_list.assign(data.save)
			last_used_save = last_used_save_list[0]
			var sorted_list : Array[String]
			for i in last_used_save_list:
				for save_name in save_list:
					if save_name.to_int() == i:
						sorted_list.push_back(save_name)
						break
			for save_name in save_list:
				if !sorted_list.has(save_name):
					sorted_list.push_back(save_name)
			save_list = sorted_list

func get_save_first_int() -> int:
	var existing_indices = []
	
	for file_name in save_list:
		existing_indices.append(file_name.to_int())
	
	existing_indices.sort()
	
	var target = 0
	for index in existing_indices:
		if index == target:
			target += 1
		elif index > target:
			break
			
	return target

func delete_save(index : int) -> void:
	var save_number = save_list[index].to_int()
	var file_name = "user://saves/" + save_list[index]
	DirAccess.remove_absolute(file_name)
	
	if last_used_save_list.has(save_number):
		last_used_save_list.erase(save_number)
	save_list.remove_at(index)
	save_count -= 1
	
	var _data = {
		"save": last_used_save_list
	}
	var _file = FileAccess.open(last_used_save_dir, FileAccess.WRITE)
	_file.store_string(JSON.stringify(_data, "\t"))
	_file.close()

func make_new_save():
	save_list.push_back(str(current_save) + "save.txt")
	var file_name = "user://saves/" + str(current_save) + "save.txt"
	var file = FileAccess.open(file_name, FileAccess.WRITE)
	var data = {
		"max_hp": 0,
		"level_scene_dir": "res://scenes/Levels/test_level.tscn",
		"position": Vector3.ZERO,
		"spawners": [],
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func save_game() -> void:
	var _data = {
		"save": last_used_save_list
	}
	var _file = FileAccess.open(last_used_save_dir, FileAccess.WRITE)
	_file.store_string(JSON.stringify(_data, "\t"))
	_file.close()
	
	var data = {
		"max_hp": player.health_comp.max_health,
		"level_scene_dir": "res://scenes/Levels/test_level.tscn",
		"position": player.global_position,
		"spawners": completed_spawners,
	}
	
	var target_file_name = str(current_save) + "save.txt"
	if !save_list.has(target_file_name):
		save_list.push_back(target_file_name)
	var file_name = "user://saves/" + target_file_name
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
	var target_file_name = str(current_save) + "save.txt"
	if !save_list.has(target_file_name):
		return
	var file_name = "user://saves/" + target_file_name
	if !FileAccess.file_exists(file_name):
		return
	var file = FileAccess.open(file_name, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	
	return data

func load_game(save: int) -> void:
	current_save = save
	var data = load_save_data()
	
	#Assignin values
	completed_spawners.assign(data.spawners)
	
	await launch_game(data.level_scene_dir)
	await get_tree().process_frame
	
	_on_level_entered()
	set_variables(data)


func set_variables(data) -> void:
	player.health_comp.max_health = data.max_hp
	player.global_position = string_to_vector3(data.position)
