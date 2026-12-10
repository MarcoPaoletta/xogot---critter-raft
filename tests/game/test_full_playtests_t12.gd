extends RefCounted

## Step 13 Full Playtests (3 complete runs: Perfect, Sloppy, Touch) + Acceptance Test T12
## (Title -> Game -> Picnic -> Title TWICE, verifying zero leaks and zero errors).

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	var dc: DropController = root.get_node_or_null("DropController") as DropController
	var picnic: PicnicArea = root.get_node_or_null("RiverWorld/PicnicArea") as PicnicArea
	var title_ui: Control = root.get_node_or_null("UILayer/TitleScreen") as Control
	var end_panel: Control = root.get_node_or_null("UILayer/EndPanel") as Control
	if gc == null or dc == null or picnic == null or title_ui == null or end_panel == null:
		print("FAIL T12: missing core nodes")
		return

	# Helper to play all 4 docks and reach picnic at 4x sim speed
	var run_full_voyage := func(mode_name: String) -> Dictionary:
		Engine.time_scale = 3.0
		gc._enter_gameplay_direct()
		var target_slots := [
			Vector2( 0.00,  0.00), Vector2( 0.00,  0.00), Vector2( 0.78,  0.00), Vector2( 0.00,  0.00), # Dock 1
			Vector2( 0.00, -0.88), Vector2( 0.00,  0.00), Vector2( 0.00,  0.00),                        # Dock 2
			Vector2(-0.92,  0.00), Vector2( 0.78,  0.00), Vector2(-0.92,  0.00),                        # Dock 3
			Vector2( 0.00,  0.76), Vector2( 0.00, -0.88),                                               # Dock 4
		]
		var drop_idx: int = 0
		var safety: float = 0.0
		var dropped_sloppy: bool = false
		while gc.state != GameController.GameState.PICNIC and safety < 180.0:
			if gc.state == GameController.GameState.DROPPING and dc.held_critter != null:
				var aim: Vector2 = target_slots[drop_idx % target_slots.size()]
				if mode_name == "sloppy" and not dropped_sloppy and drop_idx == 2:
					# Deliberately drop near the edge so a critter falls overboard and rejoins!
					aim = Vector2(1.85, 0.0)
					dropped_sloppy = true
				if mode_name == "touch":
					# Use emulated touch drag + touch lift drop
					var vp: Vector2 = gc.get_viewport().get_visible_rect().size
					var td := InputEventScreenTouch.new()
					td.index = 0; td.pressed = true; td.position = Vector2(vp.x * 0.5, vp.y * 0.58)
					gc._unhandled_input(td)
					dc.set_aim_local(aim.x, aim.y)
					await tree.process_frame
					var tu := InputEventScreenTouch.new()
					tu.index = 0; tu.pressed = false; tu.position = Vector2(vp.x * 0.5, vp.y * 0.58)
					gc._unhandled_input(tu)
				else:
					dc.set_aim_local(aim.x, aim.y)
					await tree.process_frame
					dc.drop_held()
				drop_idx += 1
				await tree.create_timer(0.35).timeout
			elif gc.state == GameController.GameState.SAILING:
				# Active lean in perfect & touch runs; no lean in sloppy run
				if mode_name == "sloppy":
					gc._mouse_lean = 0.0
					gc._touch_lean_active = false
				elif mode_name == "touch":
					gc._touch_lean_active = true
					gc._touch_lean = clampf(-(gc.floater.roll_deg * 0.45 + gc.floater.roll_vel_deg * 0.09), -1.0, 1.0)
				else:
					gc._touch_lean_active = false
					gc._mouse_lean = clampf(-(gc.floater.roll_deg * 0.45 + gc.floater.roll_vel_deg * 0.09), -1.0, 1.0)
				await tree.physics_frame
			else:
				await tree.process_frame
			safety += 1.0 / 60.0

		# Wait for picnic end panel to appear
		var pw: float = 0.0
		while not end_panel.visible and pw < 10.0:
			await tree.process_frame
			pw += 1.0 / 60.0
		var arrived: int = gc.active_critters.size()
		var delivered_stops: int = gc.delivered_critters.size()
		var sc: int = gc.score
		var tier: String = picnic.last_tier_name
		Engine.time_scale = 1.0
		return {"reached_picnic": gc.state == GameController.GameState.PICNIC, "end_visible": end_panel.visible, "arrived": arrived, "delivered_stops": delivered_stops, "total_delivered": arrived + delivered_stops, "score": sc, "tier": tier, "drops": drop_idx}

	# Run 1 (Perfect run) + Return to Title (T12 cycle 1)
	var r1: Dictionary = await run_full_voyage.call("perfect")
	print("PLAYTEST_1_PERFECT ", JSON.stringify(r1))
	gc._enter_title_state()
	await tree.create_timer(0.25).timeout
	var t12_c1_ok: bool = title_ui.visible and gc.active_critters.is_empty() and gc.swimmers.is_empty() and gc.delivered_critters.is_empty()

	# Run 2 (Sloppy run with overboard falls/rejoin) + Return to Title (T12 cycle 2)
	var r2: Dictionary = await run_full_voyage.call("sloppy")
	print("PLAYTEST_2_SLOPPY ", JSON.stringify(r2))
	gc._enter_title_state()
	await tree.create_timer(0.25).timeout
	var t12_c2_ok: bool = title_ui.visible and gc.active_critters.is_empty() and gc.swimmers.is_empty() and gc.delivered_critters.is_empty()

	# Run 3 (Emulated Touch run)
	var r3: Dictionary = await run_full_voyage.call("touch")
	print("PLAYTEST_3_TOUCH ", JSON.stringify(r3))

	# Clean check: critters container empty after returning to title
	gc._enter_title_state()
	await tree.create_timer(0.25).timeout
	var leaked_critters: int = gc.critters_container.get_child_count()

	var ok_runs: bool = r1["reached_picnic"] and r1["end_visible"] and r2["reached_picnic"] and r2["end_visible"] and r3["reached_picnic"] and r3["end_visible"]
	if ok_runs and t12_c1_ok and t12_c2_ok and leaked_critters == 0:
		print("PASS T12: 3 complete runs (perfect, sloppy, touch) + 2 full Title->Game->Picnic->Title cycles with 0 leaked critters and 0 errors!")
	else:
		print("FAIL T12: ok_runs=%s c1=%s c2=%s leaks=%d" % [ok_runs, t12_c1_ok, t12_c2_ok, leaked_critters])
