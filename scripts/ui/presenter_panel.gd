class_name PresenterPanel
extends Control
## F1 / 3-finger-tap Presenter Panel for filming and QA (GDD Section 16).
## Hidden by default in the saved scene.

var _gc: GameController = null
var _stats_label: Label = null
var _wave_val_label: Label = null
var _damp_val_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stats_label = get_node_or_null("Card/VBox/StatsLabel") as Label
	_wave_val_label = get_node_or_null("Card/VBox/WaveRow/Val") as Label
	_damp_val_label = get_node_or_null("Card/VBox/DampRow/Val") as Label
	_status_label = get_node_or_null("Card/VBox/BenchStatus") as Label

	for i in range(1, 6):
		var b: BaseButton = get_node_or_null("Card/VBox/JumpRow/Jump%d" % i) as BaseButton
		if b != null:
			var idx: int = i
			b.pressed.connect(func() -> void:
				if _gc != null: _gc.jump_to_dock(idx)
			)

	for pair in [["Scale1x", 1.0], ["Scale2x", 2.0], ["Scale4x", 4.0]]:
		var b: BaseButton = get_node_or_null("Card/VBox/TimeRow/%s" % pair[0]) as BaseButton
		if b != null:
			var sc: float = float(pair[1])
			b.pressed.connect(func() -> void: Engine.time_scale = sc)

	var god_cb: CheckButton = get_node_or_null("Card/VBox/GodToggle") as CheckButton
	if god_cb != null:
		god_cb.toggled.connect(func(v: bool) -> void:
			if _gc != null: _gc.set_god_mode(v)
		)

	var com_cb: CheckButton = get_node_or_null("Card/VBox/ComToggle") as CheckButton
	if com_cb != null:
		com_cb.toggled.connect(func(v: bool) -> void:
			if _gc != null: _gc.show_com_dot_override = v
		)

	var hud_cb: CheckButton = get_node_or_null("Card/VBox/HideHudToggle") as CheckButton
	if hud_cb != null:
		hud_cb.toggled.connect(func(v: bool) -> void:
			if _gc != null: _gc.set_hud_hidden(v)
		)

	var wave_sl: HSlider = get_node_or_null("Card/VBox/WaveRow/Slider") as HSlider
	if wave_sl != null:
		wave_sl.value_changed.connect(func(v: float) -> void:
			if _wave_val_label != null: _wave_val_label.text = "%.2f" % v
			if _gc != null and _gc.floater != null:
				_gc.floater.wave_scale = v
		)

	var damp_sl: HSlider = get_node_or_null("Card/VBox/DampRow/Slider") as HSlider
	if damp_sl != null:
		damp_sl.value_changed.connect(func(v: float) -> void:
			if _damp_val_label != null: _damp_val_label.text = "%.1f" % v
			if _gc != null and _gc.floater != null:
				_gc.floater.c_roll = v
		)

	var bench_btn: BaseButton = get_node_or_null("Card/VBox/ActionRow/BenchBtn") as BaseButton
	if bench_btn != null:
		bench_btn.pressed.connect(func() -> void:
			if _gc != null:
				if _status_label != null: _status_label.text = "Running OBS benchmark..."
				_gc.start_benchmark_run()
		)

	var rst_btn: BaseButton = get_node_or_null("Card/VBox/ActionRow/RestartBtn") as BaseButton
	if rst_btn != null:
		rst_btn.pressed.connect(func() -> void:
			if _gc != null: _gc.start_new_run()
		)

	var close_btn: BaseButton = get_node_or_null("Card/VBox/HeaderRow/CloseBtn") as BaseButton
	if close_btn != null:
		close_btn.pressed.connect(func() -> void: visible = false)


func bind_controller(gc: GameController) -> void:
	_gc = gc
	if _gc != null and not _gc.benchmark_finished.is_connected(_on_benchmark_finished):
		_gc.benchmark_finished.connect(_on_benchmark_finished)


func _on_benchmark_finished(s: Dictionary) -> void:
	if _status_label != null:
		_status_label.text = "avg %.2fms | p99 %.2fms | >16.7: %d | DC %d | Tri %d" % [
			float(s.get("avg_ms", 0.0)),
			float(s.get("p99_ms", 0.0)),
			int(s.get("frames_over_16_7ms", 0)),
			int(s.get("max_draw_calls", 0)),
			int(s.get("max_triangles", 0)),
		]


func _process(delta: float) -> void:
	if not visible or _stats_label == null:
		return
	var fps: int = int(Engine.get_frames_per_second())
	var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var tri: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	_stats_label.text = "FPS %d | %.2f ms | DC %d | Tri %d" % [fps, delta * 1000.0, dc, tri]
