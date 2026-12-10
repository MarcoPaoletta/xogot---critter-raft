class_name RiverWorld
extends Node3D
## Manages the 475 m RiverPath, four RiverSection nodes, four RiverDocks,
## lighting/fog/water crossfading (4 s), and telegraphed rapid hits / swells.

const LIGHT_CROSSFADE_S := 4.0

var river_path: Path3D = null
var path_follow: PathFollow3D = null
var sun: DirectionalLight3D = null
var world_env: WorldEnvironment = null
var water_mesh: MeshInstance3D = null
var water_mat: ShaderMaterial = null

var sections: Array[RiverSection] = []
var docks: Array[RiverDock] = []
var obstacles: Array[RiverObstacle] = []
var stop_activities: Dictionary = {}
var active_section_idx: int = 1

var _crossfade_t: float = 1.0
var _from_sun_rot: Vector3 = Vector3(-48, 32, 0)
var _from_sun_col: Color = Color.WHITE
var _from_sun_energy: float = 1.35
var _from_sky_top: Color = Color("#4CA8F5")
var _from_sky_hor: Color = Color("#B8E6FF")
var _from_amb_col: Color = Color("#8FD4FF")
var _from_amb_energy: float = 0.95
var _from_fog_col: Color = Color("#B6E2F5")
var _from_fog_begin: float = 65.0
var _from_fog_end: float = 175.0
var _from_shallow: Color = Color("#5FD6D2")
var _from_deep: Color = Color("#2AA8B8")
var _from_flow: float = 0.55
var _from_foam: float = 0.28

var _target_section: RiverSection = null
var _sky_mat: ProceduralSkyMaterial = null
var _env: Environment = null

var _swell_wave_mesh: MeshInstance3D = null
var _rapid_patch_mesh: MeshInstance3D = null


func _ready() -> void:
	river_path = get_node_or_null("RiverPath") as Path3D
	if river_path != null:
		path_follow = river_path.get_node_or_null("RaftPathFollow") as PathFollow3D
	sun = get_node_or_null("Sun") as DirectionalLight3D
	world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		_env = world_env.environment.duplicate() as Environment
		if OS.has_feature("web"):
			# WebGL2 (gl_compatibility) Safari/Chrome safety: avoid extra post-process FBO blit black screens
			_env.adjustment_enabled = false
			_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		world_env.environment = _env
		if _env.sky != null and _env.sky.sky_material is ProceduralSkyMaterial:
			_sky_mat = (_env.sky.sky_material as ProceduralSkyMaterial).duplicate() as ProceduralSkyMaterial
			_env.sky.sky_material = _sky_mat
	water_mesh = get_node_or_null("WaterMesh") as MeshInstance3D
	if water_mesh != null and water_mesh.material_override is ShaderMaterial:
		water_mat = (water_mesh.material_override as ShaderMaterial).duplicate() as ShaderMaterial
		water_mesh.material_override = water_mat

	_swell_wave_mesh = get_node_or_null("SwellTelegraph") as MeshInstance3D
	if _swell_wave_mesh != null:
		_swell_wave_mesh.visible = false
	_rapid_patch_mesh = get_node_or_null("RapidTelegraph") as MeshInstance3D
	if _rapid_patch_mesh != null:
		_rapid_patch_mesh.visible = false

	sections.clear()
	var sec_root: Node = get_node_or_null("Sections")
	if sec_root != null:
		for ch in sec_root.get_children():
			if ch is RiverSection:
				sections.append(ch as RiverSection)
	sections.sort_custom(func(a: RiverSection, b: RiverSection) -> bool: return a.section_index < b.section_index)

	docks.clear()
	var dock_root: Node = get_node_or_null("Docks")
	if dock_root != null:
		for ch in dock_root.get_children():
			if ch is RiverDock:
				docks.append(ch as RiverDock)
	docks.sort_custom(func(a: RiverDock, b: RiverDock) -> bool: return a.dock_index < b.dock_index)

	obstacles.clear()
	var obs_root: Node = get_node_or_null("Obstacles")
	if obs_root != null:
		for ch in obs_root.get_children():
			if ch is RiverObstacle:
				obstacles.append(ch as RiverObstacle)

	stop_activities.clear()
	var act_root: Node = get_node_or_null("StopActivities")
	if act_root != null:
		for ch in act_root.get_children():
			if ch is StopActivity:
				var sa := ch as StopActivity
				stop_activities[sa.dock_index] = sa

	if not sections.is_empty():
		apply_section_immediate(sections[0])


