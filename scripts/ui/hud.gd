class_name HudUI
extends Control
## Main gameplay HUD matching Concepts 1 & 2:
## Top-left critter counter, top-center pause button, top-right river progress bar,
## bottom-left balance meter, bottom-center 3 portrait bubbles + Dock 1 hint,
## bottom-right touch rotate buttons, and floating score/splash popups.

signal rotate_pressed(step_dir: int)
signal pause_pressed()

var count_label: Label = null
var progress_bar: RiverProgressBar = null
var balance_meter: BalanceMeter = null
var hint_panel: Control = null
var touch_controls: Control = null
var bubble_icons: Array[TextureRect] = []
var bubble_panels: Array[Control] = []
var pop_pool: Array[Label] = []

var _portraits: Dictionary = {}
var _last_count: int = -1
var _last_queue_key: String = ""
var _hint_faded: bool = false
var _pop_idx: int = 0


func _ready() -> void:
	count_label = get_node_or_null("TopLeftCounter/HBox/CountLabel") as Label
	progress_bar = get_node_or_null("RiverProgressBar") as RiverProgressBar
	balance_meter = get_node_or_null("BalanceMeter") as BalanceMeter
	hint_panel = get_node_or_null("HintPanel") as Control
	touch_controls = get_node_or_null("TouchRotateBox") as Control

	for i in range(3):
		var bp: Control = get_node_or_null("NextBubbles/Bubble%d" % i) as Control
		if bp != null:
			bubble_panels.append(bp)
			var tex_rect: TextureRect = bp.get_node_or_null("Portrait") as TextureRect
			if tex_rect != null:
				bubble_icons.append(tex_rect)

	var pop_root: Node = get_node_or_null("ScorePops")
	if pop_root != null:
		for ch in pop_root.get_children():
			if ch is Label:
				var lb: Label = ch as Label
				lb.visible = false
				pop_pool.append(lb)

	var rot_l: BaseButton = get_node_or_null("TouchRotateBox/RotateLeftBtn") as BaseButton
	if rot_l != null:
		rot_l.pressed.connect(func() -> void: rotate_pressed.emit(-1))
	var rot_r: BaseButton = get_node_or_null("TouchRotateBox/RotateRightBtn") as BaseButton
	if rot_r != null:
		rot_r.pressed.connect(func() -> void: rotate_pressed.emit(1))
	var pause_b: BaseButton = get_node_or_null("PauseBtn") as BaseButton
	if pause_b != null:
		pause_b.pressed.connect(func() -> void: pause_pressed.emit())

	# Preload all 12 static critter portraits (zero live 3D rendering!)
	for id in ["hippo", "rhino", "boar", "whale", "corgi", "red_panda", "goat", "seal", "owl", "duck", "rat", "bee"]:
		var p: String = "res://assets/ui/portraits/%s.png" % id
		if ResourceLoader.exists(p):
			_portraits[id] = load(p)

	# Wire GameController score/splash pop signal if present
	var gc: Node = get_tree().current_scene.get_node_or_null("GameController") if get_tree().current_scene != null else null
	if gc != null and gc.has_signal("score_pop_requested") and not gc.is_connected("score_pop_requested", spawn_world_pop):
		gc.connect("score_pop_requested", spawn_world_pop)


func reset_hud(show_touch: bool) -> void:
	_last_count = -1
	_last_queue_key = ""
	_hint_faded = false
	if hint_panel != null:
		hint_panel.visible = true
		hint_panel.modulate.a = 1.0
	set_touch_controls_visible(show_touch)
	for lb in pop_pool:
		lb.visible = false


func set_touch_controls_visible(vis: bool) -> void:
	if touch_controls != null:
		touch_controls.visible = vis


func update_hud(critter_count: int, river_progress: float, roll_deg: float, _tower_height: float, drops_total: int, dock_idx: int, is_dropping: bool) -> void:
	if count_label != null and critter_count != _last_count:
		_last_count = critter_count
		count_label.text = str(critter_count)
		var pill: Control = get_node_or_null("TopLeftCounter") as Control
		if pill != null:
			pill.pivot_offset = pill.size * 0.5
			pill.scale = Vector2(1.12, 1.12)
			var tw: Tween = create_tween()
			tw.tween_property(pill, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if progress_bar != null:
		progress_bar.set_progress(river_progress)
	if balance_meter != null:
		balance_meter.set_roll_deg(roll_deg)

	# Dock 1 hint line fades smoothly after the 3rd drop (GDD Section 13)
	if hint_panel != null and not _hint_faded:
		if drops_total >= 3 or dock_idx > 0 or not is_dropping:
			if drops_total >= 3 or dock_idx > 0:
				_hint_faded = true
				var tw: Tween = create_tween()
				tw.tween_property(hint_panel, "modulate:a", 0.0, 0.45)
				tw.tween_callback(func() -> void: hint_panel.visible = false)


func update_queue_bubbles(upcoming_ids: Array[String]) -> void:
	var key: String = ",".join(upcoming_ids)
	if key == _last_queue_key:
		return
	_last_queue_key = key
	for i in range(bubble_panels.size()):
		var bp: Control = bubble_panels[i]
		if i < upcoming_ids.size():
			bp.visible = true
			if i < bubble_icons.size():
				var tex: Texture2D = _portraits.get(upcoming_ids[i], null) as Texture2D
				bubble_icons[i].texture = tex
			bp.pivot_offset = bp.size * 0.5
			bp.scale = Vector2(0.86, 0.86)
			var tw: Tween = create_tween()
			tw.tween_property(bp, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			bp.visible = false


func spawn_world_pop(text: String, world_pos: Vector3, is_splash: bool) -> void:
	if pop_pool.is_empty():
		return
	var lb: Label = pop_pool[_pop_idx]
	_pop_idx = (_pop_idx + 1) % pop_pool.size()
	lb.text = text
	lb.add_theme_color_override("font_color", Color("#3AB8FF") if is_splash else Color("#FFE652"))
	var cam: Camera3D = get_viewport().get_camera_3d()
	var screen_pt := Vector2(size.x * 0.5, size.y * 0.40)
	if cam != null and not cam.is_position_behind(world_pos):
		screen_pt = cam.unproject_position(world_pos)
	lb.visible = true
	lb.modulate.a = 1.0
	var pop_x: float = clampf(screen_pt.x - 240.0, 40.0, maxf(40.0, size.x - 560.0))
	var pop_y: float = clampf(screen_pt.y - 36.0, 120.0, maxf(120.0, size.y - 260.0))
	lb.position = Vector2(pop_x, pop_y)
	lb.scale = Vector2(0.7, 0.7)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "position:y", lb.position.y - 75.0, 1.0 if is_splash else 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "modulate:a", 0.0, 0.35).set_delay(0.65 if is_splash else 0.95)
	tw.chain().tween_callback(func() -> void: lb.visible = false)
