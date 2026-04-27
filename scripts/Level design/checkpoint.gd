extends Area3D

@export var col_box : CollisionShape3D

func _ready() -> void:
	global_script.connect("wave_started", Callable(self, "_on_wave_start"))
	global_script.connect("wave_ended", Callable(self, "_on_wave_end"))

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		global_script.save_game()

func _on_wave_start() -> void:
	col_box.disabled = true

func _on_wave_end() -> void:
	col_box.disabled = false
