class_name DropController
extends Node3D
## Signature mechanic: dock queue, hop-to-hand, aiming with landing shadow,
## 45-degree tweened rotation, low still release, settle feedback, and cast-off readiness.

signal critter_dropped(critter: Critter)
signal critter_landed(critter: Critter, contact_pos: Vector3, other_body: Node)
signal queue_changed(upcoming_ids: Array[String], remaining_count: int)
signal dock_completed()
signal held_changed(critter: Critter)

const CRITTER_SCENES := {
	"hippo": "res://scenes/critters/critter_hippo.tscn",
	"rhino": "res://scenes/critters/critter_rhino.tscn",
	"boar": "res://scenes/critters/critter_boar.tscn",
	"whale": "res://scenes/critters/critter_whale.tscn",
	"corgi": "res://scenes/critters/critter_corgi.tscn",
	"red_panda": "res://scenes/critters/critter_red_panda.tscn",
	"goat": "res://scenes/critters/critter_goat.tscn",
	"seal": "res://scenes/critters/critter_seal.tscn",
	"owl": "res://scenes/critters/critter_owl.tscn",
	"duck": "res://scenes/critters/critter_duck.tscn",
	"rat": "res://scenes/critters/critter_rat.tscn",
	"bee": "res://scenes/critters/critter_bee.tscn",
}

const GOOD_SHADOW_COLOR := Color(0.28, 0.92, 0.48, 0.82)
const STEEP_SHADOW_COLOR := Color(0.98, 0.56, 0.20, 0.85)

@export var hover_clearance_m: float = 0.85
@export var deck_clamp_x: float = 1.90 # half-width 1.6 + 0.3 m
@export var deck_clamp_z: float = 1.50 # half-length 1.2 + 0.3 m
@export var stack_assist_pad_m: float = 0.28 # generous horizontal stacking threshold so held critter never jitters up/down
@export var touch_finger_offset_px: float = 120.0
@export var next_hop_delay_s: float = 0.45
@export var still_settle_s: float = 0.90
@export var max_wait_after_last_drop_s: float = 3.50

var raft: AnimatableBody3D = null
var camera: Camera3D = null
var critters_container: Node3D = null
var fx_pool: FxPool = null
var active_dock: RiverDock = null

var is_active: bool = false
var drop_count_total: int = 0
var held_critter: Critter = null
var queue_critters: Array[Critter] = []
var stacked_critters: Array[Critter] = []

var _aim_local_xz: Vector2 = Vector2.ZERO
var _target_yaw_rad: float = 0.0
var _current_yaw_rad: float = 0.0
var _yaw_tween: Tween = null
var _next_hop_timer: float = 0.0
var _waiting_for_settle: bool = false
var _settle_elapsed: float = 0.0
var _last_drop_elapsed: float = 0.0
var _hopping_in: bool = false
var _touch_active: bool = false
var _touch_index: int = -1
var _last_hit_y: float = 0.25
var _smooth_hover_y: float = 1.10
var _last_hit_steep: bool = false
var _snapped_critter: Critter = null

var _landing_shadow: MeshInstance3D = null
var _shadow_mat: ShaderMaterial = null
var _held_ring: MeshInstance3D = null
var _loaded_scenes: Dictionary = {}


func _ready() -> void:
	_landing_shadow = get_node_or_null("LandingShadow") as MeshInstance3D
	if _landing_shadow != null:
		_landing_shadow.visible = false
		var mat: Material = _landing_shadow.material_override
		if mat is ShaderMaterial:
			_shadow_mat = (mat as ShaderMaterial).duplicate() as ShaderMaterial
			_landing_shadow.material_override = _shadow_mat
	_held_ring = get_node_or_null("HeldRing") as MeshInstance3D
	if _held_ring != null:
		_held_ring.visible = false
	for id in CRITTER_SCENES.keys():
		var p: String = CRITTER_SCENES[id]
		if ResourceLoader.exists(p):
			_loaded_scenes[id] = load(p)


func get_critter_scene(id: String) -> PackedScene:
	if _loaded_scenes.has(id):
		return _loaded_scenes[id] as PackedScene
	var p: String = CRITTER_SCENES.get(id, CRITTER_SCENES["hippo"])
	var sc: PackedScene = load(p) as PackedScene
	_loaded_scenes[id] = sc
	return sc


