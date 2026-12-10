class_name Critter
extends RigidBody3D
## Modular physics passenger for Critter Raft.
## Visual squash, bob, and worried wiggle run exclusively on the Visual child
## so the RigidBody3D physics simulation stays jitter-free.

signal landed(critter: Critter, contact_pos: Vector3, other_body: Node)
signal went_overboard(critter: Critter)

enum State {
	ON_DOCK,
	HOPPING,
	HELD,
	FALLING,
	STACKED,
	SWIMMING,
	PICNIC,
}

const ANIM_RANGES := {
	"idle": Vector2(0.0, 29.0 / 24.0),
	"cheer": Vector2(30.0 / 24.0, 59.0 / 24.0),
	"swim": Vector2(90.0 / 24.0, 119.0 / 24.0),
}

const GHOST_RIM_MAT_PATH := "res://assets/materials/held_ghost_rim.tres"
static var _cached_ghost_rim_mat: Material = null

@export var critter_id: String = "hippo"
@export var display_name: String = "Hippo"
@export var weight_class: String = "heavy" # heavy, medium, light
@export var collider_height: float = 0.76
@export var footprint_radius: float = 0.42
@export var is_flutterer: bool = false
@export var is_slippery: bool = false
@export var anim_track_name: String = "clip"
@export var squeak_pitch_base: float = 1.0

var state: State = State.ON_DOCK
var current_anim: String = "idle"
var anim_speed: float = 1.0
var is_worried: bool = false
var settled_time: float = 0.0
var has_landed_once: bool = false
var is_god_frozen: bool = false

var _anim_player: AnimationPlayer = null
var _anim_time: float = 0.0
var _meshes: Array[MeshInstance3D] = []
var _visual: Node3D = null
var _visual_base_pos: Vector3 = Vector3.ZERO
var _visual_base_rot: Vector3 = Vector3.ZERO
var _visual_base_scale: Vector3 = Vector3.ONE
var _squash_scale: Vector3 = Vector3.ONE
var _squash_tween: Tween = null
var _wiggle_timer: float = 0.0
var _settle_assist_timer: float = 0.0
var _bob_phase: float = 0.0
var _hop_tween: Tween = null
var _surface_tilt_rad: float = 0.0
var _surface_normal: Vector3 = Vector3.UP
var _has_support_contact: bool = false
var _flutter_phase: float = 0.0
var _swim_slot_index: int = 0
var _swim_phase: float = 0.0
var _base_linear_damp: float = 0.2
var _base_angular_damp: float = 1.2
var reference_velocity: Vector3 = Vector3.ZERO # Raft translational velocity for Galilean-invariant damping


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Node3D
	if _visual != null:
		_visual_base_pos = _visual.position
		_visual_base_rot = _visual.rotation
		_visual_base_scale = _visual.scale
	_find_model_parts(self)
	_bob_phase = randf() * TAU
	_swim_phase = randf() * TAU
	_flutter_phase = randf() * TAU
	_anim_time = randf() * 1.1
	_base_linear_damp = linear_damp
	_base_angular_damp = angular_damp
	contact_monitor = true
	max_contacts_reported = 6
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_apply_anim_frame(0.0)


func _find_model_parts(node: Node) -> void:
	for ch in node.get_children():
		if ch is AnimationPlayer and _anim_player == null:
			_anim_player = ch as AnimationPlayer
			_anim_player.stop()
		elif ch is MeshInstance3D:
			var mi: MeshInstance3D = ch as MeshInstance3D
			_meshes.append(mi)
		_find_model_parts(ch)


func _get_ghost_rim_mat() -> Material:
	if _cached_ghost_rim_mat == null and ResourceLoader.exists(GHOST_RIM_MAT_PATH):
		_cached_ghost_rim_mat = load(GHOST_RIM_MAT_PATH) as Material
	return _cached_ghost_rim_mat


