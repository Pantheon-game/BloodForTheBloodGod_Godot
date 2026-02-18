extends Node3D

@export var parent : Node3D
@export var col_box : CollisionShape3D
@onready var anim_player = $AnimationPlayer
@export var damage_node : Area3D
@export var damage = 5.0:
	set(value):
		damage = value
		damage_node.damage = value

func _ready() -> void:
	visibility_changed.connect(_on_visible_changed)

func _on_visible_changed() -> void:
	if visible:
		anim_player.play("slam_default")
	col_box.disabled = not visible

func on_atk() -> void:
	pass
