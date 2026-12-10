class_name StopActivity
extends Node3D
## Cozy riverside activity spot beside a dock (Stop 2 Campfire Glade, Stop 3 Hot Spring Spa, Stop 4 Lantern Garden).
## Receives 1-2 stacked critters in joyful parabolic hop arcs when the raft moors, then plays cheerful activity loops!

@export var dock_index: int = 2
@export var activity_name: String = "Campfire Glade"
@export var delivery_count: int = 2
@export var delivery_points_each: int = 50
@export var is_water_activity: bool = false

var slots: Array[Marker3D] = []
var _next_slot: int = 0


func _ready() -> void:
	slots.clear()
	var sroot: Node = get_node_or_null("Slots")
	if sroot != null:
		for ch in sroot.get_children():
			if ch is Marker3D:
				slots.append(ch as Marker3D)


func reset_activity() -> void:
	_next_slot = 0


func claim_slot_transform() -> Transform3D:
	if not slots.is_empty():
		var m: Marker3D = slots[_next_slot % slots.size()]
		_next_slot += 1
		return m.global_transform
	var off := Vector3(float(_next_slot) * 1.15 - 0.6, 0.0, 0.0)
	_next_slot += 1
	return Transform3D(global_basis, global_position + off)
