class_name RaftFloater
extends Node
## Deterministic spring-damper flotation simulation for the Critter Raft.
## Drives the parent AnimatableBody3D (Raft) strictly inside _physics_process
## so stacked RigidBody3D critters ride stably by friction without jitter.

@export_group("Spring & Damper")
@export var k_roll: float = 16.0
@export_range(1.5, 8.0, 0.1) var c_roll: float = 3.6
@export var k_pitch: float = 20.0
@export var c_pitch: float = 4.0
@export var k_heave: float = 30.0
@export var c_heave: float = 5.0
@export var max_tilt_deg: float = 14.0

@export_group("Waves")
@export_range(0.0, 2.0, 0.05) var wave_scale: float = 1.0
@export var roll_wave_amp_deg: float = 1.5
@export var roll_wave_freq_hz: float = 0.30
@export var pitch_wave_amp_deg: float = 1.0
@export var pitch_wave_freq_hz: float = 0.25
@export var heave_wave_amp_m: float = 0.04
@export var heave_wave_freq_hz: float = 0.35

@export_group("Loads & Controls")
@export var lean_max_deg: float = 5.0
@export var lean_smoothing: float = 6.0
@export var sink_per_kg: float = 0.0024
@export var max_sink_m: float = 0.14
@export var deck_top_local_y: float = 0.25

var roll_deg: float = 0.0
var roll_vel_deg: float = 0.0
var pitch_deg: float = 0.0
var pitch_vel_deg: float = 0.0
var heave_m: float = 0.0
var heave_vel_m: float = 0.0

var moored: bool = true
var god_mode: bool = false

var base_position: Vector3 = Vector3.ZERO
var base_yaw_rad: float = 0.0
var current_speed_mps: float = 0.0
var current_yaw_rate_rad: float = 0.0

var lean_input: float = 0.0 # -1 (lean left) to +1 (lean right)
var _smoothed_lean: float = 0.0

var tower_mass_kg: float = 0.0
var tower_com_local: Vector3 = Vector3.ZERO

var _wave_time: float = 0.0
var _swell_active: bool = false
var _swell_elapsed: float = 0.0
var _swell_duration: float = 2.5
var _swell_amp_deg: float = 5.0
var _swell_sign: float = 1.0

var _raft: AnimatableBody3D = null


func _ready() -> void:
	_raft = get_parent() as AnimatableBody3D
	if _raft != null:
		base_position = _raft.global_position
		base_yaw_rad = _raft.global_rotation.y


func set_section_waves(roll_amp: float, roll_freq: float, pitch_amp: float, pitch_freq: float, heave_amp: float) -> void:
	roll_wave_amp_deg = roll_amp
	roll_wave_freq_hz = roll_freq
	pitch_wave_amp_deg = pitch_amp
	pitch_wave_freq_hz = pitch_freq
	heave_wave_amp_m = heave_amp


func set_pose_from_path(world_pos: Vector3, yaw_rad: float, speed_mps: float, yaw_rate_rad: float) -> void:
	base_position = world_pos
	base_yaw_rad = yaw_rad
	current_speed_mps = speed_mps
	current_yaw_rate_rad = yaw_rate_rad


func update_tower_load(mass_kg: float, com_local: Vector3) -> void:
	tower_mass_kg = mass_kg
	tower_com_local = com_local


func apply_rapid_hit(roll_kick_deg_s: float, pitch_kick_deg_s: float = 0.0) -> void:
	if god_mode or moored:
		return
	roll_vel_deg += roll_kick_deg_s * wave_scale
	pitch_vel_deg += pitch_kick_deg_s * wave_scale


func trigger_swell(direction_sign: float = 1.0, amp_deg: float = 5.0, duration: float = 2.5) -> void:
	if god_mode or moored:
		return
	_swell_active = true
	_swell_elapsed = 0.0
	_swell_duration = maxf(0.5, duration)
	_swell_amp_deg = amp_deg
	_swell_sign = 1.0 if direction_sign >= 0.0 else -1.0


func reset_state(world_pos: Vector3, yaw_rad: float) -> void:
	base_position = world_pos
	base_yaw_rad = yaw_rad
	roll_deg = 0.0
	roll_vel_deg = 0.0
	pitch_deg = 0.0
	pitch_vel_deg = 0.0
	heave_m = 0.0
	heave_vel_m = 0.0
	lean_input = 0.0
	_smoothed_lean = 0.0
	tower_mass_kg = 0.0
	tower_com_local = Vector3.ZERO
	_swell_active = false
	_apply_raft_transform()


