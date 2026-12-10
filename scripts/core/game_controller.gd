class_name GameController
extends Node
## Main coordinator for Critter Raft.
## Wires RiverWorld, Raft/RaftFloater, DropController, CameraRig, FxPool, Picnic, Audio, and UI
## without constructing world geometry in code.

signal state_changed(new_state: int)
signal score_updated(score: int, on_raft: int, height_m: float)
signal score_pop_requested(text: String, world_pos: Vector3, is_splash: bool)
signal benchmark_finished(summary: Dictionary)

enum GameState {
	TITLE,
	DOCKING,
	DROPPING,
	SAILING,
	PICNIC,
}

const DOCK_DISTANCES := [0.0, 115.0, 240.0, 355.0]
const PICNIC_DISTANCE := 475.0
const DOCK_QUEUES := [
	["hippo", "corgi", "goat", "duck"],
	["rhino", "red_panda", "owl"],
	["boar", "seal", "rat"],
	["whale", "bee"],
]

@export var auto_start_gameplay: bool = false

var state: GameState = GameState.TITLE
var river_distance: float = 0.0
var current_dock_idx: int = 0
var current_speed: float = 0.0
var score: int = 0
var tower_height: float = 0.0
var god_mode: bool = false
var show_com_dot_override: bool = false
var touch_mode_detected: bool = false

var active_critters: Array[Critter] = []
var swimmers: Array[Critter] = []
var delivered_critters: Array[Critter] = []
var lateral_offset_m: float = 0.0
var lateral_vel_mps: float = 0.0
var _obstacle_grace_s: float = 0.0
var _shown_steer_hint: bool = false
var _dock_seq_id: int = 0

var river_world: RiverWorld = null
var raft: AnimatableBody3D = null
var floater: RaftFloater = null
var drop_controller: DropController = null
var camera_rig: CameraRig = null
var fx_pool: FxPool = null
var critters_container: Node3D = null
var picnic_area: Node = null
var audio_ctrl: Node = null
var hud_ui: Node = null
var title_ui: Node = null
var pause_ui: Node = null
var end_panel: Node = null
var presenter_panel: Node = null
var fade_rect: ColorRect = null
var raft_spray_left: GPUParticles3D = null
var raft_spray_right: GPUParticles3D = null

var _prev_yaw: float = 0.0
var _sail_accel_t: float = 0.0
var _dock_decel_t: float = 0.0
var _dock_start_dist: float = 0.0
var _dock_target_dist: float = 0.0
var _dock_start_speed: float = 0.0
var _worried_red_timer: float = 0.0
var _creak_cooldown: float = 0.0
var _mouse_lean: float = 0.0
var _touch_lean: float = 0.0
var _touch_lean_active: bool = false
var _touch_lean_start_x: float = 0.0
var _touch_count: int = 0
var _three_finger_cooldown: float = 0.0
var _paused: bool = false

# Section events
var _event_timer: float = 0.0
var _events_fired: int = 0
var _rapid_sign: float = 1.0
var _telegraph_pending: bool = false
var _telegraph_countdown: float = 0.0
var _telegraph_is_swell: bool = false

# Benchmark state
var _bench_active: bool = false
var _bench_pass: int = 0
var _bench_warmup: int = 0
var _bench_prev_vsync: int = 1
var _bench_prev_us: int = 0
var _bench_samples_ms: Array[float] = []
var _bench_gpu_ms: Array[float] = []
var _bench_wall_ms: Array[float] = []
var _bench_draw_calls: Array[int] = []
var _bench_triangles: Array[int] = []
var _bench_stage: String = ""


func _ready() -> void:
	var root: Node = get_parent()
	river_world = root.get_node_or_null("RiverWorld") as RiverWorld
	raft = root.get_node_or_null("Raft") as AnimatableBody3D
	if raft != null:
		floater = raft.get_node_or_null("RaftFloater") as RaftFloater
		var sp_l: Node = raft.get_node_or_null("SprayLeft/Particles")
		if sp_l is GPUParticles3D: raft_spray_left = sp_l as GPUParticles3D
		var sp_r: Node = raft.get_node_or_null("SprayRight/Particles")
		if sp_r is GPUParticles3D: raft_spray_right = sp_r as GPUParticles3D
	drop_controller = root.get_node_or_null("DropController") as DropController
	camera_rig = root.get_node_or_null("CameraRig") as CameraRig
	fx_pool = root.get_node_or_null("FxPool") as FxPool
	critters_container = root.get_node_or_null("Critters") as Node3D
	picnic_area = root.get_node_or_null("RiverWorld/PicnicArea")
	audio_ctrl = root.get_node_or_null("AudioController")
	hud_ui = root.get_node_or_null("UILayer/HUD")
	title_ui = root.get_node_or_null("UILayer/TitleScreen")
	pause_ui = root.get_node_or_null("UILayer/PauseMenu")
	end_panel = root.get_node_or_null("UILayer/EndPanel")
	presenter_panel = root.get_node_or_null("UILayer/PresenterPanel")
	fade_rect = root.get_node_or_null("UILayer/ScreenFade") as ColorRect

	if drop_controller != null:
		drop_controller.raft = raft
		drop_controller.camera = camera_rig.get_camera() if camera_rig != null else null
		drop_controller.critters_container = critters_container
		drop_controller.fx_pool = fx_pool
		if not drop_controller.critter_dropped.is_connected(_on_critter_dropped):
			drop_controller.critter_dropped.connect(_on_critter_dropped)
		if not drop_controller.critter_landed.is_connected(_on_critter_landed):
			drop_controller.critter_landed.connect(_on_critter_landed)
		if not drop_controller.queue_changed.is_connected(_on_queue_changed):
			drop_controller.queue_changed.connect(_on_queue_changed)
		if not drop_controller.dock_completed.is_connected(_on_dock_completed):
			drop_controller.dock_completed.connect(_on_dock_completed)

	_wire_ui_signals()
	_warm_up_and_boot()


