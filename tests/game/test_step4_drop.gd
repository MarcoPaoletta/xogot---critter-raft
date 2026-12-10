extends RefCounted

## Step 4 First Playable & Drop Perceptual Verification:
## Drops all 4 Dock 1 critters (Hippo, Corgi, Goat, Duck) with aim, rotate, landing shadow,
## squash & dust, verifies tower stands and raft casts off cleanly.

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	var dc: DropController = root.get_node_or_null("DropController") as DropController
	if gc == null or dc == null:
		print("FAIL step4: missing GameController or DropController")
		return

	# Wait for first critter to hop into hand
	var wait_s: float = 0.0
	while dc.held_critter == null and wait_s < 4.0:
		await tree.process_frame
		wait_s += 1.0 / 60.0
	if dc.held_critter == null:
		print("FAIL step4: first critter never entered hand")
		return

	print("INFO step4: first held critter = %s (in %.2fs)" % [dc.held_critter.critter_id, wait_s])

	# Drop Hippo centered, Corgi centered on Hippo, Goat on Corgi, Duck on Goat (with Q/E rotation!)
	var targets := [
		Vector2(0.0, 0.0),
		Vector2(0.0, 0.0),
		Vector2(0.0, 0.0),
		Vector2(0.0, 0.0),
	]
	for i in range(4):
		var w: float = 0.0
		while dc.held_critter == null and w < 4.0:
			await tree.process_frame
			w += 1.0 / 60.0
		if dc.held_critter == null:
			print("FAIL step4: critter %d never entered hand" % i)
			return
		var t: Vector2 = targets[i]
		dc.set_aim_local(t.x, t.y)
		if i == 1:
			dc.rotate_held(1)
			await tree.create_timer(0.18).timeout
		elif i == 2:
			dc.rotate_held(-1)
			await tree.create_timer(0.18).timeout
		else:
			await tree.create_timer(0.12).timeout
		# Capture right before dropping Duck (critter #4) so we see the glowing held critter + landing shadow over the 3-high tower!
		if i == 3:
			print("READY_FOR_HELD_SHOT")
			await tree.create_timer(0.25).timeout
		var ok: bool = dc.drop_held()
		if not ok:
			print("FAIL step4: drop_held returned false at %d" % i)
			return
		await tree.create_timer(0.65).timeout

	# Wait for cast-off into SAILING state
	var cast_wait: float = 0.0
	while gc.state != GameController.GameState.SAILING and cast_wait < 6.0:
		await tree.process_frame
		cast_wait += 1.0 / 60.0

	var on_raft: int = 0
	for c in gc.active_critters:
		if is_instance_valid(c) and c.state == Critter.State.STACKED:
			on_raft += 1
	if gc.state == GameController.GameState.SAILING and on_raft == 4:
		print("PASS step4: all 4 Dock 1 critters dropped cleanly, tower height=%.2fm, cast off into SAILING" % gc.tower_height)
	else:
		print("FAIL step4: state=%d on_raft=%d height=%.2fm" % [gc.state, on_raft, gc.tower_height])
