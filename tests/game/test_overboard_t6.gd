extends RefCounted

## Acceptance test T6: a critter overboard -> splash, swims beside raft, rejoins next dock queue at the END.

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	var dc: DropController = root.get_node_or_null("DropController") as DropController
	if gc == null or dc == null:
		print("FAIL T6: missing GameController or DropController")
		return

	gc.set_god_mode(false)
	gc._clear_all_critters()
	gc._position_raft_at(95.0, true) # 20 m before Dock 2 (115 m)
	gc.river_world.apply_section_immediate(gc.river_world.sections[0])
	gc._spawn_prebuilt_tower(["hippo", "corgi"])
	gc.current_dock_idx = 0
	gc._begin_sailing()

	# Push Corgi off the side into the water
	var corgi: Critter = gc.active_critters[1]
	corgi.global_position = gc.raft.to_global(Vector3(2.4, -0.35, 0.0))
	for _i in range(20):
		await tree.physics_frame

	var became_swimmer: bool = (corgi.state == Critter.State.SWIMMING) and gc.swimmers.has(corgi)
	if not became_swimmer:
		print("FAIL T6: corgi did not enter SWIMMING state (state=%d swimmers=%d)" % [corgi.state, gc.swimmers.size()])
		return

	# Sail to Dock 2 (speed up 3x)
	Engine.time_scale = 3.0
	var wait_s: float = 0.0
	while gc.state != GameController.GameState.DROPPING and wait_s < 18.0:
		await tree.physics_frame
		wait_s += gc.raft.get_physics_process_delta_time()
	Engine.time_scale = 1.0

	if gc.state != GameController.GameState.DROPPING or gc.current_dock_idx != 1:
		print("FAIL T6: did not arrive at Dock 2 (state=%d dock=%d)" % [gc.state, gc.current_dock_idx])
		return

	# Wait a moment for queue setup; Dock 2 normally has [rhino, red_panda, owl]; corgi must be at the END!
	await tree.create_timer(0.2).timeout
	var end_id: String = dc.queue_critters[-1].critter_id if not dc.queue_critters.is_empty() else ""
	if end_id == "corgi" and gc.swimmers.is_empty():
		print("PASS T6: overboard corgi splashed, swam alongside raft, and rejoined END of Dock 2 queue (queue_len=%d, last=%s)" % [dc.queue_critters.size(), end_id])
	else:
		print("FAIL T6: expected corgi at end of Dock 2 queue, got end_id=%s swimmers=%d" % [end_id, gc.swimmers.size()])
