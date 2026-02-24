extends TextureProgressBar

@export var parent : Node3D

func _ready() -> void:
	parent.connect("wendigo_bar_change", Callable(self, "_on_wendigo_bar_change"))
	
func _on_wendigo_bar_change() -> void:
	value = parent.wendigo_bar
	
