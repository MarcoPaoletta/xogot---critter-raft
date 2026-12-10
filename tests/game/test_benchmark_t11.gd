extends RefCounted

## Acceptance test T11: OBS Performance Benchmark (GDD Section 17).
## Runs god-mode 12-critter tower through Whitewater Rapids twice + Picnic sequence,
## writes user://benchmark.csv, and checks every metric against the OBS recording budget.

func _run() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene
	var gc: GameController = root.get_node_or_null("GameController") as GameController
	if gc == null:
		print("FAIL T11: missing GameController")
		return

	var res := {"done": false, "summary": {}}
	gc.benchmark_finished.connect(func(summary_data: Dictionary) -> void:
		res["summary"] = summary_data
		res["done"] = true
	, CONNECT_ONE_SHOT)

	gc.start_benchmark_run()
	var waited: float = 0.0
	while not res["done"] and waited < 60.0:
		await tree.process_frame
		waited += 1.0 / 60.0

	if not res["done"]:
		print("FAIL T11: benchmark timed out")
		return

	var s: Dictionary = res["summary"]
	var avg_ms: float = float(s.get("avg_ms", 99.0))
	var p95_ms: float = float(s.get("p95_ms", 99.0))
	var p99_ms: float = float(s.get("p99_ms", 99.0))
	var max_ms: float = float(s.get("max_ms", 99.0))
	var over_16: int = int(s.get("frames_over_16_7ms", 999))
	var max_dc: int = int(s.get("max_draw_calls", 9999))
	var max_tri: int = int(s.get("max_triangles", 9999999))
	var frames: int = int(s.get("frames", 0))

	print("BENCH_RESULT frames=%d avg_ms=%.3f p95_ms=%.3f p99_ms=%.3f max_ms=%.3f over_16_7=%d max_dc=%d max_tri=%d" % [
		frames, avg_ms, p95_ms, p99_ms, max_ms, over_16, max_dc, max_tri
	])
	var ok: bool = (avg_ms <= 6.0) and (p99_ms <= 10.0) and (over_16 == 0) and (max_dc <= 350) and (max_tri <= 250000)
	if ok:
		print("PASS T11: all OBS benchmark metrics within budget!")
	else:
		print("FAIL T11: budget check avg=%.2f(<=6) p99=%.2f(<=10) over16=%d(=0) dc=%d(<=350) tri=%d(<=250000)" % [avg_ms, p99_ms, over_16, max_dc, max_tri])
