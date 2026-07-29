@tool
extends EditorScenePostImport

func _post_import(scene):
	_iterate_children(scene)
	_generate_occluder(scene)
	return scene


func _iterate_children(node):
	if node is StaticBody3D:
		node.add_to_group("environment", true)

	for child in node.get_children():
		_iterate_children(child)


func _generate_occluder(scene: Node3D):
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()

	_collect_meshes(scene, scene, vertices, indices)

	if vertices.is_empty():
		print("No meshes found for occluder generation.")
		return

	var occ := ArrayOccluder3D.new()
	occ.set_arrays(vertices, indices)

	var inst := OccluderInstance3D.new()
	inst.occluder = occ

	scene.add_child(inst)
	inst.owner = scene

func _get_transform_to_root(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var current := node

	while current != root:
		t = current.transform * t
		current = current.get_parent()

	return t

func _collect_meshes(
	node: Node,
	root: Node3D,
	vertices: PackedVector3Array,
	indices: PackedInt32Array
):
	if node is MeshInstance3D and node.mesh:
		var mesh = node.mesh
		var transform = _get_transform_to_root(node, root)

		for s in mesh.get_surface_count():
			var arrays = mesh.surface_get_arrays(s)

			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var inds: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

			if verts.is_empty():
				continue

			var base := vertices.size()

			for v in verts:
				vertices.append(transform * v)

			if inds.is_empty():
				for i in range(0, verts.size(), 3):
					indices.append(base + i)
					indices.append(base + i + 1)
					indices.append(base + i + 2)
			else:
				for i in inds:
					indices.append(base + i)

	for child in node.get_children():
		_collect_meshes(child, root, vertices, indices)
