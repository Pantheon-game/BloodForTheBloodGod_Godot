extends CharacterBody3D
class_name Entity

@export var weight : int = 3
@export var health_comp : Node3D

@export var camera : Camera3D
@export var camera_smooth : Node3D

@export_group("Stair rays")
@export var stair_ray_down : RayCast3D
@export var stair_ray_front : RayCast3D

const gravity := 20.0

#Stairs
const MAX_STEP_HEIGHT = 0.5
var speed = 12.0
var _snapped_to_stairs_last_frame = false
var _last_frame_was_on_floor = -INF
var _saved_camera_global_pos = null
const CROUCH_TRANSLATE = 0.7
const CROUCH_JUMP_ADD = CROUCH_TRANSLATE * 0.9 # * 0.9 for sourcelike camera jitter in air on crouch, makes for a nice notifier

func _ready() -> void:
	floor_max_angle = 65
	floor_snap_length = 0.0 #reduce snapping
	health_comp.connect("died", Callable(self, "_on_death"))

func _physics_process(delta: float) -> void: 
	if is_on_floor(): _last_frame_was_on_floor = Engine.get_physics_frames()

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

func _save_camera_pos_for_smoothing():
	if _saved_camera_global_pos == null and camera_smooth:
		_saved_camera_global_pos = camera_smooth.global_position

func _slide_camera_smooth_back_to_origin(delta):
	if camera_smooth:
		if _saved_camera_global_pos == null: return
		camera_smooth.global_position.y = _saved_camera_global_pos.y
		camera_smooth.position.y = clampf(camera_smooth.position.y, -CROUCH_TRANSLATE, CROUCH_TRANSLATE) # Clamp incase teleported
		var move_amount = max(self.velocity.length() * delta, speed/2 * delta)
		camera_smooth.position.y = move_toward(camera_smooth.position.y, 0.0, move_amount)
		_saved_camera_global_pos = camera_smooth.global_position
		if camera_smooth.position.y == 0:
			_saved_camera_global_pos = null # Stop smoothing camera

func _snap_down_to_stairs_check() -> void:
	var did_snap := false
	stair_ray_down.force_raycast_update()
	var floor_below : bool = stair_ray_down.is_colliding() and not is_surface_too_steep(stair_ray_down.get_collision_normal())
	var was_on_floor_last_frame = Engine.get_physics_frames() == _last_frame_was_on_floor
	if not is_on_floor() and velocity.y <= 0 and (was_on_floor_last_frame or _snapped_to_stairs_last_frame) and floor_below:
		var body_test_result = KinematicCollision3D.new()
		if self.test_move(self.global_transform, Vector3(0,-MAX_STEP_HEIGHT,0), body_test_result):
			_save_camera_pos_for_smoothing()
			var translate_y = body_test_result.get_travel().y
			self.position.y += translate_y
			apply_floor_snap()
			did_snap = true
	_snapped_to_stairs_last_frame = did_snap

func _snap_up_stairs_check(delta) -> bool:
	if not is_on_floor() and not _snapped_to_stairs_last_frame: return false
	# Don't snap stairs if trying to jump, also no need to check for stairs ahead if not moving
	if self.velocity.y > 0 or (self.velocity * Vector3(1,0,1)).length() == 0: return false
	var expected_move_motion = self.velocity * Vector3(1,0,1) * delta
	var step_pos_with_clearance = self.global_transform.translated(expected_move_motion + Vector3(0, MAX_STEP_HEIGHT * 2, 0))
	# Run a body_test_motion slightly above the pos we expect to move to, towards the floor.
	#  We give some clearance above to ensure there's ample room for the player.
	#  If it hits a step <= MAX_STEP_HEIGHT, we can teleport the player on top of the step
	#  along with their intended motion forward.
	var down_check_result = KinematicCollision3D.new()
	if (self.test_move(step_pos_with_clearance, Vector3(0,-MAX_STEP_HEIGHT*2,0), down_check_result)
	and (down_check_result.get_collider().is_class("StaticBody3D") 
	or down_check_result.get_collider().is_class("CSGShape3D"))):
		var step_height = ((step_pos_with_clearance.origin + down_check_result.get_travel()) - self.global_position).y
		# Note I put the step_height <= 0.01 in just because I noticed it prevented some physics glitchiness
		# 0.02 was found with trial and error. Too much and sometimes get stuck on a stair. Too little and can jitter if running into a ceiling.
		# The normal character controller (both jolt & default) seems to be able to handled steps up of 0.1 anyway
		if step_height > MAX_STEP_HEIGHT or step_height <= 0.01 or (down_check_result.get_position() - self.global_position).y > MAX_STEP_HEIGHT: 
			return false
		stair_ray_front.global_position = down_check_result.get_position() + Vector3(0,MAX_STEP_HEIGHT,0) + expected_move_motion.normalized() * 0.1
		stair_ray_front.force_raycast_update()
		if stair_ray_front.is_colliding() and not is_surface_too_steep(stair_ray_front.get_collision_normal()):
			_save_camera_pos_for_smoothing()
			self.global_position = step_pos_with_clearance.origin + down_check_result.get_travel()
			apply_floor_snap()
			_snapped_to_stairs_last_frame = true
			return true
	return false