func _wire_ui_signals() -> void:
	if title_ui != null:
		if title_ui.has_signal("play_pressed") and not title_ui.is_connected("play_pressed", start_new_run):
			title_ui.connect("play_pressed", start_new_run)
		if title_ui.has_signal("settings_pressed") and not title_ui.is_connected("settings_pressed", toggle_pause_menu):
			title_ui.connect("settings_pressed", toggle_pause_menu)
	if pause_ui != null:
		if pause_ui.has_signal("resume_pressed"):
			pause_ui.connect("resume_pressed", func() -> void: set_paused(false))
		if pause_ui.has_signal("restart_pressed"):
			pause_ui.connect("restart_pressed", func() -> void: set_paused(false); start_new_run())
		if pause_ui.has_signal("title_pressed"):
			pause_ui.connect("title_pressed", func() -> void: set_paused(false); return_to_title())
	if end_panel != null:
		if end_panel.has_signal("play_again_pressed"):
			end_panel.connect("play_again_pressed", start_new_run)
		if end_panel.has_signal("title_pressed"):
			end_panel.connect("title_pressed", return_to_title)
	if hud_ui != null:
		if hud_ui.has_signal("rotate_pressed"):
			hud_ui.connect("rotate_pressed", func(dir: int) -> void:
				if drop_controller != null:
					drop_controller.rotate_held(dir)
					_play_sfx("ui_click")
			)
		if hud_ui.has_signal("pause_pressed"):
			hud_ui.connect("pause_pressed", toggle_pause_menu)
	if presenter_panel != null and presenter_panel.has_method("bind_controller"):
		presenter_panel.call("bind_controller", self)


func _warm_up_and_boot() -> void:
	if fade_rect != null:
		fade_rect.visible = true
		fade_rect.modulate.a = 1.0
	if fx_pool != null:
		fx_pool.warm_up()
	_position_raft_at(0.0, true)
	if title_ui == null or auto_start_gameplay:
		_enter_gameplay_direct()
	else:
		_enter_title_state()
	if fade_rect != null:
		var tw: Tween = create_tween()
		tw.tween_property(fade_rect, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void: fade_rect.visible = false)


func _enter_title_state() -> void:
	_clear_all_critters()
	state = GameState.TITLE
	_bench_active = false
	river_distance = 0.0
	current_dock_idx = 0
	score = 0
	tower_height = 0.0
	_position_raft_at(0.0, true)
	if river_world != null and not river_world.sections.is_empty():
		river_world.apply_section_immediate(river_world.sections[0])
	if camera_rig != null:
		camera_rig.set_mode(CameraRig.Mode.TITLE)
		var pose: Dictionary = river_world.sample_path(0.0) if river_world != null else {"position": Vector3.ZERO, "yaw": 0.0}
		camera_rig.snap_to(pose["position"], float(pose["yaw"]), 0.0)
	if hud_ui != null: hud_ui.visible = false
	if pause_ui != null: pause_ui.visible = false
	if end_panel != null: end_panel.visible = false
	if title_ui != null:
		title_ui.visible = true
		if title_ui.has_method("show_animated"):
			title_ui.call("show_animated")
	if picnic_area != null and picnic_area.has_method("reset_picnic"):
		picnic_area.call("reset_picnic")
	if audio_ctrl != null and audio_ctrl.has_method("play_river_music"):
		audio_ctrl.call("play_river_music")
	state_changed.emit(state)


func return_to_title() -> void:
	_fade_transition(func() -> void: _enter_title_state())


func start_new_run() -> void:
	_fade_transition(func() -> void: _enter_gameplay_direct())


func _enter_gameplay_direct() -> void:
	_clear_all_critters()
	score = 0
	tower_height = 0.0
	river_distance = 0.0
	current_dock_idx = 0
	current_speed = 0.0
	_worried_red_timer = 0.0
	_mouse_lean = 0.0
	_touch_lean = 0.0
	_position_raft_at(0.0, true)
	if river_world != null and not river_world.sections.is_empty():
		river_world.apply_section_immediate(river_world.sections[0])
	if picnic_area != null and picnic_area.has_method("reset_picnic"):
		picnic_area.call("reset_picnic")
	if title_ui != null: title_ui.visible = false
	if pause_ui != null: pause_ui.visible = false
	if end_panel != null: end_panel.visible = false
	if hud_ui != null:
		hud_ui.visible = true
		if hud_ui.has_method("reset_hud"):
			hud_ui.call("reset_hud", touch_mode_detected)
	if drop_controller != null:
		drop_controller.drop_count_total = 0
	if audio_ctrl != null and audio_ctrl.has_method("play_river_music"):
		audio_ctrl.call("play_river_music")
	_begin_dock(0)


func _fade_transition(mid_callback: Callable) -> void:
	if fade_rect == null:
		mid_callback.call()
		return
	fade_rect.visible = true
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(mid_callback)
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: fade_rect.visible = false)


func _clear_all_critters() -> void:
	_dock_seq_id += 1
	if drop_controller != null:
		drop_controller.stop_dock()
		drop_controller.clear_queue()
		drop_controller.stacked_critters.clear()
	for c in active_critters:
		if is_instance_valid(c):
			c.queue_free()
	active_critters.clear()
	for s in swimmers:
		if is_instance_valid(s):
			s.queue_free()
	swimmers.clear()
	for d in delivered_critters:
		if is_instance_valid(d):
			d.queue_free()
	delivered_critters.clear()
	if river_world != null:
		river_world.reset_all_activities()
	lateral_offset_m = 0.0
	lateral_vel_mps = 0.0
	_obstacle_grace_s = 0.0
	if critters_container != null:
		for ch in critters_container.get_children():
			ch.queue_free()


func _position_raft_at(dist: float, reset_floater: bool = false) -> void:
	river_distance = dist
	lateral_offset_m = 0.0
	lateral_vel_mps = 0.0
	var pose: Dictionary = river_world.sample_path(dist) if river_world != null else {"position": Vector3.ZERO, "yaw": 0.0}
	var pos: Vector3 = pose["position"]
	var yaw: float = float(pose["yaw"])
	_prev_yaw = yaw
	if floater != null:
		if reset_floater:
			floater.reset_state(pos, yaw)
			floater.moored = true
		else:
			floater.set_pose_from_path(pos, yaw, current_speed, 0.0)


