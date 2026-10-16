extends CharacterBody3D
class_name Entity

@export var weight : int = 3
@export var health_comp : Health_comp
@export var height : float = 2.0

@export_group("Stair rays")
@export var stair_ray_down : RayCast3D
@export var stair_ray_front : RayCast3D

@export_group("Stagger variables")
@export var flinch_treshold = 10
@export var knockback_treshold = 30
var flinch_anim_count_max = 1 #-1 of the actual max value
var flinch_anim_count = 0 #it just picks a random number, so it doesn't repeat animation
var base_flinch_dur : float = 0.4
var flinch_over_mult := 1.03 #how much the flinch duration is multiplied by every unit over the flinch treshold
var flinch_anim : Array[Animation]
var knockback_distance := 10
var knockback_speed := 20
var knockback_landing = false
var knockback_can_land = false
var knockback_rising = false
var knockback_anim : Animation

var gravity := 20.0
var gravity_enabled = true

#Stairs
const MAX_STEP_HEIGHT = 0.5
var speed = 12.0
var _snapped_to_stairs_last_frame = false
var _last_frame_was_on_floor = -INF
const CROUCH_TRANSLATE = 0.7
const CROUCH_JUMP_ADD = CROUCH_TRANSLATE * 0.9 # * 0.9 for sourcelike camera jitter in air on crouch, makes for a nice notifier

func _ready() -> void:
	floor_max_angle = deg_to_rad(60.0)
	floor_snap_length = 0.6 #reduce snapping
	health_comp.connect("died", Callable(self, "_on_death"))

func better_move_and_slide(delta: float) -> void:
	if not _snap_up_stairs_check(delta):
		move_and_slide() #Quite literally makes you move
		_snap_down_to_stairs_check()

func _physics_process(delta: float) -> void: 
	if gravity_enabled:
		velocity.y -= gravity * delta 
	if is_on_floor(): _last_frame_was_on_floor = Engine.get_physics_frames()
	
	better_move_and_slide(delta)

func toggle_gravity() -> void:
	gravity_enabled = !gravity_enabled

func stagger_check(stagger_force: float, uplift_force: float) -> void: 
	if stagger_force >= flinch_treshold && stagger_force < knockback_treshold:
		flinch(stagger_force)
	elif stagger_force >= knockback_treshold:
		knockback(stagger_force, uplift_force)

func flinch(stagger_force: float) -> void:
	pass
	
func knockback(stagger_force: float, uplift_force: float) -> void:
	pass

func _on_death() -> void:
	pass

func is_surface_too_steep(normal : Vector3) -> bool:
	return normal.angle_to(Vector3.UP) > self.floor_max_angle

func _run_body_test_motion(from : Transform3D, motion : Vector3, result = null) -> bool:
	if not result: result = PhysicsTestMotionResult3D.new()
	var params = PhysicsTestMotionParameters3D.new()
	params.from = from
	params.motion = motion
	return PhysicsServer3D.body_test_motion(self.get_rid(), params, result)

#func _save_camera_pos_for_smoothing():
	#if _saved_camera_global_pos == null and camera_smooth:
		#_saved_camera_global_pos = camera_smooth.global_position
#
#func _slide_camera_smooth_back_to_origin(delta):
	#if camera_smooth:
		#if _saved_camera_global_pos == null: return
		#camera_smooth.global_position.y = _saved_camera_global_pos.y
		#camera_smooth.position.y = clampf(camera_smooth.position.y, -CROUCH_TRANSLATE, CROUCH_TRANSLATE) # Clamp incase teleported
		#var move_amount = max(self.velocity.length() * delta, speed/2 * delta)
		#camera_smooth.position.y = move_toward(camera_smooth.position.y, 0.0, move_amount)
		#_saved_camera_global_pos = camera_smooth.global_position
		#if camera_smooth.position.y == 0:
			#_saved_camera_global_pos = null # Stop smoothing camera

func _snap_down_to_stairs_check() -> void:
	var did_snap := false
	stair_ray_down.force_raycast_update()
	var floor_below : bool = stair_ray_down.is_colliding() and not is_surface_too_steep(stair_ray_down.get_collision_normal())
	var was_on_floor_last_frame = Engine.get_physics_frames() == _last_frame_was_on_floor
	
	if not is_on_floor() and velocity.y <= 0 and (was_on_floor_last_frame or _snapped_to_stairs_last_frame) and floor_below:
		var body_test_result = KinematicCollision3D.new()
		if self.test_move(self.global_transform, Vector3(0,-MAX_STEP_HEIGHT,0), body_test_result):
			var collider = body_test_result.get_collider()
			
			if not (collider is StaticBody3D):
				return 
				
			#_save_camera_pos_for_smoothing()
			var translate_y = body_test_result.get_travel().y
			self.position.y += translate_y
			apply_floor_snap()
			did_snap = true
	_snapped_to_stairs_last_frame = did_snap

func _snap_up_stairs_check(delta) -> bool:
	if not is_on_floor() and not _snapped_to_stairs_last_frame: return false
	if self.velocity.y > 0 or (self.velocity * Vector3(1,0,1)).length() == 0: return false
	
	var expected_move_motion = self.velocity * Vector3(1,0,1) * delta
	var step_pos_with_clearance = self.global_transform.translated(expected_move_motion + Vector3(0, MAX_STEP_HEIGHT * 2, 0))
	
	var down_check_result = KinematicCollision3D.new()
	if self.test_move(step_pos_with_clearance, Vector3(0,-MAX_STEP_HEIGHT*2,0), down_check_result):
		var collider = down_check_result.get_collider()
		
		# FIX: Ensure we are only stepping up on environment nodes
		if not (collider is StaticBody3D):
			return false
		
		var step_height = ((step_pos_with_clearance.origin + down_check_result.get_travel()) - self.global_position).y
		if step_height > MAX_STEP_HEIGHT or step_height <= 0.01 or (down_check_result.get_position() - self.global_position).y > MAX_STEP_HEIGHT: 
			return false
			
		stair_ray_front.global_position = down_check_result.get_position() + Vector3(0,MAX_STEP_HEIGHT,0) + expected_move_motion.normalized() * 0.1
		stair_ray_front.force_raycast_update()
		
		if stair_ray_front.is_colliding() and not is_surface_too_steep(stair_ray_front.get_collision_normal()):
			#_save_camera_pos_for_smoothing()
			self.global_position = step_pos_with_clearance.origin + down_check_result.get_travel()
			apply_floor_snap()
			_snapped_to_stairs_last_frame = true
			return true
	return false


