extends RefCounted

## Acceptance tests T4 and T5 on a flat test floor.
## Run via: xo game eval --file tests/game/test_critters_t4_t5.gd --timeout 120

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	if root == null:
		print("FAIL setup: no current_scene")
		return

	var hippo_scene: PackedScene = load("res://scenes/critters/critter_hippo.tscn")
	var duck_scene: PackedScene = load("res://scenes/critters/critter_duck.tscn")
	var owl_scene: PackedScene = load("res://scenes/critters/critter_owl.tscn")
	var seal_scene: PackedScene = load("res://scenes/critters/critter_seal.tscn")

	# T4: drop a light critter from hold height (0.9 m) onto a heavy one, 20 times
	Engine.time_scale = 3.0
	var t4_pass_count: int = 0
	var t4_max_settle: float = 0.0
	var t4_failures: Array[String] = []

	var base_hippo: Critter = hippo_scene.instantiate() as Critter
	root.add_child(base_hippo)
	base_hippo.global_position = Vector3(0.0, 0.01, 0.0)
	base_hippo.enter_stacked_direct()
	for _i in range(25):
		await tree.physics_frame

	for trial in range(20):
		base_hippo.global_position = Vector3(0.0, 0.01, 0.0)
		base_hippo.global_rotation = Vector3.ZERO
		base_hippo.linear_velocity = Vector3.ZERO
		base_hippo.angular_velocity = Vector3.ZERO
		var light_packed: PackedScene = duck_scene if (trial % 2 == 0) else owl_scene
		var light: Critter = light_packed.instantiate() as Critter
		root.add_child(light)
		var drop_y: float = base_hippo.get_top_world_y() + 0.90
		light.global_position = Vector3(0.0, drop_y, 0.0)
		light.global_rotation = Vector3(0.0, float(trial) * 0.4, 0.0)
		light.release_drop()

		var landed_at: float = -1.0
		var settled_at: float = -1.0
		var elapsed: float = 0.0
		var dt: float = 1.0 / 120.0
		for _step in range(360): # 3.0 sim seconds
			await tree.physics_frame
			elapsed += dt
			if landed_at < 0.0 and light.has_landed_once:
				landed_at = elapsed
			if landed_at >= 0.0 and settled_at < 0.0:
				var sp: float = light.linear_velocity.length()
				var av: float = light.angular_velocity.length()
				if sp < 0.08 and av < 0.15 and light.global_position.y > base_hippo.global_position.y + 0.45:
					settled_at = elapsed - landed_at
					break

		var stayed_on: bool = light.global_position.y > base_hippo.global_position.y + 0.45 and Vector2(light.global_position.x, light.global_position.z).length() < 0.45
		if stayed_on and settled_at >= 0.0 and settled_at < 1.5:
			t4_pass_count += 1
			t4_max_settle = maxf(t4_max_settle, settled_at)
		else:
			t4_failures.append("trial %d: stayed=%s settle=%.2f pos=%s" % [trial, str(stayed_on), settled_at, str(light.global_position)])
		light.queue_free()
		await tree.physics_frame

	base_hippo.queue_free()
	await tree.physics_frame

	if t4_pass_count == 20:
		print("PASS T4: 20/20 light-on-heavy drops stayed on and settled (max settle %.2fs < 1.5s)" % t4_max_settle)
	else:
		print("FAIL T4: %d/20 passed; failures=%s" % [t4_pass_count, str(t4_failures)])

	# T5: Seal on level back stays; Seal on 8 deg tilted back slides off
	var level_back: StaticBody3D = root.get_node_or_null("LevelBack") as StaticBody3D
	var tilted_back: StaticBody3D = root.get_node_or_null("TiltedBack") as StaticBody3D
	if level_back == null or tilted_back == null:
		print("FAIL T5: missing LevelBack or TiltedBack test platforms")
		Engine.time_scale = 1.0
		return

	# Part A: Level back (0 deg)
	var seal_level: Critter = seal_scene.instantiate() as Critter
	root.add_child(seal_level)
	seal_level.global_position = level_back.global_position + Vector3(0.0, 0.45 + 0.25, 0.0)
	seal_level.global_rotation = Vector3.ZERO
	seal_level.release_drop()
	for _s in range(300): # 2.5 sim seconds
		await tree.physics_frame
	var level_offset: float = Vector2(seal_level.global_position.x - level_back.global_position.x, seal_level.global_position.z - level_back.global_position.z).length()
	var level_stayed: bool = seal_level.global_position.y > level_back.global_position.y + 0.30 and level_offset < 0.25

	# Part B: Tilted back (8 deg)
	var seal_tilted: Critter = seal_scene.instantiate() as Critter
	root.add_child(seal_tilted)
	seal_tilted.global_position = tilted_back.global_position + Vector3(0.0, 0.45 + 0.25, 0.0)
	seal_tilted.global_rotation = Vector3.ZERO
	seal_tilted.release_drop()
	for _s in range(360): # 3.0 sim seconds
		await tree.physics_frame
	var tilted_offset: float = Vector2(seal_tilted.global_position.x - tilted_back.global_position.x, seal_tilted.global_position.z - tilted_back.global_position.z).length()
	var tilted_slid_off: bool = tilted_offset > 0.50 or seal_tilted.global_position.y < tilted_back.global_position.y + 0.20

	Engine.time_scale = 1.0
	if level_stayed and tilted_slid_off:
		print("PASS T5: level stayed (drift=%.2fm, y=%.2f), 8-deg tilted slid off (drift=%.2fm, y=%.2f)" % [level_offset, seal_level.global_position.y, tilted_offset, seal_tilted.global_position.y])
	else:
		print("FAIL T5: level_stayed=%s (drift=%.2fm, y=%.2f) tilted_slid_off=%s (drift=%.2fm, y=%.2f)" % [str(level_stayed), level_offset, seal_level.global_position.y, str(tilted_slid_off), tilted_offset, seal_tilted.global_position.y])
