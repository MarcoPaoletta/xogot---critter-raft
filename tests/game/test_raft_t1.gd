extends RefCounted

## Acceptance test T1: 12 critters stacked centered on moored raft, no input, 120 sim seconds.
## Pass: no critter falls; top critter drifts < 0.03 m; resting angular speed < 0.05 rad/s after settling.

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	if root == null:
		print("FAIL T1: no current_scene")
		return

	var raft: AnimatableBody3D = root.get_node_or_null("Raft") as AnimatableBody3D
	var floater: RaftFloater = raft.get_node_or_null("RaftFloater") as RaftFloater if raft != null else null
	if raft == null or floater == null:
		print("FAIL T1: missing Raft or RaftFloater")
		return

	floater.moored = true
	floater.god_mode = false
	floater.wave_scale = 1.0

	# Exact CoM-balanced 12-critter tower with solid box-on-box central stack (CoM ~= (0.00, 0.00))
	var specs := [
		["hippo",     Vector3( 0.00, 0.252,  0.00), 0.0],
		["corgi",     Vector3( 0.00, 1.014,  0.00), 0.0],
		["red_panda", Vector3( 0.00, 1.656,  0.00), 0.0],
		["owl",       Vector3( 0.00, 2.278,  0.00), 0.0],
		["duck",      Vector3( 0.00, 2.790,  0.00), 0.0],
		["rhino",     Vector3( 0.00, 0.252, -0.88), 0.0],
		["bee",       Vector3( 0.00, 1.014, -0.88), 0.0],
		["whale",     Vector3( 0.00, 0.252,  0.81), 90.0],
		["boar",      Vector3(-0.92, 0.252,  0.00), 0.0],
		["rat",       Vector3(-0.92, 0.934,  0.00), 0.0],
		["goat",      Vector3( 0.78, 0.252,  0.00), 0.0],
		["seal",      Vector3( 0.78, 0.934,  0.00), 0.0],
	]

	var critters: Array[Critter] = []
	for s in specs:
		var packed: PackedScene = load("res://scenes/critters/critter_%s.tscn" % s[0])
		var c: Critter = packed.instantiate() as Critter
		root.add_child(c)
		c.global_position = s[1]
		c.global_rotation = Vector3(0.0, deg_to_rad(float(s[2])), 0.0)
		c.enter_stacked_direct()
		critters.append(c)

	var top_critter: Critter = critters[4] # duck at top of central stack

	# Run faster with time_scale = 4.0 and advance by sim_time (get_physics_process_delta_time())
	Engine.time_scale = 4.0

	# Settle phase: 5 sim seconds
	var settle_sim: float = 0.0
	while settle_sim < 5.0:
		_update_floater_load(raft, floater, critters)
		await tree.physics_frame
		settle_sim += raft.get_physics_process_delta_time()

	var top_start_local: Vector3 = raft.to_local(top_critter.global_position)
	var max_drift_local: float = 0.0
	var max_ang_speed: float = 0.0
	var worst_critter: String = ""
	var fell_count: int = 0

	var sim_time: float = 0.0
	var sample_accum: float = 0.0
	while sim_time < 120.0:
		_update_floater_load(raft, floater, critters)
		await tree.physics_frame
		var step_dt: float = raft.get_physics_process_delta_time()
		sim_time += step_dt
		sample_accum += step_dt
		if sample_accum >= 0.1:
			sample_accum = 0.0
			var cur_local: Vector3 = raft.to_local(top_critter.global_position)
			var drift: float = cur_local.distance_to(top_start_local)
			max_drift_local = maxf(max_drift_local, drift)
			for c in critters:
				if c.global_position.y < 0.02:
					fell_count += 1
				var av: float = c.angular_velocity.length()
				if av > max_ang_speed:
					max_ang_speed = av
					worst_critter = c.critter_id
			if fell_count > 0:
				break

	Engine.time_scale = 1.0
	var tower_h: float = top_critter.get_top_world_y() - raft.to_global(Vector3(0, 0.25, 0)).y
	print("INFO T1: sim=%.1fs tower_height=%.2fm fell=%d max_top_drift=%.4fm max_ang_speed=%.4frad/s (worst=%s)" % [sim_time, tower_h, fell_count, max_drift_local, max_ang_speed, worst_critter])
	if fell_count == 0 and max_drift_local < 0.03 and max_ang_speed < 0.05:
		print("PASS T1: 12-critter tower stood %.1fs moored (drift=%.4fm < 0.03m, ang=%.4f < 0.05 rad/s)" % [sim_time, max_drift_local, max_ang_speed])
	else:
		print("FAIL T1: fell=%d drift=%.4fm ang=%.4f rad/s (worst=%s)" % [fell_count, max_drift_local, max_ang_speed, worst_critter])


func _update_floater_load(raft: AnimatableBody3D, floater: RaftFloater, critters: Array[Critter]) -> void:
	var total_mass: float = 0.0
	var weighted_local := Vector3.ZERO
	for c in critters:
		total_mass += c.mass
		weighted_local += raft.to_local(c.global_position) * c.mass
	var com_local: Vector3 = weighted_local / maxf(total_mass, 0.001)
	floater.update_tower_load(total_mass, com_local)
