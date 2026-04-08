@tool
extends EditorScenePostImport

func _post_import(scene):
	# This function runs on the root of the imported scene
	_iterate_children(scene)
	return scene

func _iterate_children(node):
	if node is StaticBody3D:
		# Change line 11 to this:
		node.add_to_group("environment", true)
	
	for child in node.get_children():
		_iterate_children(child)
