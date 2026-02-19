extends Node

#Shaders
var shaders: Array[Shader] = [ #simply add new preload for new shader to load
	preload("res://shaders/Player/wendigo.gdshader"),
]
var _warmed_up := false

func _ready() -> void:
	shader_warm_up()

func shader_warm_up() -> void:
	if _warmed_up:
		return

	# Create a tiny SubViewport to render off-screen
	var viewport = SubViewport.new()
	viewport.size = Vector2i(2, 2)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)

	# Add a camera so the viewport actually renders
	var camera = Camera3D.new()
	viewport.add_child(camera)

	# For each shader, create a tiny mesh and render it
	for shader in shaders:
		var mat = ShaderMaterial.new()
		mat.shader = shader

		var mesh_instance = MeshInstance3D.new()
		var quad = QuadMesh.new()
		quad.size = Vector2(0.001, 0.001)
		mesh_instance.mesh = quad
		mesh_instance.material_override = mat
		viewport.add_child(mesh_instance)

	# Wait one frame for everything to render and compile
	await get_tree().process_frame

	# Clean up
	viewport.queue_free()
	_warmed_up = true