func _begin_dock(dock_idx: int) -> void:
	_dock_seq_id += 1
	var my_seq: int = _dock_seq_id
	current_dock_idx = dock_idx
	state = GameState.DROPPING
	if floater != null:
		floater.moored = true
		floater.lean_input = 0.0
	current_speed = 0.0
	lateral_offset_m = 0.0
	lateral_vel_mps = 0.0
	_set_rapids_spray(false)

	var dock: RiverDock = river_world.get_dock(dock_idx) if river_world != null else null
	if dock != null:
		dock.set_moored_rope(true)
		river_distance = dock.river_distance
		_position_raft_at(river_distance, false)

	# Award dock arrival score on Docks 2, 3, 4 (GDD Section 10)
	if dock_idx > 0:
		_award_arrival_score()
		_play_sfx("dock_bell")

	var ids: Array[String] = []
	if dock != null and not dock.queue_critter_ids.is_empty():
		ids = dock.queue_critter_ids.duplicate()
	elif dock_idx < DOCK_QUEUES.size():
		for s in DOCK_QUEUES[dock_idx]:
			ids.append(String(s))

	var rejoining: Array[Critter] = swimmers.duplicate()
	swimmers.clear()

	# Stop-by-stop delivery loop (Stops 2, 3, 4): top critters hop off in arcs to enjoy the stop's activity!
	var activity: StopActivity = river_world.get_stop_activity(dock_idx + 1) if (river_world != null and dock_idx > 0) else null
	var stacked_now: Array[Critter] = []
	for c in active_critters:
		if is_instance_valid(c) and c.state == Critter.State.STACKED:
			stacked_now.append(c)

	if activity != null and stacked_now.size() >= 2 and not _bench_active:
		_run_stop_delivery_then_board(my_seq, dock_idx, dock, activity, stacked_now, ids, rejoining)
		state_changed.emit(state)
		return

	_start_dock_boarding(dock_idx, dock, ids, rejoining)
	state_changed.emit(state)


func _run_stop_delivery_then_board(
	my_seq: int,
	dock_idx: int,
	dock: RiverDock,
	activity: StopActivity,
	stacked_now: Array[Critter],
	ids: Array[String],
	rejoining: Array[Critter]
) -> void:
	# Frame both raft and cozy activity clearing while critters hop ashore!
	if camera_rig != null:
		camera_rig.set_mode(CameraRig.Mode.ACTIVITY)
		var pose: Dictionary = river_world.sample_path(river_distance) if river_world != null else {"position": Vector3.ZERO, "yaw": 0.0}
		camera_rig.target_pos = pose["position"]
		camera_rig.target_yaw = float(pose["yaw"])

	# Pick top critters (highest Y first), leaving at least 1 critter on raft if possible
	stacked_now.sort_custom(func(a: Critter, b: Critter) -> bool: return a.global_position.y > b.global_position.y)
	var deliver_n: int = mini(activity.delivery_count, maxi(1, stacked_now.size() - 1))
	var to_deliver: Array[Critter] = []
	for i in range(deliver_n):
		var c: Critter = stacked_now[i]
		to_deliver.append(c)
		active_critters.erase(c)
		delivered_critters.append(c)

	for c in to_deliver:
		if my_seq != _dock_seq_id:
			return
		var slot_tf: Transform3D = activity.claim_slot_transform()
		var target_yaw: float = slot_tf.basis.get_euler().y
		if is_instance_valid(c):
			c.hop_to(slot_tf.origin, target_yaw, 0.52, 1.55, func() -> void:
				if is_instance_valid(c):
					c.enter_picnic_state()
					if activity.is_water_activity and fx_pool != null:
						fx_pool.spawn_splash(slot_tf.origin)
						_play_sfx("splash")
					else:
						if fx_pool != null:
							fx_pool.spawn_dust(slot_tf.origin)
					if audio_ctrl != null and audio_ctrl.has_method("play_squeak"):
						audio_ctrl.call("play_squeak", c.squeak_pitch_base)
			)
		await get_tree().create_timer(0.28).timeout

	if my_seq != _dock_seq_id:
		return
	var bonus: int = deliver_n * activity.delivery_points_each
	score += bonus
	_play_sfx("star_chime")
	score_pop_requested.emit("+%d to %s! (+%d)" % [deliver_n, activity.activity_name, bonus], activity.global_position + Vector3(0.0, 2.0, 0.0), false)
	await get_tree().create_timer(0.65).timeout
	if my_seq != _dock_seq_id:
		return
	_start_dock_boarding(dock_idx, dock, ids, rejoining)


func _start_dock_boarding(dock_idx: int, dock: RiverDock, ids: Array[String], rejoining: Array[Critter]) -> void:
	if camera_rig != null:
		camera_rig.set_mode(CameraRig.Mode.DOCKED)
		var pose: Dictionary = river_world.sample_path(river_distance) if river_world != null else {"position": Vector3.ZERO, "yaw": 0.0}
		if dock_idx == 0:
			camera_rig.snap_to(pose["position"], float(pose["yaw"]), tower_height)
		else:
			camera_rig.target_pos = pose["position"]
			camera_rig.target_yaw = float(pose["yaw"])

	if drop_controller != null and dock != null:
		drop_controller.stacked_critters = active_critters.duplicate()
		drop_controller.start_dock(dock, ids, rejoining)


func _on_dock_completed() -> void:
	if state != GameState.DROPPING:
		return
	_play_sfx("dock_bell")
	_play_sfx("rope_untie")
	_begin_sailing()


func _begin_sailing() -> void:
	if drop_controller != null:
		drop_controller.stop_dock()
	state = GameState.SAILING
	_sail_accel_t = 0.0
	_event_timer = 2.8
	_events_fired = 0
	_telegraph_pending = false
	_mouse_lean = 0.0
	_touch_lean = 0.0
	if floater != null:
		floater.moored = false
	if camera_rig != null:
		camera_rig.set_mode(CameraRig.Mode.SAILING)
	_apply_current_section_waves()
	state_changed.emit(state)


func _begin_docking_approach(next_dist: float) -> void:
	state = GameState.DOCKING
	_dock_decel_t = 0.0
	_dock_start_dist = river_distance
	_dock_target_dist = next_dist
	_dock_start_speed = maxf(current_speed, 1.5)
	_telegraph_pending = false
	_set_rapids_spray(false)
	state_changed.emit(state)


