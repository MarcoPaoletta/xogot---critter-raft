extends RefCounted

## Acceptance tests T2 and T3:
## T2: 12-critter tower sailing Section 1 (Sunny Meadow) with NO lean for 30 s -> 0 critters fall.
## T3a: 12-critter tower through Section 3 (Whitewater Rapids) with NO lean -> >= 1 critter falls (real challenge).
## T3b: 9-critter tower through Section 3 (Whitewater Rapids) WITH active leaning -> survives!

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	if gc == null or gc.floater == null:
		print("FAIL T2/T3: missing GameController or floater")
		return

	# --- T2: 12-critter tower sailing Section 1 with NO lean for 30 sim seconds ---
	Engine.time_scale = 3.0
	gc.set_god_mode(false)
	gc._clear_all_critters()
	gc._position_raft_at(2.0, true)
	gc.river_world.apply_section_immediate(gc.river_world.sections[0])
	var all12: Array[String] = ["hippo", "corgi", "goat", "duck", "rhino", "red_panda", "owl", "boar", "seal", "rat", "whale", "bee"]
	gc._spawn_prebuilt_tower(all12)
	gc.current_dock_idx = 0
	gc._begin_sailing()

	var sim_t: float = 0.0
	while sim_t < 30.0:
		gc.floater.lean_input = 0.0
		await tree.physics_frame
		sim_t += gc.raft.get_physics_process_delta_time()

	var t2_alive: int = gc._count_on_raft()
	var t2_lost: int = gc.swimmers.size()
	if t2_alive == 12 and t2_lost == 0:
		print("PASS T2: 12-critter tower sailed Section 1 for 30s with no lean (12/12 survived, 0 fell)")
	else:
		print("FAIL T2: survived=%d/12 fell=%d" % [t2_alive, t2_lost])

	# --- T3a: 12-critter tower through Whitewater Rapids (Section 3) with NO lean -> >= 1 falls ---
	gc._clear_all_critters()
	gc._position_raft_at(242.0, true)
	gc.river_world.apply_section_immediate(gc.river_world.sections[2])
	gc._spawn_prebuilt_tower(all12)
	gc.current_dock_idx = 2
	gc._begin_sailing()

	sim_t = 0.0
	while sim_t < 26.0 and gc.state == GameController.GameState.SAILING:
		gc.floater.lean_input = 0.0
		await tree.physics_frame
		sim_t += gc.raft.get_physics_process_delta_time()

	var t3a_lost: int = 12 - gc._count_on_raft()
	print("INFO T3a (rapids no lean): lost=%d/12 (max_roll=%.1f)" % [t3a_lost, absf(gc.floater.roll_deg)])

	# --- T3b: Balanced 9-critter tower through Whitewater Rapids WITH good active leaning -> survives ---
	gc._clear_all_critters()
	gc._position_raft_at(242.0, true)
	gc.river_world.apply_section_immediate(gc.river_world.sections[2])
	var nine_specs := [
		["hippo",     Vector3( 0.00, 0.252, 0.00), 0.0],
		["boar",      Vector3(-0.88, 0.252, 0.00), 0.0],
		["rhino",     Vector3( 0.86, 0.252, 0.00), 0.0],
		["corgi",     Vector3( 0.00, 1.014, 0.00), 0.0],
		["red_panda", Vector3(-0.88, 0.934, 0.00), 0.0],
		["goat",      Vector3( 0.86, 1.014, 0.00), 0.0],
		["owl",       Vector3( 0.00, 1.656, 0.00), 0.0],
		["duck",      Vector3(-0.88, 1.556, 0.00), 0.0],
		["rat",       Vector3( 0.00, 0.252, -0.78), 0.0],
	]
	var yaw_b := Basis(Vector3.UP, gc.floater.base_yaw_rad)
	for sp in nine_specs:
		var packed: PackedScene = gc.drop_controller.get_critter_scene(String(sp[0]))
		var c: Critter = packed.instantiate() as Critter
		gc.critters_container.add_child(c)
		c.global_position = gc.floater.base_position + yaw_b * (sp[1] as Vector3)
		c.global_rotation = Vector3(0.0, gc.floater.base_yaw_rad + deg_to_rad(float(sp[2])), 0.0)
		c.enter_stacked_direct()
		gc.active_critters.append(c)
	gc.current_dock_idx = 2
	gc._begin_sailing()

	sim_t = 0.0
	while sim_t < 26.0 and gc.state == GameController.GameState.SAILING:
		# Good player actively counter-leans against raft roll & roll velocity
		var counter: float = clampf(-(gc.floater.roll_deg * 0.45 + gc.floater.roll_vel_deg * 0.09), -1.0, 1.0)
		gc._mouse_lean = counter
		await tree.physics_frame
		sim_t += gc.raft.get_physics_process_delta_time()

	var t3b_alive: int = gc._count_on_raft()
	Engine.time_scale = 1.0
	if t3a_lost >= 1 and t3b_alive == 9:
		print("PASS T3: rapids no-lean dropped %d/12 (real challenge); 9-critter tower with good lean survived 9/9!" % t3a_lost)
	else:
		print("FAIL T3: no_lean_lost=%d (need >=1) good_lean_survived=%d/9 (need 9)" % [t3a_lost, t3b_alive])
