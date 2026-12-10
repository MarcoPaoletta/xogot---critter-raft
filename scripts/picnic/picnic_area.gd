class_name PicnicArea
extends Node3D
## Controls the sunset Picnic Meadow finale:
## Three pre-authored feast tiers (Small 0-4, Medium 5-8, Big 9-12),
## critter hop-off sequence in 0.5 s arcs onto blankets, lantern glow-up, confetti, and end panel.

signal sequence_finished(stars: int, arriving_count: int, tier_name: String)

var tier_small: Node3D = null
var tier_medium: Node3D = null
var tier_big: Node3D = null
var blanket_slots: Array[Marker3D] = []
var lantern_lights: Array[Node3D] = []
var confetti_fx: GPUParticles3D = null
var cam_marker: Marker3D = null
var look_marker: Marker3D = null

var last_tier_name: String = "small"
var _seq_id: int = 0


func _ready() -> void:
	tier_small = get_node_or_null("TierSmall") as Node3D
	tier_medium = get_node_or_null("TierMedium") as Node3D
	tier_big = get_node_or_null("TierBig") as Node3D
	cam_marker = get_node_or_null("PicnicCamPos") as Marker3D
	look_marker = get_node_or_null("PicnicLookPos") as Marker3D
	var conf: Node = get_node_or_null("Confetti/Particles")
	if conf is GPUParticles3D:
		confetti_fx = conf as GPUParticles3D

	var slots_root: Node = get_node_or_null("BlanketSlots")
	if slots_root != null:
		for ch in slots_root.get_children():
			if ch is Marker3D:
				blanket_slots.append(ch as Marker3D)

	var lanterns_root: Node = get_node_or_null("Lanterns")
	if lanterns_root != null:
		for ch in lanterns_root.get_children():
			if ch is Node3D:
				lantern_lights.append(ch as Node3D)

	# In editor all three tiers remain visible so Marco can inspect/edit every prop (GDD Section 11).
	# At runtime we show Small initially until arrival sets the exact tier.
	if not Engine.is_editor_hint():
		_set_tier_visibility(0)


func reset_picnic() -> void:
	_seq_id += 1
	if confetti_fx != null:
		confetti_fx.emitting = false
	_set_lanterns_lit(false)
	_set_tier_visibility(0)


func _set_tier_visibility(arriving_count: int) -> void:
	var show_med: bool = arriving_count >= 5
	var show_big: bool = arriving_count >= 9
	if tier_small != null: tier_small.visible = true
	if tier_medium != null: tier_medium.visible = show_med
	if tier_big != null: tier_big.visible = show_big
	if show_big:
		last_tier_name = "big"
	elif show_med:
		last_tier_name = "medium"
	else:
		last_tier_name = "small"


func _set_lanterns_lit(lit: bool) -> void:
	for ln in lantern_lights:
		var glow: Node3D = ln.get_node_or_null("GlowOrb") as Node3D
		if glow != null:
			glow.visible = lit


func start_picnic_sequence(
	arriving_critters: Array[Critter],
	swimmers: Array[Critter],
	arriving_count: int,
	tower_height: float,
	score: int,
	stars: int,
	camera_rig: CameraRig,
	end_panel: Node,
	audio_ctrl: Node
) -> void:
	_seq_id += 1
	var my_seq: int = _seq_id
	_set_tier_visibility(arriving_count)

	# Dolly camera to Concept 3 side view of the clearing (3 s smooth dolly)
	if camera_rig != null and cam_marker != null and look_marker != null:
		camera_rig.picnic_cam_pos = cam_marker.global_position
		camera_rig.picnic_look_pos = look_marker.global_position
		camera_rig.set_mode(CameraRig.Mode.PICNIC)

	# Sort arriving critters TOP to BOTTOM so they hop off the top of the tower one by one!
	var hop_list: Array[Critter] = []
	for c in arriving_critters:
		if is_instance_valid(c):
			hop_list.append(c)
	hop_list.sort_custom(func(a: Critter, b: Critter) -> bool: return a.global_position.y > b.global_position.y)
	# Swimmers also paddle ashore and join the feast (they do not count for stars)
	for sw in swimmers:
		if is_instance_valid(sw) and not hop_list.has(sw):
			hop_list.append(sw)

	# Hop critters onto blanket slots (0.5 s arc each, 0.25 s apart)
	var slot_idx: int = 0
	for c in hop_list:
		if my_seq != _seq_id:
			return
		var target_pos: Vector3 = _get_blanket_slot_pos(slot_idx)
		var target_yaw: float = _get_blanket_slot_yaw(slot_idx)
		slot_idx += 1
		if is_instance_valid(c):
			c.hop_to(target_pos, target_yaw, 0.50, 1.35, func() -> void:
				if is_instance_valid(c):
					c.enter_picnic_state()
					if audio_ctrl != null and audio_ctrl.has_method("play_squeak"):
						audio_ctrl.call("play_squeak", c.squeak_pitch_base)
			)
		await get_tree().create_timer(0.25).timeout

	if my_seq != _seq_id:
		return

	# Light lanterns one by one + confetti on Big tier!
	for ln in lantern_lights:
		if my_seq != _seq_id:
			return
		var glow: Node3D = ln.get_node_or_null("GlowOrb") as Node3D
		if glow != null:
			glow.visible = true
			glow.scale = Vector3(0.2, 0.2, 0.2)
			var tw: Tween = create_tween()
			tw.tween_property(glow, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.12).timeout

	if arriving_count >= 9 and confetti_fx != null:
		confetti_fx.emitting = true
		if audio_ctrl != null and audio_ctrl.has_method("play_sfx"):
			audio_ctrl.call("play_sfx", "confetti")

	await get_tree().create_timer(0.45).timeout
	if my_seq != _seq_id:
		return

	if end_panel != null and end_panel.has_method("show_results"):
		end_panel.call("show_results", stars, arriving_count, tower_height, score)
	sequence_finished.emit(stars, arriving_count, last_tier_name)


func _get_blanket_slot_pos(idx: int) -> Vector3:
	if idx < blanket_slots.size():
		return blanket_slots[idx].global_position
	var row: int = idx >> 2
	var col: int = idx % 4
	return global_position + Vector3(3.5 + float(col) * 1.15, 0.90, -2.0 + float(row) * 1.25)


func _get_blanket_slot_yaw(idx: int) -> float:
	if idx < blanket_slots.size():
		return blanket_slots[idx].global_rotation.y
	return deg_to_rad(-110.0)