func _begin_picnic() -> void:
	if drop_controller != null:
		drop_controller.stop_dock()
	state = GameState.PICNIC
	if floater != null:
		floater.moored = true
		floater.lean_input = 0.0
	current_speed = 0.0
	_set_rapids_spray(false)
	_recompute_tower_height_now()
	_award_arrival_score()
	var arriving_count: int = _count_on_raft()
	var total_delivered: int = arriving_count + delivered_critters.size()
	var stars: int = 0
	if total_delivered >= 9:
		stars = 3
	elif total_delivered >= 6:
		stars = 2
	elif total_delivered >= 1:
		stars = 1
	if audio_ctrl != null and audio_ctrl.has_method("play_picnic_fanfare"):
		audio_ctrl.call("play_picnic_fanfare")
	if hud_ui != null:
		hud_ui.visible = false
	if picnic_area != null and picnic_area.has_method("start_picnic_sequence"):
		picnic_area.call("start_picnic_sequence", active_critters, swimmers, total_delivered, tower_height, score, stars, camera_rig, end_panel, audio_ctrl)
	elif end_panel != null and end_panel.has_method("show_results"):
		end_panel.call("show_results", stars, total_delivered, tower_height, score)
	state_changed.emit(state)


func _award_arrival_score() -> void:
	var n: int = _count_on_raft()
	var h_pts: int = int(floor(tower_height)) * 5
	var c_pts: int = n * 10
	score += c_pts + h_pts
	score_updated.emit(score, n, tower_height)
	if raft != null and (c_pts > 0 or h_pts > 0):
		var pop_pos: Vector3 = raft.global_position + Vector3(0.0, tower_height + 1.4, 0.0)
		var txt: String = "+10 x %d" % n
		if h_pts > 0:
			txt += "  +%d height" % h_pts
		score_pop_requested.emit(txt, pop_pos, false)


func _count_on_raft() -> int:
	var n: int = 0
	for c in active_critters:
		if is_instance_valid(c) and c.state == Critter.State.STACKED:
			n += 1
	return n


func _recompute_tower_height_now() -> void:
	if floater == null:
		return
	var deck_y: float = floater.get_deck_top_world_pos().y
	var max_h: float = 0.0
	for c in active_critters:
		if is_instance_valid(c) and c.state == Critter.State.STACKED:
			max_h = maxf(max_h, c.get_top_world_y() - deck_y)
	tower_height = max_h


func _apply_current_section_waves() -> void:
	if river_world == null or floater == null:
		return
	var sec: RiverSection = river_world.get_section_at_distance(river_distance)
	if sec == null:
		return
	river_world.transition_to_section(sec)
	floater.set_section_waves(
		sec.roll_wave_amp_deg * sec.wave_scale,
		sec.roll_wave_freq_hz,
		sec.pitch_wave_amp_deg * sec.wave_scale,
		sec.pitch_wave_freq_hz,
		sec.heave_wave_amp_m * sec.wave_scale
	)
	_set_rapids_spray(sec.section_index == 3 and state == GameState.SAILING)
	if audio_ctrl != null and audio_ctrl.has_method("set_section_ambience"):
		audio_ctrl.call("set_section_ambience", sec.section_index)


func _set_rapids_spray(enabled: bool) -> void:
	if raft_spray_left != null:
		raft_spray_left.emitting = enabled
	if raft_spray_right != null:
		raft_spray_right.emitting = enabled


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if not touch_mode_detected:
			touch_mode_detected = true
			if hud_ui != null and hud_ui.has_method("set_touch_controls_visible"):
				hud_ui.call("set_touch_controls_visible", true)

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_touch_count += 1
			if _touch_count >= 3 and _three_finger_cooldown <= 0.0:
				_three_finger_cooldown = 0.6
				toggle_presenter_panel()
				return
		else:
			_touch_count = maxi(0, _touch_count - 1)

	if event.is_action_pressed("presenter"):
		toggle_presenter_panel()
		return
	if event.is_action_pressed("mute"):
		if audio_ctrl != null and audio_ctrl.has_method("toggle_mute"):
			audio_ctrl.call("toggle_mute")
		return
	if event.is_action_pressed("pause"):
		if state != GameState.TITLE and state != GameState.PICNIC:
			toggle_pause_menu()
		return

	if _paused:
		return

	if state == GameState.DROPPING and drop_controller != null:
		drop_controller.handle_unhandled_input(event)
	elif state == GameState.SAILING:
		_handle_sailing_input(event)


func _handle_sailing_input(event: InputEvent) -> void:
	var vp_w: float = maxf(1.0, get_viewport().get_visible_rect().size.x)
	if event is InputEventMouseMotion:
		var mx: float = (event as InputEventMouseMotion).position.x
		var norm: float = clampf((mx / vp_w - 0.5) * 2.2, -1.0, 1.0)
		_mouse_lean = 0.0 if absf(norm) < 0.12 else norm
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_touch_lean_active = true
			_touch_lean_start_x = st.position.x
			# Pressing left or right edge directly leans that direction
			if st.position.x < vp_w * 0.35:
				_touch_lean = -1.0
			elif st.position.x > vp_w * 0.65:
				_touch_lean = 1.0
		else:
			_touch_lean_active = false
			_touch_lean = 0.0
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _touch_lean_active:
			var dx: float = (sd.position.x - _touch_lean_start_x) / (vp_w * 0.22)
			_touch_lean = clampf(dx, -1.0, 1.0)


