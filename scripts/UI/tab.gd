extends CanvasLayer

func _ready() -> void:
	global_script.connect("tabbed", Callable(self, "_on_tab"))

func _on_tab(value) -> void:
	visible = not value
