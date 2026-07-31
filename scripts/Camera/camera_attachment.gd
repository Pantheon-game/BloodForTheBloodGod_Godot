extends Node3D
class_name Camera_Controller

@export var player : Player
@export var Height : float = 1.65
@export var camera : Camera3D
@export var reticle : TextureRect

var max_lock_distance = 40.0
var lock_on_targets : Array[Entity] = []
var lock_on_main : Entity = null
var locked_on = false
var lock_on_rotation_speed = 1.0

func _physics_process(delta: float) -> void:
	var target_position = player.global_position
	target_position.y += Height
	
	# Smoothly interpolate towards the target
	global_position = global_position.lerp(target_position, player.speed * delta)
	
	if locked_on:
		apply_lock_on_rotation()
	
	update_lock_on_targets()
	update_reticle()

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("lock on"):
		locked_on = !locked_on

func update_lock_on_targets() -> void:
	var damageables = get_tree().get_nodes_in_group("enemy")
	var scored_targets = []
	
	var camera_forward = -camera.global_transform.basis.z.normalized()
	
	for target in damageables:
		if target.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var distance = camera.global_position.distance_to(target.global_position)
		if distance > max_lock_distance:
			continue
			
		var dir_to_target = (target.global_position - camera.global_position).normalized()
		var angle_alignment = camera_forward.dot(dir_to_target)
		
		# Skip targets who are not visible to the camera (behind or to the side)
		if angle_alignment < 0.6:
			continue
			
		# Calculate the score, based on distance to player and angle from camera center
		var score = (angle_alignment * 100.0) - distance
		
		scored_targets.append({
			"node": target,
			"score": score
		})
	scored_targets.sort_custom(func(a, b): return a["score"] > b["score"])
	
	lock_on_targets.clear()
	for item in scored_targets:
		lock_on_targets.append(item["node"])
	if !locked_on and lock_on_targets.size() > 0:
		lock_on_main = lock_on_targets[0]

func update_reticle() -> void:
	if lock_on_targets.is_empty():
		reticle.hide()
		return
	
	reticle.show()
	
	# 1. Add the height offset to the enemy's 3D position
	var aim_point = lock_on_main.global_position + Vector3(0, lock_on_main.height/2, 0)
	
	# 2. Unproject the NEW aim point instead of the base global_position
	var screen_pos = camera.unproject_position(aim_point)
	
	reticle.position = screen_pos - (reticle.size / 2.0)

func apply_lock_on_rotation() -> void:
	if lock_on_main == null:
		for target in lock_on_targets:
			if target != lock_on_main:
				lock_on_main = target
				continue

	var target_pos = lock_on_main.global_position
	target_pos.y = global_position.y # Ignore vertical difference

	var dir = (target_pos - global_position).normalized()
	var target_yaw = atan2(-dir.x, -dir.z)

	rotation.y = lerp_angle(rotation.y, target_yaw, get_physics_process_delta_time() * lock_on_rotation_speed)
