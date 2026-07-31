extends Node3D
class_name Camera_Controller

@export var player : Player
@export var Height : float = 1.65
@export var camera : Camera3D
@export var reticle : TextureRect

var max_lock_distance = 40.0
var lock_on_targets : Array[Node] = []

func _physics_process(delta: float) -> void:
	# Calculate where the camera SHOULD be
	var target_position = player.global_position
	target_position.y += Height
	
	# Smoothly interpolate towards the target
	global_position = global_position.lerp(target_position, player.speed * delta)
	
	update_lock_on_targets()
	update_reticle()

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

func update_reticle() -> void:
	if lock_on_targets.is_empty():
		reticle.hide()
		return
		
	reticle.show()
	var best_target = lock_on_targets[0]
	
	# 1. Add the height offset to the enemy's 3D position
	var aim_point = best_target.global_position + Vector3(0, best_target.height/2, 0)
	
	# 2. Unproject the NEW aim point instead of the base global_position
	var screen_pos = camera.unproject_position(aim_point)
	
	reticle.position = screen_pos - (reticle.size / 2.0)
