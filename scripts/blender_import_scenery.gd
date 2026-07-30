@tool
extends EditorScenePostImport

func _post_import(scene):
	_iterate_children(scene)
	return scene


func _iterate_children(node):
	if node is StaticBody3D:
		node.add_to_group("environment", true)

	for child in node.get_children():
		_iterate_children(child)
