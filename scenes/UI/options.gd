extends Control

@export var elements : Dictionary[String, Control] #Tabs like "display", "controls"
@export var graphics_buttons : Dictionary[String, OptionButton]

var current_tab = "Display":  #The tab that is currently displayd, not that hard to understand
	set(value):
		elements[current_tab].visible = false
		current_tab = value
		elements[current_tab].visible = true

#Display tab settings
#Returns the text displayd on the button
@onready var preset : String:
	get:
		return graphics_buttons["Preset"].get_item_text(graphics_buttons["Preset"].selected)
@onready var lighting : String:
	get:
		return graphics_buttons["Lighting"].get_item_text(graphics_buttons["Lighting"].selected)
@onready var reflection : String:
	get:
		return graphics_buttons["Reflections"].get_item_text(graphics_buttons["Reflections"].selected)
@onready var shadows : String:
	get:
		return graphics_buttons["Shadows"].get_item_text(graphics_buttons["Shadows"].selected)
@onready var textures : String:
	get:
		return graphics_buttons["Textures"].get_item_text(graphics_buttons["Textures"].selected)
#Functions for changing settings
@onready var graphics_funcs = {
	"Preset": func(): print(preset),
	"Lighting": func(): print(lighting),
	"Reflections": func(): print(reflection),
	"Shadows": func(): print(shadows),
	"Textures": func(): print(textures),
}

func _ready() -> void:
	for i in graphics_buttons: 
		graphics_buttons[i].select(graphics_buttons[i].item_count-1) #Displays text (currently just set to the last one)
		graphics_buttons[i].item_selected.connect(_on_graphics_change.bind(i)) #Triggers the function when value changes

func _on_graphics_change(index, name) -> void:
	graphics_funcs[name].call()

#These functions are for switching tabs
func _on_graphics_pressed() -> void:
	current_tab = "Display"
func _on_controls_pressed() -> void:
	current_tab = "Controls"
func _on_audio_pressed() -> void:
	current_tab = "Audio"
