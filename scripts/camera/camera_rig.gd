class_name CameraRig
extends Node3D
## Third-person cozy chase camera matching Concepts 1-3.
## Follows raft path position and yaw smoothly (never roll or pitch),
## pulls back as the tower grows, slides toward dock side when moored,
## supports trauma shake for rapid hits, title drift, and picnic dolly.

enum Mode {
	TITLE,
	SAILING,
	DOCKED,
	ACTIVITY,
	PICNIC,
}

@export var base_back_dist: float = 9.4
@export var base_height: float = 6.6
@export var look_ahead_m: float = 4.0
@export var base_look_y: float = 1.6
@export var sail_fov: float = 49.0

@export var dock_back_dist: float = 5.9
@export var dock_height: float = 4.35
@export var dock_look_ahead_m: float = 0.45
@export var dock_fov: float = 41.0
@export var dock_side_offset_m: float = 1.85

@export var activity_back_dist: float = 9.6
@export var activity_height: float = 6.2
@export var activity_side_offset_m: float = 6.2
@export var activity_fov: float = 46.0

@export var tower_look_y_factor: float = 0.58
@export var tower_back_per_m: float = 0.65
@export var tower_up_per_m: float = 0.55
@export var tower_max_extra_m: float = 4.4
@export var pos_smoothing: float = 3.8
@export var yaw_smoothing: float = 2.2
@export var max_shake_m: float = 0.05

var mode: Mode = Mode.SAILING
var target_pos: Vector3 = Vector3.ZERO
var target_yaw: float = 0.0
var tower_height: float = 0.0

var picnic_cam_pos: Vector3 = Vector3.ZERO
var picnic_look_pos: Vector3 = Vector3.ZERO
var _picnic_dolly_t: float = 0.0
var _picnic_start_pos: Vector3 = Vector3.ZERO
var _picnic_start_look: Vector3 = Vector3.ZERO

var _smoothed_pos: Vector3 = Vector3.ZERO
var _smoothed_yaw: float = 0.0
var _current_side_offset: float = 0.0
var _current_back_dist: float = 9.4
var _current_height: float = 6.6
var _current_look_ahead: float = 4.0
var _current_fov: float = 49.0
var _title_phase: float = 0.0
var _shake_trauma: float = 0.0
var _shake_time: float = 0.0
var _initialized: bool = false

var _camera: Camera3D = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera = get_node_or_null("Camera3D") as Camera3D


func get_camera() -> Camera3D:
	if _camera == null:
		_camera = get_node_or_null("Camera3D") as Camera3D
	return _camera


func snap_to(raft_pos: Vector3, raft_yaw: float, height: float = 0.0) -> void:
	target_pos = raft_pos
	target_yaw = raft_yaw
	tower_height = height
	_smoothed_pos = raft_pos
	_smoothed_yaw = raft_yaw
	_current_side_offset = _target_side_for_mode()
	_current_back_dist = _target_back_for_mode()
	_current_height = _target_height_for_mode()
	_current_look_ahead = _target_look_ahead_for_mode()
	_current_fov = _target_fov_for_mode()
	_initialized = true
	_apply_camera_pose(0.0)


func _target_side_for_mode() -> float:
	match mode:
		Mode.DOCKED: return dock_side_offset_m
		Mode.TITLE: return 2.8
		Mode.ACTIVITY: return activity_side_offset_m
		_: return 0.0


func _target_back_for_mode() -> float:
	match mode:
		Mode.DOCKED: return dock_back_dist
		Mode.ACTIVITY: return activity_back_dist
		_: return base_back_dist


func _target_height_for_mode() -> float:
	match mode:
		Mode.DOCKED: return dock_height
		Mode.ACTIVITY: return activity_height
		_: return base_height


func _target_look_ahead_for_mode() -> float:
	match mode:
		Mode.DOCKED: return dock_look_ahead_m
		Mode.ACTIVITY: return 0.8
		_: return look_ahead_m


func _target_fov_for_mode() -> float:
	match mode:
		Mode.DOCKED: return dock_fov
		Mode.ACTIVITY: return activity_fov
		_: return sail_fov