func set_anim(anim_name: String, speed: float = 1.0) -> void:
	if not ANIM_RANGES.has(anim_name):
		anim_name = "idle"
	if current_anim != anim_name:
		current_anim = anim_name
		_anim_time = 0.0
	anim_speed = speed


func set_worried(worried: bool) -> void:
	if is_worried == worried:
		return
	is_worried = worried
	if state == State.STACKED:
		if is_worried:
			set_anim("cheer", 0.6)
		else:
			set_anim("idle", 1.0)


func enter_dock_state() -> void:
	state = State.ON_DOCK
	_cancel_tweens()
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gravity_scale = 1.0
	is_worried = false
	is_god_frozen = false
	_set_held_visual(false)
	set_anim("idle", 1.0)
	_reset_visual_offset()


func enter_held_state() -> void:
	state = State.HELD
	_cancel_tweens()
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gravity_scale = 1.0
	is_worried = false
	is_god_frozen = false
	has_landed_once = false
	settled_time = 0.0
	_set_held_visual(true)
	set_anim("idle", 1.0)


func release_drop() -> void:
	state = State.FALLING
	_cancel_tweens()
	_set_held_visual(false)
	_reset_visual_offset()
	freeze = false
	sleeping = false
	collision_layer = 4 # Layer 3: Critters
	collision_mask = 7  # Layers 1+2+3: World, Raft, Critters
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	linear_damp = _base_linear_damp
	angular_damp = _base_angular_damp
	gravity_scale = 0.6 if is_flutterer else 1.0
	has_landed_once = false
	settled_time = 0.0
	_settle_assist_timer = 0.0
	set_anim("idle", 1.0)


func enter_stacked_direct() -> void:
	state = State.STACKED
	_cancel_tweens()
	_set_held_visual(false)
	_reset_visual_offset()
	freeze = false
	sleeping = false
	collision_layer = 4
	collision_mask = 7
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	linear_damp = _base_linear_damp
	angular_damp = _base_angular_damp
	gravity_scale = 1.0
	has_landed_once = true
	settled_time = 0.0
	set_anim("idle", 1.0)


func enter_swimming_state(slot_idx: int) -> void:
	state = State.SWIMMING
	_swim_slot_index = slot_idx
	_cancel_tweens()
	_set_held_visual(false)
	_reset_visual_offset()
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gravity_scale = 1.0
	is_worried = false
	is_god_frozen = false
	set_anim("swim", 1.25)
	went_overboard.emit(self)


func enter_picnic_state() -> void:
	state = State.PICNIC
	_cancel_tweens()
	_set_held_visual(false)
	_reset_visual_offset()
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 0
	collision_mask = 0
	is_worried = false
	is_god_frozen = false
	set_anim("cheer", 1.0)