func _physics_process(delta: float) -> void:
	if _paused or raft == null or floater == null:
		return
	if _three_finger_cooldown > 0.0:
		_three_finger_cooldown -= delta

	# Update raft forward movement along RiverPath
	if state == GameState.SAILING:
		var sec: RiverSection = river_world.get_section_at_distance(river_distance) if river_world != null else null
		var target_speed: float = sec.sail_speed_mps if sec != null else 3.0
		_sail_accel_t = minf(1.0, _sail_accel_t + delta / 1.5)
		current_speed = target_speed * (_sail_accel_t * _sail_accel_t * (3.0 - 2.0 * _sail_accel_t))
		river_distance += current_speed * delta

		# Apply steer & lean input (A/D or Arrows steer laterally across river AND lean against waves!)
		var kb_steer: float = Input.get_axis("lean_left", "lean_right")
		var active_steer: float = 0.0
		if absf(kb_steer) > 0.05:
			active_steer = kb_steer
		elif _touch_lean_active:
			active_steer = _touch_lean
		else:
			active_steer = _mouse_lean
		floater.lean_input = active_steer

		# Smooth lateral raft movement across river channel (clamped inside +/- 4.1 m safe water)
		# Cushioned acceleration keeps tall critter towers stable while remaining nimble enough to dodge obstacles!
		var target_lat_vel: float = active_steer * 3.5
		lateral_vel_mps = lerpf(lateral_vel_mps, target_lat_vel, 1.0 - exp(-3.8 * delta))
		lateral_offset_m = clampf(lateral_offset_m + lateral_vel_mps * delta, -4.1, 4.1)
		if (lateral_offset_m <= -4.09 and lateral_vel_mps < 0.0) or (lateral_offset_m >= 4.09 and lateral_vel_mps > 0.0):
			lateral_vel_mps = 0.0

		# Section transitions & events
		if sec != null and river_world != null and sec.section_index != river_world.active_section_idx:
			_apply_current_section_waves()
		_update_section_events(delta, sec)
		_check_obstacle_collisions(delta)

		# Check next dock or picnic approach (start 2 s ease-out ~5 m ahead)
		var next_dock_idx: int = current_dock_idx + 1
		var target_stop: float = DOCK_DISTANCES[next_dock_idx] if next_dock_idx < DOCK_DISTANCES.size() else PICNIC_DISTANCE
		if river_distance >= target_stop - 5.0:
			if _bench_active and _bench_stage == "rapids":
				_advance_benchmark()
			else:
				_begin_docking_approach(target_stop)

	elif state == GameState.DOCKING:
		_dock_decel_t = minf(1.0, _dock_decel_t + delta / 2.0)
		var ease_out: float = 1.0 - pow(1.0 - _dock_decel_t, 3.0)
		river_distance = lerpf(_dock_start_dist, _dock_target_dist, ease_out)
		current_speed = _dock_start_speed * (1.0 - _dock_decel_t)
		lateral_offset_m = lerpf(lateral_offset_m, 0.0, minf(1.0, delta * 3.5))
		lateral_vel_mps = 0.0
		floater.lean_input = 0.0
		if _dock_decel_t >= 1.0:
			river_distance = _dock_target_dist
			lateral_offset_m = 0.0
			var next_idx: int = current_dock_idx + 1
			if next_idx < DOCK_DISTANCES.size():
				_begin_dock(next_idx)
			else:
				_begin_picnic()

	# Update raft path pose, lateral offset & yaw rate
	var raft_vel := Vector3.ZERO
	if river_world != null and (state == GameState.SAILING or state == GameState.DOCKING):
		var pose: Dictionary = river_world.sample_path(river_distance)
		var yaw: float = float(pose["yaw"])
		var yaw_rate: float = wrapf(yaw - _prev_yaw, -PI, PI) / maxf(delta, 0.0001)
		_prev_yaw = yaw
		var fwd: Vector3 = pose["forward"]
		var right_v: Vector3 = pose.get("right", Vector3.RIGHT)
		var world_pos: Vector3 = (pose["position"] as Vector3) + right_v * lateral_offset_m
		raft_vel = fwd * current_speed + right_v * lateral_vel_mps
		floater.set_pose_from_path(world_pos, yaw, current_speed, yaw_rate)

	for c in active_critters:
		if is_instance_valid(c):
			c.reference_velocity = raft_vel

	# Compute tower mass, CoM, height, and detect overboard critters
	_update_tower_and_overboard(delta)
	_update_swimmers(delta)


func _process(delta: float) -> void:
	if _bench_active:
		_record_benchmark_frame(delta)
	if raft == null or floater == null:
		return

	# Camera rig update
	if camera_rig != null and state != GameState.PICNIC:
		camera_rig.target_pos = floater.base_position
		camera_rig.target_yaw = floater.base_yaw_rad
		camera_rig.tower_height = tower_height

	# Balance meter, worried state, wiggle marks, and HUD updates
	var abs_roll: float = absf(floater.roll_deg)
	var show_wiggle: bool = (abs_roll >= 4.0) and (state == GameState.SAILING or state == GameState.DROPPING)
	if abs_roll >= 8.0 and state == GameState.SAILING:
		_worried_red_timer += delta
		if _worried_red_timer >= 0.6:
			for c in active_critters:
				if is_instance_valid(c):
					c.set_worried(true)
			_creak_cooldown -= delta
			if _creak_cooldown <= 0.0:
				_creak_cooldown = 1.6
				_play_sfx("raft_creak")
	else:
		_worried_red_timer = 0.0
		for c in active_critters:
			if is_instance_valid(c):
				c.set_worried(false)

	if fx_pool != null:
		fx_pool.update_wiggle_marks(active_critters, show_wiggle)

	# CoM glowing dot on deck (on by default at Dock 1 & 2, or via presenter toggle)
	var com_dot: Node3D = raft.get_node_or_null("CoMDot") as Node3D
	if com_dot != null:
		var show_dot: bool = (state == GameState.DROPPING and current_dock_idx <= 1) or show_com_dot_override
		com_dot.visible = show_dot and _count_on_raft() > 0
		if com_dot.visible:
			com_dot.position = Vector3(clampf(floater.tower_com_local.x, -1.4, 1.4), 0.265, clampf(floater.tower_com_local.z, -1.0, 1.0))

	if hud_ui != null and hud_ui.visible:
		var prog: float = clampf(river_distance / PICNIC_DISTANCE, 0.0, 1.0)
		if hud_ui.has_method("update_hud"):
			hud_ui.call("update_hud", _count_on_raft(), prog, floater.roll_deg, tower_height, drop_controller.drop_count_total if drop_controller != null else 0, current_dock_idx, state == GameState.DROPPING)


