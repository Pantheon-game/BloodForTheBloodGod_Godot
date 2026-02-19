extends Node3D

@export var parent : Node3D
@export var col_box : CollisionShape3D
@export var slam_timer : Timer
@onready var anim_player = $AnimationPlayer
@export var damage_node : Area3D
@export var damage = 5.0
func _ready() -> void:
	visibility_changed.connect(_on_visible_changed)
	damage_node.damage = damage

func _on_visible_changed() -> void:
	if visible:
		anim_player.play("slam_default")
		col_box.disabled = false
		slam_timer.start(1.5)
		self.top_level = true

func on_atk() -> void:
	pass

func _on_slamend_timeout() -> void:
	col_box.disabled = true
	visible = false
	self.top_level = false
	self.global_position = Vector3.ZERO