func start_dock(dock: RiverDock, critter_ids: Array[String], existing_swimmers: Array[Critter] = []) -> void:
	active_dock = dock
	is_active = true
	_waiting_for_settle = false
	_settle_elapsed = 0.0
	_last_drop_elapsed = 0.0
	_hopping_in = false
	_next_hop_timer = 0.0
	_aim_local_xz = Vector2.ZERO
	_target_yaw_rad = 0.0
	_current_yaw_rad = 0.0
	held_critter = null
	queue_critters.clear()

	# Spawn new dock passengers along the dock planks
	var slot_idx: int = 0
	for id in critter_ids:
		var packed: PackedScene = get_critter_scene(id)
		if packed == null:
			continue
		var c: Critter = packed.instantiate() as Critter
		if critters_container != null:
			critters_container.add_child(c)
		else:
			add_child(c)
		c.enter_dock_state()
		c.global_transform = dock.get_slot_world_transform(slot_idx)
		if not c.landed.is_connected(_on_critter_landed):
			c.landed.connect(_on_critter_landed)
		queue_critters.append(c)
		slot_idx += 1

	# Rejoining swimmers climb onto the END of the dock queue (GDD Section 9 & 10)
	for sw in existing_swimmers:
		if not is_instance_valid(sw):
			continue
		sw.enter_dock_state()
		var target_xf: Transform3D = dock.get_slot_world_transform(slot_idx)
		sw.global_transform = target_xf
		if not sw.landed.is_connected(_on_critter_landed):
			sw.landed.connect(_on_critter_landed)
		queue_critters.append(sw)
		slot_idx += 1

	_emit_queue_changed()
	if queue_critters.is_empty():
		_finish_dock()
	else:
		_begin_next_hop()


func stop_dock() -> void:
	is_active = false
	_waiting_for_settle = false
	_hopping_in = false
	_touch_active = false
	_touch_index = -1
	held_critter = null
	if _landing_shadow != null:
		_landing_shadow.visible = false
	if _held_ring != null:
		_held_ring.visible = false
	held_changed.emit(null)


func clear_queue() -> void:
	for c in queue_critters:
		if is_instance_valid(c):
			c.queue_free()
	queue_critters.clear()
	if is_instance_valid(held_critter):
		held_critter.queue_free()
	held_critter = null
	_emit_queue_changed()