func hop_to(target_pos: Vector3, target_yaw: float, duration: float, arc_height: float, on_done: Callable = Callable()) -> void:
	state = State.HOPPING
	_cancel_tweens()
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 0
	collision_mask = 0
	_set_held_visual(false)
	set_anim("cheer", 1.1)
	var start_pos: Vector3 = global_position
	var start_yaw: float = global_rotation.y
	var delta_yaw: float = wrapf(target_yaw - start_yaw, -PI, PI)
	_hop_tween = create_tween()
	_hop_tween.tween_method(func(t: float) -> void:
		var p: Vector3 = start_pos.lerp(target_pos, t)
		p.y += sin(t * PI) * arc_height
		global_position = p
		global_rotation = Vector3(0.0, start_yaw + delta_yaw * t, 0.0)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if on_done.is_valid():
		_hop_tween.tween_callback(on_done)


func trigger_landing_squash() -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_scale = Vector3(1.15, 0.82, 1.15)
	_squash_tween = create_tween()
	_squash_tween.tween_property(self, "_squash_scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func trigger_impact_wiggle(duration: float = 0.15) -> void:
	_wiggle_timer = maxf(_wiggle_timer, duration)


func set_god_frozen(enabled: bool) -> void:
	is_god_frozen = enabled
	if state == State.STACKED:
		freeze = enabled
		if enabled:
			freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
		else:
			sleeping = false


func is_resting(vel_thresh: float = 0.08, ang_thresh: float = 0.12) -> bool:
	if state != State.STACKED:
		return false
	if is_god_frozen or sleeping:
		return true
	return linear_velocity.length() < vel_thresh and angular_velocity.length() < ang_thresh


func get_top_world_y() -> float:
	return global_position.y + collider_height


func _set_held_visual(held: bool) -> void:
	var rim: Material = _get_ghost_rim_mat() if held else null
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.transparency = 0.30 if held else 0.0
			mi.material_overlay = rim


func _reset_visual_offset() -> void:
	_squash_scale = Vector3.ONE
	_wiggle_timer = 0.0
	if _visual != null:
		_visual.position = _visual_base_pos
		_visual.rotation = _visual_base_rot
		_visual.scale = _visual_base_scale


func _cancel_tweens() -> void:
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
		_hop_tween = null
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
		_squash_tween = null


func _on_body_entered(body: Node) -> void:
	if state == State.FALLING:
		state = State.STACKED
		has_landed_once = true
		gravity_scale = 1.0
		_settle_assist_timer = 0.5
		angular_damp = 5.0
		trigger_landing_squash()
		if body is Critter:
			(body as Critter).trigger_impact_wiggle(0.15)
		landed.emit(self, global_position, body)


func _integrate_forces(phys_state: PhysicsDirectBodyState3D) -> void:
	_has_support_contact = false
	_surface_normal = Vector3.UP
	_surface_tilt_rad = 0.0
	if state != State.FALLING and state != State.STACKED:
		return
	var contact_count: int = phys_state.get_contact_count()
	var best_y: float = -1.0
	for i in range(contact_count):
		var n: Vector3 = phys_state.get_contact_local_normal(i)
		if n.y < 0.0:
			n = -n
		if n.y > best_y:
			best_y = n.y
			_surface_normal = n
	if best_y > 0.35:
		_has_support_contact = true
		_surface_tilt_rad = acos(clampf(_surface_normal.y, -1.0, 1.0))
	# Galilean-invariant linear damping: cancel artificial world-space drag against the raft's
	# smooth forward motion so critters don't feel a fake headwind while sailing (damping still damps relative wobble).
	if state == State.STACKED and not is_god_frozen and reference_velocity.length_squared() > 0.0001:
		phys_state.linear_velocity += reference_velocity * (linear_damp * phys_state.step)
	# Static rolling/settling resistance (Jolt has no rolling_friction material property):
	# On calm surfaces (< 3.0 deg tilt) when nearly at rest, damp micro-roll & micro-jitter
	# so stacked towers and round critters (Bee, Whale, Rat) don't creep on moored ripples.
	# Releases completely on real waves/rapids (> 3.0 deg) or active drops.
	if state == State.STACKED and _has_support_contact and not is_god_frozen:
		var calm_tilt_deg: float = rad_to_deg(_surface_tilt_rad)
		var rel_vel: Vector3 = phys_state.linear_velocity - reference_velocity
		if calm_tilt_deg < 3.0 and phys_state.angular_velocity.length() < 0.35 and rel_vel.length() < 0.25:
			var damp_k: float = 0.0 if (is_slippery and calm_tilt_deg >= 2.2) else 32.0
			if damp_k > 0.0:
				var factor: float = clampf(1.0 - damp_k * phys_state.step, 0.0, 1.0)
				phys_state.angular_velocity *= factor
	# Slippery Seal behavior (GDD Section 4 & T5):
	# On a level back (< 4 deg) it stays put; on a back tilted >= 6 deg it visibly slips downhill.
	if is_slippery and _has_support_contact and not is_god_frozen:
		var tilt_deg: float = rad_to_deg(_surface_tilt_rad)
		if tilt_deg >= 5.5:
			var gravity_dir: Vector3 = Vector3.DOWN
			var tangent: Vector3 = (gravity_dir - _surface_normal * gravity_dir.dot(_surface_normal))
			if tangent.length_squared() > 0.0001:
				var slide_dir: Vector3 = tangent.normalized()
				var slip_accel: float = clampf((tilt_deg - 4.5) * 0.65, 0.5, 4.5)
				phys_state.linear_velocity += slide_dir * slip_accel * phys_state.step


func _physics_process(delta: float) -> void:
	if state == State.FALLING and is_flutterer:
		_flutter_phase += delta * 14.0
		var drift_force := Vector3(sin(_flutter_phase) * 0.45, 0.0, cos(_flutter_phase * 0.7) * 0.35)
		apply_central_force(drift_force)
	if _settle_assist_timer > 0.0:
		_settle_assist_timer -= delta
		if _settle_assist_timer <= 0.0:
			angular_damp = _base_angular_damp
	if state == State.STACKED:
		# Keep linear_damp strictly at 0.2 (GDD 5.5) so critters ride the moving raft cleanly.
		# Only add gentle rotational settling resistance on nearly-still bodies on calm (<3 deg) surfaces
		# so round capsules/spheres don't micro-rock on moored ripples (releases immediately on waves/tilts).
		if not is_god_frozen and _settle_assist_timer <= 0.0:
			var ang_sq: float = angular_velocity.length_squared()
			if _has_support_contact and rad_to_deg(_surface_tilt_rad) < 3.0 and ang_sq < 0.06:
				angular_damp = 10.0
			else:
				angular_damp = _base_angular_damp
		if is_resting():
			settled_time += delta
		else:
			settled_time = 0.0


func _process(delta: float) -> void:
	_apply_anim_frame(delta)
	if _visual == null:
		return
	var pos_off := Vector3.ZERO
	var rot_off := Vector3.ZERO
	if state == State.HELD:
		_bob_phase += delta * TAU * 2.0 # 2 Hz bob of 3 cm
		pos_off.y = sin(_bob_phase) * 0.03
		if is_flutterer:
			rot_off.z = sin(_bob_phase * 3.0) * deg_to_rad(3.5)
	elif state == State.FALLING and is_flutterer:
		rot_off.z = sin(_flutter_phase) * deg_to_rad(4.0)
	elif state == State.STACKED:
		if _wiggle_timer > 0.0:
			_wiggle_timer = maxf(0.0, _wiggle_timer - delta)
			var w: float = sin(_wiggle_timer * 48.0) * (_wiggle_timer / 0.15)
			rot_off.z = deg_to_rad(3.8) * w
		elif is_worried:
			_bob_phase += delta * 24.0
			rot_off.z = sin(_bob_phase) * deg_to_rad(3.5)
	elif state == State.SWIMMING:
		_swim_phase += delta * 4.5
		pos_off.y = sin(_swim_phase) * 0.05
		rot_off.x = sin(_swim_phase * 0.8) * deg_to_rad(4.0)
	_visual.position = _visual_base_pos + pos_off
	_visual.rotation = _visual_base_rot + rot_off
	_visual.scale = _visual_base_scale * _squash_scale


func _apply_anim_frame(delta: float) -> void:
	if _anim_player == null:
		return
	var range_vec: Vector2 = ANIM_RANGES.get(current_anim, ANIM_RANGES["idle"])
	var span: float = maxf(0.01, range_vec.y - range_vec.x)
	_anim_time = fmod(_anim_time + delta * anim_speed, span)
	var track: String = anim_track_name
	if not _anim_player.has_animation(track):
		var list: PackedStringArray = _anim_player.get_animation_list()
		if list.is_empty():
			return
		track = list[0]
	if _anim_player.assigned_animation != track:
		_anim_player.assigned_animation = track
	_anim_player.seek(range_vec.x + _anim_time, true)