func _update_section_particles(active_idx: int) -> void:
	var map := {
		1: "Dressing/SectionMeadow/Butterflies",
		2: "Dressing/SectionPineBend/PineNeedles",
		3: "Dressing/SectionRapids/RapidsMist",
		4: "Dressing/SectionGoldenHour/Fireflies",
	}
	for k in map.keys():
		var gp: GPUParticles3D = get_node_or_null(String(map[k])) as GPUParticles3D
		if gp != null:
			gp.emitting = (int(k) == active_idx)


func get_total_length() -> float:
	if river_path != null and river_path.curve != null:
		return river_path.curve.get_baked_length()
	return 475.0


func sample_path(distance_m: float) -> Dictionary:
	if river_path == null or river_path.curve == null:
		return {"position": Vector3.ZERO, "yaw": 0.0, "forward": Vector3.FORWARD}
	var curve: Curve3D = river_path.curve
	var max_len: float = curve.get_baked_length()
	var d: float = clampf(distance_m, 0.0, max_len)
	var p0: Vector3 = river_path.to_global(curve.sample_baked(d))
	var d_ahead: float = minf(d + 1.2, max_len)
	var d_behind: float = maxf(d - 1.2, 0.0)
	var fwd: Vector3 = (river_path.to_global(curve.sample_baked(d_ahead)) - river_path.to_global(curve.sample_baked(d_behind)))
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.FORWARD
	else:
		fwd = fwd.normalized()
	# Raft forward is local -Z -> yaw where -Z aligns with fwd
	var yaw: float = atan2(-fwd.x, -fwd.z)
	var right: Vector3 = Vector3(-fwd.z, 0.0, fwd.x).normalized()
	return {"position": Vector3(p0.x, 0.0, p0.z), "yaw": yaw, "forward": fwd, "right": right}


func get_stop_activity(dock_index_one_based: int) -> StopActivity:
	return stop_activities.get(dock_index_one_based, null) as StopActivity


func reset_all_activities() -> void:
	for k in stop_activities.keys():
		var sa: StopActivity = stop_activities[k] as StopActivity
		if sa != null:
			sa.reset_activity()


func get_section_at_distance(distance_m: float) -> RiverSection:
	for s in sections:
		if distance_m >= s.start_distance and distance_m < s.end_distance:
			return s
	return sections[-1] if not sections.is_empty() else null


func get_dock(index_zero_based: int) -> RiverDock:
	if index_zero_based >= 0 and index_zero_based < docks.size():
		return docks[index_zero_based]
	return null


func apply_section_immediate(sec: RiverSection) -> void:
	if sec == null:
		return
	active_section_idx = sec.section_index
	_target_section = sec
	_crossfade_t = 1.0
	_apply_blended_visuals(sec, 1.0)
	_update_section_particles(active_section_idx)


func transition_to_section(sec: RiverSection) -> void:
	if sec == null or sec == _target_section:
		return
	_snapshot_current_visuals()
	_target_section = sec
	active_section_idx = sec.section_index
	_crossfade_t = 0.0
	_update_section_particles(active_section_idx)


func show_rapid_telegraph(distance_m: float, duration: float = 1.2) -> void:
	if _rapid_patch_mesh == null:
		return
	var pose: Dictionary = sample_path(distance_m)
	_rapid_patch_mesh.global_position = (pose["position"] as Vector3) + Vector3(0.0, 0.08, 0.0)
	_rapid_patch_mesh.global_rotation = Vector3(0.0, float(pose["yaw"]), 0.0)
	_rapid_patch_mesh.visible = true
	_rapid_patch_mesh.scale = Vector3(0.6, 1.0, 0.6)
	var tw: Tween = create_tween()
	tw.tween_property(_rapid_patch_mesh, "scale", Vector3(1.35, 1.0, 1.35), duration * 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _rapid_patch_mesh.visible = false).set_delay(duration * 0.35)


