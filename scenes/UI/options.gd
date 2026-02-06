extends Control

@export var elements : Dictionary[String, Control]
@export var graphics_buttons : Dictionary[String, OptionButton]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for i in graphics_buttons:
		graphics_buttons[i].select(graphics_buttons[i].item_count-1)
