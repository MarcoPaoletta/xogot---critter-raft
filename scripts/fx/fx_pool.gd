class_name FxPool
extends Node3D
## Zero-allocation pool for landing dust, water splashes, and cartoon wiggle marks.
## Keeps live particle emitters strictly within the OBS performance budget (<= 6 emitters).

@export var dust_scene: PackedScene = preload("res://scenes/fx/dust.tscn")
@export var splash_scene: PackedScene = preload("res://scenes/fx/splash.tscn")
@export var wiggle_scene: PackedScene = preload("res://scenes/fx/wiggle_marks.tscn")

var _dust_pool: Array[Node3D] = []
var _dust_idx: int = 0
var _splash_pool: Array[Node3D] = []
var _splash_idx: int = 0
var _wiggle_pool: Array[Node3D] = []


func _ready() -> void:
	for i in range(4):
		if dust_scene != null:
			var d: Node3D = dust_scene.instantiate() as Node3D
			d.name = "Dust_%d" % i
			add_child(d)
			_dust_pool.append(d)
	for i in range(3):
		if splash_scene != null:
			var s: Node3D = splash_scene.instantiate() as Node3D
			s.name = "Splash_%d" % i
			add_child(s)
			_splash_pool.append(s)
	for i in range(8):
		if wiggle_scene != null:
			var w: Node3D = wiggle_scene.instantiate() as Node3D
			w.name = "Wiggle_%d" % i
			w.visible = false
			add_child(w)
			_wiggle_pool.append(w)


func warm_up() -> void:
	for d in _dust_pool:
		var gp: GPUParticles3D = d.get_node_or_null("Particles") as GPUParticles3D
		if gp != null:
			gp.emitting = true
	for s in _splash_pool:
		var gp: GPUParticles3D = s.get_node_or_null("Particles") as GPUParticles3D
		if gp != null:
			gp.emitting = true


func spawn_dust(world_pos: Vector3) -> void:
	if _dust_pool.is_empty():
		return
	var d: Node3D = _dust_pool[_dust_idx]
	_dust_idx = (_dust_idx + 1) % _dust_pool.size()
	d.global_position = world_pos
	var gp: GPUParticles3D = d.get_node_or_null("Particles") as GPUParticles3D
	if gp != null:
		gp.restart()
		gp.emitting = true


func spawn_splash(world_pos: Vector3) -> void:
	if _splash_pool.is_empty():
		return
	var s: Node3D = _splash_pool[_splash_idx]
	_splash_idx = (_splash_idx + 1) % _splash_pool.size()
	s.global_position = Vector3(world_pos.x, 0.04, world_pos.z)
	var gp: GPUParticles3D = s.get_node_or_null("Particles") as GPUParticles3D
	if gp != null:
		gp.restart()
		gp.emitting = true
	var ring: MeshInstance3D = s.get_node_or_null("RippleRing") as MeshInstance3D
	if ring != null:
		ring.visible = true
		ring.scale = Vector3(0.35, 1.0, 0.35)
		ring.transparency = 0.1
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(2.5, 1.0, 2.5), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring, "transparency", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void: ring.visible = false)


func update_wiggle_marks(critters: Array[Critter], show_marks: bool) -> void:
	var idx: int = 0
	if show_marks:
		for c in critters:
			if idx >= _wiggle_pool.size():
				break
			if is_instance_valid(c) and c.state == Critter.State.STACKED:
				var w: Node3D = _wiggle_pool[idx]
				w.visible = true
				w.global_position = c.global_position + Vector3(0.0, c.collider_height * 0.55, 0.0)
				w.scale = Vector3.ONE * clampf(c.footprint_radius * 2.5, 0.8, 1.6)
				idx += 1
	while idx < _wiggle_pool.size():
		_wiggle_pool[idx].visible = false
		idx += 1