func show_swell_telegraph(distance_m: float, duration: float = 2.0) -> void:
	if _swell_wave_mesh == null:
		return
	var pose: Dictionary = sample_path(distance_m)
	_swell_wave_mesh.global_position = (pose["position"] as Vector3) + Vector3(0.0, 0.14, 0.0)
	_swell_wave_mesh.global_rotation = Vector3(0.0, float(pose["yaw"]), 0.0)
	_swell_wave_mesh.visible = true
	var end_pose: Dictionary = sample_path(maxf(0.0, distance_m - 6.0))
	var tw: Tween = create_tween()
	tw.tween_property(_swell_wave_mesh, "global_position", (end_pose["position"] as Vector3) + Vector3(0.0, 0.14, 0.0), duration).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _swell_wave_mesh.visible = false)


func _process(delta: float) -> void:
	if _target_section != null and _crossfade_t < 1.0:
		_crossfade_t = minf(1.0, _crossfade_t + delta / LIGHT_CROSSFADE_S)
		var smooth_t: float = _crossfade_t * _crossfade_t * (3.0 - 2.0 * _crossfade_t)
		_apply_blended_visuals(_target_section, smooth_t)


func _snapshot_current_visuals() -> void:
	if sun != null:
		_from_sun_rot = sun.rotation_degrees
		_from_sun_col = sun.light_color
		_from_sun_energy = sun.light_energy
	if _sky_mat != null:
		_from_sky_top = _sky_mat.sky_top_color
		_from_sky_hor = _sky_mat.sky_horizon_color
	if _env != null:
		_from_amb_col = _env.ambient_light_color
		_from_amb_energy = _env.ambient_light_energy
		_from_fog_col = _env.fog_light_color
		_from_fog_begin = _env.fog_depth_begin
		_from_fog_end = _env.fog_depth_end
	if water_mat != null:
		var sh: Variant = water_mat.get_shader_parameter("shallow_color")
		if sh is Color: _from_shallow = sh
		var dp: Variant = water_mat.get_shader_parameter("deep_color")
		if dp is Color: _from_deep = dp
		var fl: Variant = water_mat.get_shader_parameter("flow_speed")
		if fl is float: _from_flow = fl
		var fm: Variant = water_mat.get_shader_parameter("foam_amount")
		if fm is float: _from_foam = fm


func _apply_blended_visuals(sec: RiverSection, t: float) -> void:
	if sun != null:
		sun.rotation_degrees = _from_sun_rot.lerp(sec.sun_rotation_deg, t)
		sun.light_color = _from_sun_col.lerp(sec.sun_color, t)
		sun.light_energy = lerpf(_from_sun_energy, sec.sun_energy, t)
	if _sky_mat != null:
		_sky_mat.sky_top_color = _from_sky_top.lerp(sec.sky_top_color, t)
		_sky_mat.sky_horizon_color = _from_sky_hor.lerp(sec.sky_horizon_color, t)
		_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
	if _env != null:
		_env.ambient_light_color = _from_amb_col.lerp(sec.ambient_color, t)
		_env.ambient_light_energy = lerpf(_from_amb_energy, sec.ambient_energy, t)
		_env.fog_light_color = _from_fog_col.lerp(sec.fog_color, t)
		_env.fog_depth_begin = lerpf(_from_fog_begin, sec.fog_begin, t)
		_env.fog_depth_end = lerpf(_from_fog_end, sec.fog_end, t)
	if water_mat != null:
		water_mat.set_shader_parameter("shallow_color", _from_shallow.lerp(sec.water_shallow_color, t))
		water_mat.set_shader_parameter("deep_color", _from_deep.lerp(sec.water_deep_color, t))
		water_mat.set_shader_parameter("flow_speed", lerpf(_from_flow, sec.water_flow_speed, t))
		water_mat.set_shader_parameter("foam_amount", lerpf(_from_foam, sec.water_foam_amount, t))