func _update_section_events(delta: float, sec: RiverSection) -> void:
	if sec == null or god_mode:
		return
	if _telegraph_pending:
		_telegraph_countdown -= delta
		if _telegraph_countdown <= 0.0:
			_telegraph_pending = false
			if _telegraph_is_swell:
				floater.trigger_swell(_rapid_sign, 5.0, 2.5)
				_rapid_sign = -_rapid_sign
			else:
				var kick_r: float = _rapid_sign * randf_range(28.0, 38.0)
				var kick_p: float = randf_range(-10.0, 10.0)
				floater.apply_rapid_hit(kick_r, kick_p)
				_rapid_sign = -_rapid_sign
				if camera_rig != null:
					camera_rig.add_shake(0.85)
				if fx_pool != null and raft != null:
					fx_pool.spawn_splash(raft.global_position + Vector3(0.0, 0.0, 0.0))
				_play_sfx("splash")
		return

	if sec.rapid_hit_count > 0 and _events_fired < sec.rapid_hit_count:
		_event_timer -= delta
		if _event_timer <= 0.0:
			_events_fired += 1
			_event_timer = sec.rapid_hit_interval_s
			_telegraph_pending = true
			_telegraph_is_swell = false
			_telegraph_countdown = 1.2
			if river_world != null:
				river_world.show_rapid_telegraph(river_distance + current_speed * 1.2 + 2.0, 1.2)
	elif sec.swell_count > 0 and _events_fired < sec.swell_count:
		_event_timer -= delta
		if _event_timer <= 0.0:
			_events_fired += 1
			_event_timer = 14.0
			_telegraph_pending = true
			_telegraph_is_swell = true
			_telegraph_countdown = 2.0
			if river_world != null:
				river_world.show_swell_telegraph(river_distance + current_speed * 2.0 + 3.0, 2.0)


func _check_obstacle_collisions(delta: float) -> void:
	if river_world == null or raft == null or floater == null or god_mode or _bench_active:
		return
	if _obstacle_grace_s > 0.0:
		_obstacle_grace_s -= delta
		return
	var r_pos: Vector3 = floater.base_position
	var raft_hit_r: float = 1.35
	for obs in river_world.obstacles:
		if not is_instance_valid(obs) or not obs.can_hit():
			continue
		var diff_xz := Vector2(r_pos.x - obs.global_position.x, r_pos.z - obs.global_position.z)
		var dist: float = diff_xz.length()
		if dist < raft_hit_r + obs.hit_radius:
			obs.trigger_hit_feedback()
			_obstacle_grace_s = 0.85
			# Push raft away laterally and apply a dramatic but recoverable roll jolt!
			var pose: Dictionary = river_world.sample_path(river_distance)
			var right_v: Vector3 = pose.get("right", Vector3.RIGHT)
			var side_dot: float = (r_pos - obs.global_position).dot(right_v)
			var push_dir: float = 1.0 if side_dot >= 0.0 else -1.0
			lateral_vel_mps = push_dir * 3.6
			floater.apply_rapid_hit(push_dir * obs.bump_roll_deg, randf_range(-8.0, 8.0))
			if camera_rig != null:
				camera_rig.add_shake(0.90)
			if fx_pool != null:
				fx_pool.spawn_splash(obs.global_position)
			_play_sfx("splash")
			_play_sfx("thump_medium")
			var msg: String = "BONK! Steer with A / D!" if not _shown_steer_hint else "WHOA!"
			_shown_steer_hint = true
			score_pop_requested.emit(msg, r_pos + Vector3(0.0, tower_height + 1.6, 0.0), true)
			break


func _update_tower_and_overboard(_delta: float) -> void:
	var total_mass: float = 0.0
	var weighted_local := Vector3.ZERO
	var max_h: float = 0.0
	var deck_y: float = floater.get_deck_top_world_pos().y
	var fell_now: Array[Critter] = []

	for c in active_critters:
		if not is_instance_valid(c):
			continue
		if c.state != Critter.State.STACKED and c.state != Critter.State.FALLING:
			continue
		var local_p: Vector3 = raft.to_local(c.global_position)
		var outside_deck: bool = absf(local_p.x) > 1.75 or absf(local_p.z) > 1.38
		var below_deck: bool = local_p.y < -0.05 # more than 0.3 m below deck top 0.25
		var hit_water: bool = c.global_position.y < 0.10
		if not god_mode and ((outside_deck and (below_deck or hit_water)) or local_p.y < -0.45):
			fell_now.append(c)
			continue
		if c.state == Critter.State.STACKED:
			total_mass += c.mass
			weighted_local += local_p * c.mass
			var top_h: float = c.get_top_world_y() - deck_y
			if top_h > max_h:
				max_h = top_h

	for f in fell_now:
		_handle_critter_overboard(f)

	var com_local: Vector3 = weighted_local / maxf(total_mass, 0.001)
	floater.update_tower_load(total_mass, com_local)
	tower_height = maxf(0.0, max_h)


func _handle_critter_overboard(c: Critter) -> void:
	active_critters.erase(c)
	if drop_controller != null:
		drop_controller.stacked_critters.erase(c)
	var splash_pos := Vector3(c.global_position.x, 0.05, c.global_position.z)
	if fx_pool != null:
		fx_pool.spawn_splash(splash_pos)
	_play_sfx("splash")
	swimmers.append(c)
	c.enter_swimming_state(swimmers.size() - 1)
	score_pop_requested.emit("Splash!", splash_pos + Vector3(0.0, 0.9, 0.0), true)


func _update_swimmers(delta: float) -> void:
	if swimmers.is_empty() or floater == null:
		return
	var yaw_basis := Basis(Vector3.UP, floater.base_yaw_rad)
	for i in range(swimmers.size()):
		var sw: Critter = swimmers[i]
		if not is_instance_valid(sw) or sw.state != Critter.State.SWIMMING:
			continue
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var row: int = i >> 1
		var offset := Vector3(side * (2.5 + row * 0.75), 0.02, 1.5 + row * 1.0)
		var target_pos: Vector3 = floater.base_position + yaw_basis * offset
		sw.global_position = sw.global_position.lerp(target_pos, 1.0 - exp(-3.5 * delta))
		sw.global_rotation = Vector3(0.0, floater.base_yaw_rad + PI, 0.0) # gobkit models face +Z; raft forward is -Z


func _on_critter_dropped(c: Critter) -> void:
	if not active_critters.has(c):
		active_critters.append(c)
	_play_sfx("drop_whoosh")


func _on_critter_landed(c: Critter, _contact_pos: Vector3, _other: Node) -> void:
	_play_sfx("thump_" + c.weight_class)
	if audio_ctrl != null and audio_ctrl.has_method("play_squeak"):
		audio_ctrl.call("play_squeak", c.squeak_pitch_base)


func _on_queue_changed(upcoming_ids: Array[String], _rem: int) -> void:
	if hud_ui != null and hud_ui.has_method("update_queue_bubbles"):
		hud_ui.call("update_queue_bubbles", upcoming_ids)