func _physics_process(delta: float) -> void:
	if _raft == null:
		return
	_wave_time += delta
	_smoothed_lean = lerpf(_smoothed_lean, clampf(lean_input, -1.0, 1.0), 1.0 - exp(-lean_smoothing * delta))

	var eff_wave_scale: float = 0.0 if god_mode else wave_scale
	var moored_mult: float = 0.2 if moored else 1.0

	var r_amp: float = (1.5 if moored else roll_wave_amp_deg) * moored_mult * eff_wave_scale
	var r_freq: float = 0.30 if moored else roll_wave_freq_hz
	var p_amp: float = (1.0 if moored else pitch_wave_amp_deg) * moored_mult * eff_wave_scale
	var p_freq: float = 0.25 if moored else pitch_wave_freq_hz
	var h_amp: float = (0.04 if moored else heave_wave_amp_m) * moored_mult * eff_wave_scale

	var wave_roll: float = r_amp * (sin(TAU * r_freq * _wave_time) + 0.4 * sin(TAU * r_freq * 1.7 * _wave_time + 0.9))
	var wave_pitch: float = p_amp * (sin(TAU * p_freq * _wave_time + 1.3) + 0.4 * sin(TAU * p_freq * 1.7 * _wave_time + 2.1))
	var wave_heave: float = h_amp * (sin(TAU * heave_wave_freq_hz * _wave_time + 0.4) + 0.4 * sin(TAU * heave_wave_freq_hz * 1.7 * _wave_time))

	var swell_roll: float = 0.0
	if _swell_active:
		_swell_elapsed += delta
		if _swell_elapsed >= _swell_duration:
			_swell_active = false
		else:
			var t: float = _swell_elapsed / _swell_duration
			swell_roll = _swell_sign * _swell_amp_deg * eff_wave_scale * sin(t * PI)

	# Static load tilt from tower CoM relative to deck center (GDD Section 3.2)
	var mass_factor: float = tower_mass_kg / 20.0
	# Positive local X offset tilts right (negative Z rotation in Godot right-handed coords -> we define roll_deg > 0 = lean right)
	var load_roll: float = 0.0 if god_mode else clampf(12.0 * tower_com_local.x * mass_factor, -10.0, 10.0)
	var load_pitch: float = 0.0 if god_mode else clampf(9.0 * tower_com_local.z * mass_factor, -10.0, 10.0)

	# Player lean counters roll up to 5 deg (lean_input > 0 leans right, < 0 leans left)
	var lean_deg: float = 0.0 if moored else (_smoothed_lean * lean_max_deg)

	# Curve lean: 0.8 * speed * yaw_rate (rad/s), capped at 3 deg, toward outside of curve
	var curve_deg: float = 0.0
	if not moored and not god_mode:
		curve_deg = clampf(0.8 * current_speed_mps * current_yaw_rate_rad, -3.0, 3.0)

	var sink_m: float = minf(tower_mass_kg * sink_per_kg, max_sink_m)

	var target_roll: float = wave_roll + swell_roll + load_roll + lean_deg + curve_deg
	var target_pitch: float = wave_pitch + load_pitch
	var target_heave: float = wave_heave - sink_m

	# Soft mooring spring when docked adds gentle stabilization (GDD Section 3.2)
	var eff_k_roll: float = k_roll * (1.4 if moored else 1.0)
	var eff_c_roll: float = c_roll * (1.6 if moored else 1.0)
	var eff_k_pitch: float = k_pitch * (1.4 if moored else 1.0)
	var eff_c_pitch: float = c_pitch * (1.6 if moored else 1.0)

	var roll_acc: float = eff_k_roll * (target_roll - roll_deg) - eff_c_roll * roll_vel_deg
	var pitch_acc: float = eff_k_pitch * (target_pitch - pitch_deg) - eff_c_pitch * pitch_vel_deg
	var heave_acc: float = k_heave * (target_heave - heave_m) - c_heave * heave_vel_m

	roll_vel_deg += roll_acc * delta
	roll_deg += roll_vel_deg * delta
	if roll_deg > max_tilt_deg:
		roll_deg = max_tilt_deg
		if roll_vel_deg > 0.0:
			roll_vel_deg = 0.0
	elif roll_deg < -max_tilt_deg:
		roll_deg = -max_tilt_deg
		if roll_vel_deg < 0.0:
			roll_vel_deg = 0.0

	pitch_vel_deg += pitch_acc * delta
	pitch_deg += pitch_vel_deg * delta
	if pitch_deg > max_tilt_deg:
		pitch_deg = max_tilt_deg
		if pitch_vel_deg > 0.0:
			pitch_vel_deg = 0.0
	elif pitch_deg < -max_tilt_deg:
		pitch_deg = -max_tilt_deg
		if pitch_vel_deg < 0.0:
			pitch_vel_deg = 0.0

	heave_vel_m += heave_acc * delta
	heave_m += heave_vel_m * delta
	heave_m = clampf(heave_m, -0.22, 0.25)

	_apply_raft_transform()


func _apply_raft_transform() -> void:
	if _raft == null:
		return
	var yaw_basis := Basis(Vector3.UP, base_yaw_rad)
	# roll_deg > 0 leans starboard (+X goes down -> negative rotation around local -Z forward = negative Z rotation)
	var tilt_basis := Basis.from_euler(Vector3(deg_to_rad(pitch_deg), 0.0, deg_to_rad(-roll_deg)))
	var final_pos := Vector3(base_position.x, base_position.y + heave_m, base_position.z)
	_raft.global_transform = Transform3D(yaw_basis * tilt_basis, final_pos)
	var wake: Node3D = _raft.get_node_or_null("WakeRing") as Node3D
	if wake != null:
		wake.global_transform = Transform3D(yaw_basis, Vector3(base_position.x, 0.035, base_position.z))


func get_deck_top_world_pos() -> Vector3:
	if _raft == null:
		return base_position + Vector3(0.0, deck_top_local_y, 0.0)
	return _raft.to_global(Vector3(0.0, deck_top_local_y, 0.0))
