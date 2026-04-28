extends Node3D

@export var waves : Array[Wave]
@export var col_box : CollisionShape3D
@export var spawner_id : String

#Wave logic
var max_waves = 0
var current_wave = -1

#
var min_enemy_count = 2
var enemy_count = 0

func _ready() -> void:
	max_waves = waves.size() - 1
	for a in range(waves.size()):
		for i in range(waves[a].enemies.size()):
			waves[a].enemies[i].connect("enemy_died", Callable(self, "_on_enemy_death"))
			waves[a].enemies[i].visible = false
			waves[a].enemies[i].process_mode = Node.PROCESS_MODE_DISABLED

func spawn_wave() -> void:
	global_script.emit_signal("wave_started")
	current_wave += 1
	var wave  = waves[current_wave]
	for i in range(wave.enemies.size()):
		enemy_count += 1
		wave.enemies[i].visible = true
		wave.enemies[i].process_mode = Node.PROCESS_MODE_PAUSABLE
		await get_tree().create_timer(0.1).timeout #Delay each enemy spawn by 0.1 seconds, no frame drops

func _on_enemy_death() -> void:
	enemy_count -= 1
	if enemy_count < min_enemy_count and max_waves > current_wave:
		spawn_wave()
	elif enemy_count <= 0:
		global_script.emit_signal("wave_ended")
		global_script.completed_spawners.push_back(spawner_id)
		global_script.save_game()
		col_box.disabled = true

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		spawn_wave()
		col_box.disabled = true