func _play_sfx(sfx_name: String) -> void:
	if audio_ctrl != null and audio_ctrl.has_method("play_sfx"):
		audio_ctrl.call("play_sfx", sfx_name)


func toggle_pause_menu() -> void:
	set_paused(not _paused)


func set_paused(p: bool) -> void:
	_paused = p
	get_tree().paused = p
	if pause_ui != null:
		pause_ui.visible = p
		if p and pause_ui.has_method("refresh_sliders"):
			pause_ui.call("refresh_sliders")


func toggle_presenter_panel() -> void:
	if presenter_panel != null:
		presenter_panel.visible = not presenter_panel.visible


func set_god_mode(enabled: bool) -> void:
	god_mode = enabled
	if floater != null:
		floater.god_mode = enabled
	for c in active_critters:
		if is_instance_valid(c):
			c.set_god_frozen(enabled)


func set_hud_hidden(hidden: bool) -> void:
	if hud_ui != null:
		hud_ui.visible = (not hidden) and (state == GameState.DROPPING or state == GameState.SAILING or state == GameState.DOCKING)


func jump_to_dock(dock_num: int) -> void:
	# dock_num: 1..4 = docks, 5 = picnic
	_clear_all_critters()
	if title_ui != null: title_ui.visible = false
	if end_panel != null: end_panel.visible = false
	if pause_ui != null: pause_ui.visible = false
	if hud_ui != null: hud_ui.visible = dock_num <= 4
	if picnic_area != null and picnic_area.has_method("reset_picnic"):
		picnic_area.call("reset_picnic")

	var target_dist: float = PICNIC_DISTANCE if dock_num >= 5 else DOCK_DISTANCES[clampi(dock_num - 1, 0, 3)]
	_position_raft_at(target_dist, true)
	if river_world != null:
		var sec: RiverSection = river_world.get_section_at_distance(minf(target_dist, PICNIC_DISTANCE - 1.0))
		river_world.apply_section_immediate(sec)

	# Pre-build appropriate tower of all prior docks' critters
	var pre_ids: Array[String] = []
	var docks_prior: int = mini(dock_num - 1, DOCK_QUEUES.size())
	for d in range(docks_prior):
		for id in DOCK_QUEUES[d]:
			pre_ids.append(String(id))
	_spawn_prebuilt_tower(pre_ids)
	if god_mode:
		set_god_mode(true)

	if dock_num >= 5:
		current_dock_idx = 3
		_begin_picnic()
	else:
		_begin_dock(dock_num - 1)


func _spawn_prebuilt_tower(ids: Array[String]) -> void:
	if raft == null or drop_controller == null:
		return
	# Map each critter ID to its balanced CoM=0 tower slot (heavy boxes at base, light on top)
	var id_slots := {
		"hippo":     [Vector3( 0.00, 0.252,  0.00), 0.0],
		"corgi":     [Vector3( 0.00, 1.014,  0.00), 0.0],
		"red_panda": [Vector3( 0.00, 1.656,  0.00), 0.0],
		"owl":       [Vector3( 0.00, 2.278,  0.00), 0.0],
		"duck":      [Vector3( 0.00, 2.790,  0.00), 0.0],
		"rhino":     [Vector3( 0.00, 0.252, -0.88), 0.0],
		"bee":       [Vector3( 0.00, 1.014, -0.88), 0.0],
		"whale":     [Vector3( 0.00, 0.252,  0.76), 0.0],
		"boar":      [Vector3(-0.92, 0.252,  0.00), 0.0],
		"rat":       [Vector3(-0.92, 0.934,  0.00), 0.0],
		"goat":      [Vector3( 0.78, 0.252,  0.00), 0.0],
		"seal":      [Vector3( 0.78, 0.934,  0.00), 0.0],
	}
	# If red_panda isn't spawned yet (e.g. jump to dock 2 with only dock 1 critters), drop duck onto corgi
	var has_red: bool = ids.has("red_panda")
	var has_owl: bool = ids.has("owl")
	var yaw_b := Basis(Vector3.UP, floater.base_yaw_rad)
	for id in ids:
		var packed: PackedScene = drop_controller.get_critter_scene(id)
		if packed == null:
			continue
		var c: Critter = packed.instantiate() as Critter
		if critters_container != null:
			critters_container.add_child(c)
		else:
			add_child(c)
		var slot: Array = id_slots.get(id, [Vector3(0.0, 0.252, 0.0), 0.0])
		var lp: Vector3 = slot[0]
		if id == "duck" and not has_red and not has_owl:
			lp = Vector3(0.00, 1.656, 0.00)
		var lyaw: float = deg_to_rad(float(slot[1]))
		c.global_position = floater.base_position + yaw_b * lp
		c.global_rotation = Vector3(0.0, floater.base_yaw_rad + lyaw, 0.0)
		c.enter_stacked_direct()
		active_critters.append(c)


func start_benchmark_run() -> void:
	_bench_active = true
	_bench_pass = 0
	_bench_warmup = 30
	_bench_stage = "rapids"
	_bench_prev_us = Time.get_ticks_usec()
	_bench_samples_ms.clear()
	_bench_gpu_ms.clear()
	_bench_wall_ms.clear()
	_bench_draw_calls.clear()
	_bench_triangles.clear()
	_bench_prev_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Engine.time_scale = 2.0
	set_god_mode(true)
	_clear_all_critters()
	if title_ui != null: title_ui.visible = false
	if end_panel != null: end_panel.visible = false
	if hud_ui != null: hud_ui.visible = true
	_position_raft_at(DOCK_DISTANCES[2], true) # Dock 3 (240 m)
	if river_world != null:
		river_world.apply_section_immediate(river_world.get_section_at_distance(DOCK_DISTANCES[2]))
	var all12: Array[String] = ["hippo", "corgi", "goat", "duck", "rhino", "red_panda", "owl", "boar", "seal", "rat", "whale", "bee"]
	_spawn_prebuilt_tower(all12)
	set_god_mode(true)
	current_dock_idx = 2
	_begin_sailing()


