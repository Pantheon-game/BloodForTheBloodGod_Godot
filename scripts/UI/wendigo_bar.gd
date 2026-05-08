extends Control

@export var parent : Player
@export var flask_images : Array[TextureRect]

var image_count : int

func _ready() -> void:
	image_count = flask_images.size()
	parent.connect("wendigo_bar_change", Callable(self, "_on_wendigo_bar_change"))
	_on_wendigo_bar_change()
	
func _on_wendigo_bar_change() -> void:
	for img in flask_images:
		img.visible = false

	if image_count <= 0:
		return

	var index = int(floor(parent.wendigo_bar * (image_count - 1) / parent.wendigo_bar_max))
	if parent.wendigo_bar >= parent.wendigo_bar_max:
		index = image_count - 1

	flask_images[index].visible = true