func rotate_held(step_dir: int) -> void:
	if not is_active or held_critter == null:
		return
	_target_yaw_rad += deg_to_rad(45.0 * float(step_dir))
	if _yaw_tween != null and _yaw_tween.is_valid():
		_yaw_tween.kill()
	_yaw_tween = create_tween()
	_yaw_tween.tween_property(self, "_current_yaw_rad", _target_yaw_rad, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_aim_local(local_x: float, local_z: float) -> void:
	_aim_local_xz.x = clampf(local_x, -deck_clamp_x, deck_clamp_x)
	_aim_local_xz.y = clampf(local_z, -deck_clamp_z, deck_clamp_z)
	if held_critter != null:
		_update_held_transform()


func drop_held() -> bool:
	if not is_active or held_critter == null or _hopping_in:
		return false
	var c: Critter = held_critter
	held_critter = null
	_touch_active = false
	_touch_index = -1
	if _landing_shadow != null:
		_landing_shadow.visible = false
	if _held_ring != null:
		_held_ring.visible = false
	c.release_drop()
	if not stacked_critters.has(c):
		stacked_critters.append(c)
	drop_count_total += 1
	critter_dropped.emit(c)
	held_changed.emit(null)
	_emit_queue_changed()
	if queue_critters.size() > 0:
		_next_hop_timer = next_hop_delay_s
	else:
		_waiting_for_settle = true
		_settle_elapsed = 0.0
		_last_drop_elapsed = 0.0
	return true


func handle_unhandled_input(event: InputEvent) -> bool:
	if not is_active:
		return false
	if event is InputEventMouseMotion:
		if held_critter != null and not _touch_active:
			_project_screen_point_to_aim((event as InputEventMouseMotion).position)
		return false
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and held_critter != null:
			_touch_active = true
			_touch_index = st.index
			_project_screen_point_to_aim(st.position - Vector2(0.0, touch_finger_offset_px))
			return true
		elif not st.pressed and _touch_active and st.index == _touch_index:
			_touch_active = false
			_touch_index = -1
			drop_held()
			return true
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _touch_active and sd.index == _touch_index and held_critter != null:
			_project_screen_point_to_aim(sd.position - Vector2(0.0, touch_finger_offset_px))
			return true
	elif event.is_action_pressed("rotate_left"):
		rotate_held(-1)
		return true
	elif event.is_action_pressed("rotate_right"):
		rotate_held(1)
		return true
	elif event.is_action_pressed("drop"):
		if held_critter != null:
			drop_held()
			return true
	return false


func _process(delta: float) -> void:
	if not is_active or raft == null:
		return
	if _next_hop_timer > 0.0:
		_next_hop_timer -= delta
		if _next_hop_timer <= 0.0 and queue_critters.size() > 0:
			_begin_next_hop()
	if held_critter != null and not is_instance_valid(held_critter):
		held_critter = null
	if held_critter != null and not _hopping_in:
		_update_held_transform(delta)
	if _waiting_for_settle:
		_last_drop_elapsed += delta
		var all_still: bool = true
		for c in stacked_critters:
			if is_instance_valid(c) and (c.state == Critter.State.FALLING or (c.state == Critter.State.STACKED and not c.is_resting())):
				all_still = false
				break
		if all_still:
			_settle_elapsed += delta
		else:
			_settle_elapsed = 0.0
		if _settle_elapsed >= still_settle_s or _last_drop_elapsed >= max_wait_after_last_drop_s:
			_finish_dock()


func _begin_next_hop() -> void:
	if queue_critters.is_empty() or raft == null:
		return
	_hopping_in = true
	var c: Critter = queue_critters.pop_front()
	_emit_queue_changed()
	# Shuffle remaining critters forward on dock
	if active_dock != null:
		for i in range(queue_critters.size()):
			var q: Critter = queue_critters[i]
			if is_instance_valid(q):
				var xf: Transform3D = active_dock.get_slot_world_transform(i)
				q.hop_to(xf.origin, xf.basis.get_euler().y, 0.28, 0.25, func() -> void:
					if is_instance_valid(q):
						q.enter_dock_state()
				)

	var target_pos: Vector3 = _compute_hover_world_pos()
	var base_yaw: float = raft.global_rotation.y + _current_yaw_rad
	c.hop_to(target_pos, base_yaw, 0.40, 1.05, func() -> void:
		if not is_active or not is_instance_valid(c):
			return
		_hopping_in = false
		held_critter = c
		c.enter_held_state()
		_update_held_transform()
		held_changed.emit(c)
	)


func _compute_hover_world_pos() -> Vector3:
	if raft == null:
		return Vector3.ZERO
	var yaw_basis := Basis(Vector3.UP, raft.global_rotation.y)
	var raft_origin: Vector3 = raft.global_position
	var world_xz: Vector3 = raft_origin + yaw_basis * Vector3(_aim_local_xz.x, 0.0, _aim_local_xz.y)
	var hit_y: float = raft_origin.y + 0.25
	var steep: bool = false
	var held_r: float = held_critter.footprint_radius if is_instance_valid(held_critter) else 0.32

	# 1. Generous footprint-overlap check against all stacked critters (prevents edge up/down jitter!)
	var best_top_y: float = -999.0
	var best_critter: Critter = null
	for c in stacked_critters:
		if not is_instance_valid(c) or c.state != Critter.State.STACKED:
			continue
		var d_xz: float = Vector2(world_xz.x - c.global_position.x, world_xz.z - c.global_position.z).length()
		var thresh: float = c.footprint_radius + maxf(stack_assist_pad_m, held_r * 0.55)
		if _snapped_critter == c:
			thresh += 0.14 # Hysteresis margin when already hovering over this critter
		if d_xz <= thresh:
			var top_y: float = c.get_top_world_y()
			if top_y > best_top_y:
				best_top_y = top_y
				best_critter = c

	_snapped_critter = best_critter
	if best_critter != null:
		hit_y = maxf(hit_y, best_top_y)
		var off_dist: float = Vector2(world_xz.x - best_critter.global_position.x, world_xz.z - best_critter.global_position.z).length()
		steep = off_dist > maxf(0.32, best_critter.footprint_radius * 0.85)
	else:
		# Fallback raycast onto raft deck or any collider directly beneath
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space != null:
			var ray_from := Vector3(world_xz.x, raft_origin.y + 14.0, world_xz.z)
			var ray_to := Vector3(world_xz.x, raft_origin.y - 1.0, world_xz.z)
			var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to, 6) # layers 2 (Raft) + 3 (Critters)
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				var hp: Vector3 = hit["position"]
				var hn: Vector3 = hit["normal"]
				hit_y = maxf(hit_y, hp.y)
				steep = rad_to_deg(acos(clampf(hn.y, -1.0, 1.0))) > 22.0

	_last_hit_y = hit_y
	_last_hit_steep = steep
	return Vector3(world_xz.x, hit_y + hover_clearance_m, world_xz.z)