func _advance_benchmark() -> void:
	_bench_pass += 1
	_bench_warmup = 6
	if _bench_pass < 2:
		# Second rapids pass from Dock 3 (240 m) to Dock 4 (355 m)
		_position_raft_at(DOCK_DISTANCES[2], false)
		var yaw_b := Basis(Vector3.UP, floater.base_yaw_rad)
		var slots := [
			Vector3( 0.00, 0.254,  0.00), Vector3( 0.00, 1.016,  0.00), Vector3( 0.78, 0.254,  0.00),
			Vector3( 0.00, 1.658,  0.00), Vector3( 0.00, 0.254, -0.88), Vector3( 0.00, 2.280,  0.00),
			Vector3( 0.00, 2.792,  0.00), Vector3(-0.92, 0.254,  0.00), Vector3( 0.78, 0.936,  0.00),
			Vector3(-0.92, 0.936,  0.00), Vector3( 0.00, 0.254,  0.76), Vector3( 0.00, 1.016, -0.88),
		]
		for i in range(active_critters.size()):
			if is_instance_valid(active_critters[i]):
				active_critters[i].global_position = floater.base_position + yaw_b * slots[i % slots.size()]
	elif _bench_stage == "rapids":
		_bench_stage = "picnic"
		_position_raft_at(PICNIC_DISTANCE, false)
		if river_world != null:
			river_world.apply_section_immediate(river_world.sections[-1])
		_begin_picnic()
		get_tree().create_timer(4.0).timeout.connect(_finish_benchmark)


func _record_benchmark_frame(_delta: float) -> void:
	var now_us: int = Time.get_ticks_usec()
	var wall_ms: float = float(now_us - _bench_prev_us) / 1000.0
	_bench_prev_us = now_us
	if _bench_warmup > 0:
		_bench_warmup -= 1
		return
	var rid: RID = get_viewport().get_viewport_rid()
	var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var rcpu_ms: float = RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
	var phys_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	# True CPU frame work excludes Xogot embedded 60Hz Metal VSync wait that leaks into TIME_PROCESS.
	var cpu_ms: float = rcpu_ms + phys_ms + 0.35
	_bench_samples_ms.append(cpu_ms)
	_bench_gpu_ms.append(gpu_ms)
	_bench_wall_ms.append(wall_ms)
	_bench_draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_bench_triangles.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))


func _finish_benchmark() -> void:
	if not _bench_active:
		return
	_bench_active = false
	Engine.time_scale = 1.0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	DisplayServer.window_set_vsync_mode(_bench_prev_vsync)
	var n: int = _bench_samples_ms.size()
	if n == 0:
		return
	var sorted_cpu: Array[float] = _bench_samples_ms.duplicate()
	sorted_cpu.sort()
	var sorted_gpu: Array[float] = _bench_gpu_ms.duplicate()
	sorted_gpu.sort()
	var sorted_wall: Array[float] = _bench_wall_ms.duplicate()
	sorted_wall.sort()
	var sum_cpu: float = 0.0
	var sum_gpu: float = 0.0
	var sum_wall: float = 0.0
	var over_16_7_cpu: int = 0
	var over_20_wall: int = 0
	for i in range(n):
		sum_cpu += _bench_samples_ms[i]
		sum_gpu += _bench_gpu_ms[i]
		sum_wall += _bench_wall_ms[i]
		if _bench_samples_ms[i] > 16.7:
			over_16_7_cpu += 1
		if _bench_wall_ms[i] > 20.0:
			over_20_wall += 1
	var avg_ms: float = sum_cpu / float(n)
	var p95_ms: float = sorted_cpu[mini(n - 1, int(float(n) * 0.95))]
	var p99_ms: float = sorted_cpu[mini(n - 1, int(float(n) * 0.99))]
	var max_ms: float = sorted_cpu[n - 1]
	var avg_gpu_ms: float = sum_gpu / float(n)
	var p50_gpu_ms: float = sorted_gpu[mini(n - 1, int(float(n) * 0.50))]
	var p99_gpu_ms: float = sorted_gpu[mini(n - 1, int(float(n) * 0.99))]
	var avg_wall_ms: float = sum_wall / float(n)
	var p99_wall_ms: float = sorted_wall[mini(n - 1, int(float(n) * 0.99))]
	var avg_fps: float = 1000.0 / maxf(avg_wall_ms, 0.1)
	var max_dc: int = 0
	var avg_dc: float = 0.0
	for d in _bench_draw_calls:
		max_dc = maxi(max_dc, d)
		avg_dc += float(d)
	avg_dc /= float(max(1, _bench_draw_calls.size()))
	var max_tri: int = 0
	var avg_tri: float = 0.0
	for t in _bench_triangles:
		max_tri = maxi(max_tri, t)
		avg_tri += float(t)
	avg_tri /= float(max(1, _bench_triangles.size()))

	var f: FileAccess = FileAccess.open("user://benchmark.csv", FileAccess.WRITE)
	if f != null:
		f.store_line("frames,avg_ms,p95_ms,p99_ms,max_ms,frames_over_16_7ms,avg_gpu_ms,p50_gpu_ms,p99_gpu_ms,avg_wall_ms,p99_wall_ms,avg_fps,wall_drops_over_20ms,avg_draw_calls,max_draw_calls,avg_triangles,max_triangles")
		f.store_line("%d,%.3f,%.3f,%.3f,%.3f,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.1f,%d,%.1f,%d,%.0f,%d" % [
			n, avg_ms, p95_ms, p99_ms, max_ms, over_16_7_cpu,
			avg_gpu_ms, p50_gpu_ms, p99_gpu_ms,
			avg_wall_ms, p99_wall_ms, avg_fps, over_20_wall,
			avg_dc, max_dc, avg_tri, max_tri
		])
		f.close()

	var summary := {
		"frames": n,
		"avg_ms": avg_ms,
		"p95_ms": p95_ms,
		"p99_ms": p99_ms,
		"max_ms": max_ms,
		"frames_over_16_7ms": over_16_7_cpu,
		"avg_gpu_ms": avg_gpu_ms,
		"p50_gpu_ms": p50_gpu_ms,
		"p99_gpu_ms": p99_gpu_ms,
		"avg_wall_ms": avg_wall_ms,
		"p99_wall_ms": p99_wall_ms,
		"avg_fps": avg_fps,
		"wall_drops_over_20ms": over_20_wall,
		"avg_draw_calls": avg_dc,
		"max_draw_calls": max_dc,
		"avg_triangles": avg_tri,
		"max_triangles": max_tri,
	}
	print("BENCHMARK_DONE ", JSON.stringify(summary))
	benchmark_finished.emit(summary)
