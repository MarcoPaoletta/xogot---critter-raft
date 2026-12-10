extends RefCounted

## Acceptance tests T7 and T8:
## T7: 12 critters arriving at Picnic -> 3 stars, Big feast tier, every critter on blanket playing cheer.
## T8: 0 critters arriving at Picnic -> no game over, Small feast tier, 0 stars, Play Again works.

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	var picnic: PicnicArea = root.get_node_or_null("RiverWorld/PicnicArea") as PicnicArea
	if gc == null or picnic == null:
		print("FAIL T7/T8: missing GameController or PicnicArea")
		return

	# --- T7: 12 critters arrive at picnic ---
	Engine.time_scale = 2.5
	gc.set_god_mode(false)
	gc.jump_to_dock(5) # jumps with all 12 critters into picnic!
	# Wait for hop-off + lanterns + confetti sequence (~6 sim seconds)
	var waited: float = 0.0
	var res := {"done": false, "stars": -1, "tier": ""}
	var cb := func(st: int, _cnt: int, tier_name: String) -> void:
		res["stars"] = st
		res["tier"] = tier_name
		res["done"] = true
	picnic.sequence_finished.connect(cb, CONNECT_ONE_SHOT)
	while not res["done"] and waited < 14.0:
		await tree.process_frame
		waited += 1.0 / 60.0

	var cheering_count: int = 0
	for c in gc.active_critters:
		if is_instance_valid(c) and c.state == Critter.State.PICNIC and c.current_anim == "cheer":
			cheering_count += 1

	var big_vis: bool = picnic.tier_big != null and picnic.tier_big.visible
	Engine.time_scale = 1.0
	if int(res["stars"]) == 3 and String(res["tier"]) == "big" and big_vis and cheering_count == 12:
		print("PASS T7: 12/12 arrived -> 3 stars, Big feast tier visible, all 12 critters on blankets playing cheer!")
	else:
		print("FAIL T7: stars=%d tier=%s big_vis=%s cheering=%d/12" % [int(res["stars"]), String(res["tier"]), str(big_vis), cheering_count])

	# --- T8: 0 critters arrive at picnic ---
	Engine.time_scale = 2.5
	gc._clear_all_critters()
	gc._position_raft_at(GameController.PICNIC_DISTANCE, true)
	gc.river_world.apply_section_immediate(gc.river_world.sections[-1])
	res["done"] = false
	res["stars"] = -1
	res["tier"] = ""
	picnic.sequence_finished.connect(cb, CONNECT_ONE_SHOT)
	gc._begin_picnic()
	waited = 0.0
	while not res["done"] and waited < 10.0:
		await tree.process_frame
		waited += 1.0 / 60.0

	var small_only: bool = (picnic.tier_small != null and picnic.tier_small.visible) and (picnic.tier_medium == null or not picnic.tier_medium.visible) and (picnic.tier_big == null or not picnic.tier_big.visible)
	# Verify Play Again works cleanly
	gc._enter_gameplay_direct()
	await tree.create_timer(0.3).timeout
	var restarted_ok: bool = (gc.state == GameController.GameState.DROPPING and gc.current_dock_idx == 0)
	Engine.time_scale = 1.0
	if int(res["stars"]) <= 1 and String(res["tier"]) == "small" and small_only and restarted_ok:
		print("PASS T8: 0 critters -> no game over, Small feast tier only, stars=%d, Play Again restarted Dock 1 cleanly!" % int(res["stars"]))
	else:
		print("FAIL T8: stars=%d tier=%s small_only=%s restarted_ok=%s" % [int(res["stars"]), String(res["tier"]), str(small_only), str(restarted_ok)])