func set_mode(new_mode: Mode) -> void:
	if mode == new_mode:
		return
	mode = new_mode
	if mode == Mode.PICNIC:
		_picnic_dolly_t = 0.0
		_picnic_start_pos = global_position
		var cam: Camera3D = get_camera()
		if cam != null:
			_picnic_start_look = cam.global_position - cam.global_basis.z * 8.0


func add_shake(amount: float = 1.0) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	if not _initialized:
		return
	if mode == Mode.PICNIC:
		_picnic_dolly_t = minf(1.0, _picnic_dolly_t + delta / 3.0)
		var ease_t: float = _picnic_dolly_t * _picnic_dolly_t * (3.0 - 2.0 * _picnic_dolly_t)
		global_position = _picnic_start_pos.lerp(picnic_cam_pos, ease_t)
		var look_pt: Vector3 = _picnic_start_look.lerp(picnic_look_pos, ease_t)
		var cam: Camera3D = get_camera()
		if cam != null:
			cam.position = Vector3.ZERO
			cam.look_at(look_pt, Vector3.UP)
		return

	var pos_alpha: float = 1.0 - exp(-pos_smoothing * delta)
	var yaw_alpha: float = 1.0 - exp(-yaw_smoothing * delta)
	_smoothed_pos = _smoothed_pos.lerp(target_pos, pos_alpha)
	_smoothed_yaw = lerp_angle(_smoothed_yaw, target_yaw, yaw_alpha)

	_current_side_offset = lerpf(_current_side_offset, _target_side_for_mode(), pos_alpha)
	_current_back_dist = lerpf(_current_back_dist, _target_back_for_mode(), pos_alpha)
	_current_height = lerpf(_current_height, _target_height_for_mode(), pos_alpha)
	_current_look_ahead = lerpf(_current_look_ahead, _target_look_ahead_for_mode(), pos_alpha)
	_current_fov = lerpf(_current_fov, _target_fov_for_mode(), pos_alpha)

	if mode == Mode.TITLE:
		_title_phase += delta * 0.35

	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 4.0) # 0.25 s decay
		_shake_time += delta * 45.0

	_apply_camera_pose(delta)


func _apply_camera_pose(_delta: float) -> void:
	var yaw_basis := Basis(Vector3.UP, _smoothed_yaw)
	var extra_back: float = minf(tower_height * tower_back_per_m, tower_max_extra_m)
	var extra_up: float = minf(tower_height * tower_up_per_m, tower_max_extra_m)
	var title_drift_x: float = sin(_title_phase) * 0.85 if mode == Mode.TITLE else 0.0
	var title_drift_y: float = cos(_title_phase * 0.7) * 0.35 if mode == Mode.TITLE else 0.0

	# Raft forward along path is local -Z; camera zooms in when DOCKED and pulls back out when SAILING
	var local_offset := Vector3(_current_side_offset + title_drift_x, _current_height + extra_up + title_drift_y, _current_back_dist + extra_back)
	global_position = _smoothed_pos + yaw_basis * local_offset

	var look_side: float = _current_side_offset * (0.65 if mode == Mode.ACTIVITY else 0.35)
	var look_offset := Vector3(look_side, base_look_y + tower_height * tower_look_y_factor, -_current_look_ahead)
	var look_target: Vector3 = _smoothed_pos + yaw_basis * look_offset

	var cam: Camera3D = get_camera()
	if cam != null:
		cam.fov = _current_fov
		var shake_off := Vector3.ZERO
		if _shake_trauma > 0.001:
			var mag: float = _shake_trauma * _shake_trauma * max_shake_m
			shake_off = Vector3(sin(_shake_time * 1.3) * mag, cos(_shake_time * 1.9) * mag * 0.7, 0.0)
		cam.position = shake_off
		cam.look_at(look_target, Vector3.UP)
		# Keep camera strictly unrolled
		var e: Vector3 = cam.rotation
		cam.rotation = Vector3(e.x, e.y, 0.0)
