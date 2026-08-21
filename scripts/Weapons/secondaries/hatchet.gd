extends Node3D

@export var parent : Node3D
@export var col_box : CollisionShape3D
@export var damage_node : Area3D
@export var visual_node : Node3D

@export var thrown = false
@export var spin_speed := 20.0 # radians per second
var gravity = 0.5
var speed := 40.0

var direction: Vector3 = Vector3.ZERO

func _physics_process(delta: float) -> void:
	if thrown:
		# Move forward
		global_position += direction * speed * delta
		# Spin around local X axis (looks like a thrown axe)
		rotate_object_local(Vector3.LEFT, spin_speed * delta)
		#gravity
		#direction.y -= gravity * delta

func on_atk() -> void:
	if visual_node:
		visual_node.queue_free()
	queue_free()
