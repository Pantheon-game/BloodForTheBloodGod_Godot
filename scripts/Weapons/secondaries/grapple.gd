extends Node3D

@export var col_box : CollisionShape3D
@export var parent : CharacterBody3D
var direction : Vector3
var speed : float
var thrown : bool = false
var visual_node : Node3D

signal hit(grapple_hook)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemy"):
		emit_signal("hit", body)
		visual_node.queue_free()
		queue_free()
