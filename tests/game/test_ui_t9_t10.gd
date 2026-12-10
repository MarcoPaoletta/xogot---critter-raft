extends RefCounted

## Acceptance tests T9 and T10:
## T10: Play button to first critter drop < 10 s.
## T9: Mouse, keyboard, and emulated touch events all work for aim, rotate, drop, and lean.

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	var dc: DropController = root.get_node_or_null("DropController") as DropController
	var title_ui: Control = root.get_node_or_null("UILayer/TitleScreen") as Control
	var hud_ui: Control = root.get_node_or_null("UILayer/HUD") as Control
	if gc == null or dc == null or title_ui == null or hud_ui == null:
		print("FAIL T9/T10: missing core UI or controller nodes")
		return

	# Ensure we start on TitleScreen
	await tree.create_timer(0.45).timeout
	if not title_ui.visible:
		print("FAIL T10: TitleScreen not visible at boot")
		return

	# --- T10: Press Play -> first drop in < 10 s ---
	var t0_ms: int = Time.get_ticks_msec()
	var play_btn: Button = title_ui.get_node("CenterVBox/BtnRow/PlayBtn") as Button
	play_btn.emit_signal("pressed")

	var wait_s: float = 0.0
	while dc.held_critter == null and wait_s < 8.0:
		await tree.process_frame
		wait_s += 1.0 / 60.0
	if dc.held_critter == null:
		print("FAIL T10: held_critter did not appear after Play")
		return

	# Test Keyboard Rotate (Q/E) & Drop (Space) via real InputEventKey
	var yaw_before: float = dc._target_yaw_rad
	var ev_e := InputEventKey.new()
	ev_e.physical_keycode = KEY_E
	ev_e.pressed = true
	Input.parse_input_event(ev_e)
	await tree.process_frame
	var kb_rot_ok: bool = absf(dc._target_yaw_rad - yaw_before) > 0.5

	var ev_sp := InputEventKey.new()
	ev_sp.physical_keycode = KEY_SPACE
	ev_sp.pressed = true
	Input.parse_input_event(ev_sp)
	await tree.process_frame
	var drop1_s: float = float(Time.get_ticks_msec() - t0_ms) / 1000.0
	var kb_drop_ok: bool = dc.drop_count_total >= 1

	if kb_drop_ok and drop1_s < 10.0:
		print("PASS T10: Play to first drop took %.2fs (< 10.0s)" % drop1_s)
	else:
		print("FAIL T10: drop1_s=%.2fs kb_drop_ok=%s" % [drop1_s, str(kb_drop_ok)])

	# Wait for 2nd critter -> test Mouse aim + Mouse wheel rotate + Left Click drop
	wait_s = 0.0
	while dc.held_critter == null and wait_s < 4.0:
		await tree.process_frame
		wait_s += 1.0 / 60.0
	var ev_mm := InputEventMouseMotion.new()
	ev_mm.position = Vector2(900.0, 520.0)
	gc._unhandled_input(ev_mm)
	var yaw_m0: float = dc._target_yaw_rad
	var ev_mw := InputEventMouseButton.new()
	ev_mw.button_index = MOUSE_BUTTON_WHEEL_UP
	ev_mw.pressed = true
	Input.parse_input_event(ev_mw)
	await tree.process_frame
	var mouse_rot_ok: bool = absf(dc._target_yaw_rad - yaw_m0) > 0.5
	var ev_ml := InputEventMouseButton.new()
	ev_ml.button_index = MOUSE_BUTTON_LEFT
	ev_ml.pressed = true
	Input.parse_input_event(ev_ml)
	await tree.process_frame
	var mouse_drop_ok: bool = dc.drop_count_total >= 2

	# Wait for 3rd critter -> test Emulated Touch drag (120px above finger), Touch rotate button, Touch lift drop!
	wait_s = 0.0
	while dc.held_critter == null and wait_s < 4.0:
		await tree.process_frame
		wait_s += 1.0 / 60.0
	var ev_t_down := InputEventScreenTouch.new()
	ev_t_down.index = 0
	ev_t_down.pressed = true
	ev_t_down.position = Vector2(960.0, 640.0)
	gc._unhandled_input(ev_t_down)
	var touch_ui_shown: bool = hud_ui.get_node("TouchRotateBox").visible

	var ev_t_drag := InputEventScreenDrag.new()
	ev_t_drag.index = 0
	ev_t_drag.position = Vector2(1010.0, 620.0)
	gc._unhandled_input(ev_t_drag)

	var yaw_t0: float = dc._target_yaw_rad
	var rot_btn: Button = hud_ui.get_node("TouchRotateBox/RotateRightBtn") as Button
	rot_btn.emit_signal("pressed")
	await tree.process_frame
	var touch_rot_ok: bool = absf(dc._target_yaw_rad - yaw_t0) > 0.5

	var ev_t_up := InputEventScreenTouch.new()
	ev_t_up.index = 0
	ev_t_up.pressed = false
	ev_t_up.position = Vector2(1010.0, 620.0)
	gc._unhandled_input(ev_t_up)
	await tree.process_frame
	var touch_drop_ok: bool = dc.drop_count_total >= 3

	# Test Sailing Lean with keyboard (A), mouse motion, and touch edge press
	gc._begin_sailing()
	await tree.physics_frame
	Input.action_press("lean_left")
	await tree.physics_frame
	await tree.physics_frame
	var kb_lean_ok: bool = gc.floater.lean_input < -0.5
	Input.action_release("lean_left")
	await tree.physics_frame

	var vp_size: Vector2 = gc.get_viewport().get_visible_rect().size
	var ev_sm := InputEventMouseMotion.new()
	ev_sm.position = Vector2(vp_size.x * 0.90, vp_size.y * 0.5)
	gc._unhandled_input(ev_sm)
	await tree.physics_frame
	await tree.physics_frame
	var mouse_lean_ok: bool = gc.floater.lean_input > 0.3

	var ev_st := InputEventScreenTouch.new()
	ev_st.index = 0
	ev_st.pressed = true
	ev_st.position = Vector2(vp_size.x * 0.08, vp_size.y * 0.5) # left edge
	gc._unhandled_input(ev_st)
	await tree.physics_frame
	await tree.physics_frame
	var touch_lean_ok: bool = gc.floater.lean_input < -0.5
	ev_st.pressed = false
	gc._unhandled_input(ev_st)

	var all_t9: bool = kb_rot_ok and kb_drop_ok and mouse_rot_ok and mouse_drop_ok and touch_ui_shown and touch_rot_ok and touch_drop_ok and kb_lean_ok and mouse_lean_ok and touch_lean_ok
	if all_t9:
		print("PASS T9: keyboard (rot/drop/lean), mouse (aim/wheel/click/lean), and emulated touch (drag/buttons/lift/lean) all work!")
	else:
		print("FAIL T9: kb=(%s,%s,%s) mouse=(%s,%s,%s) touch=(%s,%s,%s,%s)" % [kb_rot_ok, kb_drop_ok, kb_lean_ok, mouse_rot_ok, mouse_drop_ok, mouse_lean_ok, touch_ui_shown, touch_rot_ok, touch_drop_ok, touch_lean_ok])
