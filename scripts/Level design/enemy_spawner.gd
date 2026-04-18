extends Node3D

@export var waves : Array[Wave]

var max_waves
var current_wave = 0
var next_wave = 0

func _ready() -> void:
	max_waves = waves.size()
	var wave  := waves[0]
	for i in range(wave.enemies.size()):
		wave.enemies[i].visible = false
		wave.enemies[i].process_mode = Node.PROCESS_MODE_DISABLED

func _on_area_3d_body_entered(body: Node3D) -> void:
	if next_wave >= max_waves:
		return
	
	if body.is_in_group("player"):
		var wave  = waves[next_wave]
		for i in range(wave.enemies.size()):
			wave.enemies[i].visible = true
			wave.enemies[i].process_mode = Node.PROCESS_MODE_PAUSABLE
			current_wave = next_wave
			next_wave += 1
