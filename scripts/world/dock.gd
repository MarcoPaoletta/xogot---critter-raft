class_name RiverDock
extends Node3D
## Reusable wooden dock placed on the right bank at each section.
## Holds queue slot markers, moor point, and an animated bell/rope visual.

@export var dock_index: int = 1
@export var dock_name: String = "Sunny Meadow Dock"
@export var river_distance: float = 0.0
@export var queue_critter_ids: Array[String] = ["hippo", "corgi", "goat", "duck"]

var _bell_node: Node3D = null
var _rope_node: Node3D = null


func _ready() -> void:
	_bell_node = get_node_or_null("BellPost/Bell") as Node3D
	_rope_node = get_node_or_null("MoorRope") as Node3D


func get_slot_world_transform(slot_index: int) -> Transform3D:
	var slots: Node3D = get_node_or_null("QueueSlots") as Node3D
	if slots != null and slots.get_child_count() > 0:
		var idx: int = clampi(slot_index, 0, slots.get_child_count() - 1)
		var m: Node3D = slots.get_child(idx) as Node3D
		if m != null:
			var extra_offset: Vector3 = Vector3.ZERO
			if slot_index >= slots.get_child_count():
				extra_offset = Vector3(0.0, 0.0, float(slot_index - slots.get_child_count() + 1) * 0.85)
			return m.global_transform.translated_local(extra_offset)
	return global_transform.translated_local(Vector3(-0.6, 0.65, float(slot_index) * 0.9 - 1.35))


func ring_bell() -> void:
	if _bell_node == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_bell_node, "rotation_degrees:z", 22.0, 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bell_node, "rotation_degrees:z", -18.0, 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bell_node, "rotation_degrees:z", 10.0, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bell_node, "rotation_degrees:z", 0.0, 0.18).set_trans(Tween.TRANS_SINE)


func set_moored_rope(attached: bool) -> void:
	if _rope_node != null:
		_rope_node.visible = attached
