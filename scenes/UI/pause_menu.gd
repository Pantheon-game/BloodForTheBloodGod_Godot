extends Control
 

func _ready() -> void:
	global_script.connect("paused", Callable(self, "_on_pause"))

func _on_pause(value) -> void:
	visible = not value