func _update_held_transform(delta: float = 0.0) -> void:
	if not is_instance_valid(held_critter) or raft == null:
		held_critter = null
		return
	var target_hover: Vector3 = _compute_hover_world_pos()
	if delta <= 0.0:
		_smooth_hover_y = target_hover.y
	else:
		# Fast rise so held critter clears the stack immediately, cushioned descent so it never bobs up/down
		var speed_y: float = 22.0 if target_hover.y >= _smooth_hover_y else 12.0
		_smooth_hover_y = lerpf(_smooth_hover_y, target_hover.y, 1.0 - exp(-speed_y * delta))
	var hover_pos := Vector3(target_hover.x, _smooth_hover_y, target_hover.z)
	held_critter.global_position = hover_pos
	held_critter.global_rotation = Vector3(0.0, raft.global_rotation.y + _current_yaw_rad, 0.0)
	if _landing_shadow != null:
		_landing_shadow.visible = true
		_landing_shadow.global_position = Vector3(hover_pos.x, _last_hit_y + 0.02, hover_pos.z)
		var d: float = maxf(0.55, held_critter.footprint_radius * 2.4)
		_landing_shadow.scale = Vector3(d, 1.0, d)
		if _shadow_mat != null:
			_shadow_mat.set_shader_parameter("tint_color", STEEP_SHADOW_COLOR if _last_hit_steep else GOOD_SHADOW_COLOR)
	if _held_ring != null:
		_held_ring.visible = true
		_held_ring.global_position = Vector3(hover_pos.x, hover_pos.y - 0.04, hover_pos.z)
		var rd: float = maxf(0.75, held_critter.footprint_radius * 2.8)
		_held_ring.scale = Vector3(rd, 1.0, rd)


func _project_screen_point_to_aim(screen_pos: Vector2) -> void:
	if camera == null or raft == null:
		return
	var ray_orig: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(screen_pos)
	var world_pt := Vector3.ZERO
	var got_pt := false

	# First check if the cursor directly points at a stacked critter -> lock cleanly onto its top!
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(ray_orig, ray_orig + ray_dir * 60.0, 4) # Layer 3: Critters only
		var hit_c: Dictionary = space.intersect_ray(q)
		if not hit_c.is_empty():
			var col_obj: Object = hit_c.get("collider", null)
			if col_obj is Critter and (col_obj as Critter).state == Critter.State.STACKED:
				var target_c := col_obj as Critter
				var hp: Vector3 = hit_c["position"]
				# Gentle magnetic center-blend (45%) so aiming onto a critter's back feels effortless & rock steady
				world_pt = Vector3(
					lerpf(hp.x, target_c.global_position.x, 0.45),
					target_c.get_top_world_y(),
					lerpf(hp.z, target_c.global_position.z, 0.45)
				)
				got_pt = true

	# Otherwise project onto a FIXED non-oscillating deck reference plane (never _last_hit_y!)
	if not got_pt:
		var deck_plane := Plane(Vector3.UP, raft.global_position.y + 0.35)
		var hit_p: Variant = deck_plane.intersects_ray(ray_orig, ray_dir)
		if hit_p == null:
			return
		world_pt = hit_p as Vector3

	var inv_yaw := Basis(Vector3.UP, -raft.global_rotation.y)
	var rel: Vector3 = inv_yaw * (world_pt - raft.global_position)
	_aim_local_xz.x = clampf(rel.x, -deck_clamp_x, deck_clamp_x)
	_aim_local_xz.y = clampf(rel.z, -deck_clamp_z, deck_clamp_z)


func _on_critter_landed(critter: Critter, contact_pos: Vector3, other_body: Node) -> void:
	if fx_pool != null:
		fx_pool.spawn_dust(contact_pos)
	# Subtle sympathetic wiggle on other stacked critters
	for c in stacked_critters:
		if is_instance_valid(c) and c != critter and c.state == Critter.State.STACKED:
			if c.global_position.distance_to(contact_pos) < 1.8:
				c.trigger_impact_wiggle(0.15)
	critter_landed.emit(critter, contact_pos, other_body)


func _finish_dock() -> void:
	if not is_active:
		return
	is_active = false
	_waiting_for_settle = false
	if _landing_shadow != null:
		_landing_shadow.visible = false
	if _held_ring != null:
		_held_ring.visible = false
	if active_dock != null:
		active_dock.ring_bell()
		active_dock.set_moored_rope(false)
	dock_completed.emit()


func _emit_queue_changed() -> void:
	var ids: Array[String] = []
	if held_critter != null and is_instance_valid(held_critter):
		ids.append(held_critter.critter_id)
	for c in queue_critters:
		if is_instance_valid(c):
			ids.append(c.critter_id)
	queue_changed.emit(ids, ids.size())
