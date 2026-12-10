class_name FuguSwimmer
extends Node3D
## Decorative river life: pink Fugu paddling and hopping playfully along the shallows.

@export var swim_radius: float = 2.6
@export var swim_speed: float = 0.85
@export var hop_interval: float = 4.2
@export var hop_height: float = 0.55

var _anim_player: AnimationPlayer = null
var _anim_time: float = 0.0
var _angle: float = 0.0
var _hop_timer: float = 0.0
var _hop_elapsed: float = -1.0
var _origin: Vector3 = Vector3.ZERO
var _visual: Node3D = null


func _ready() -> void:
	_origin = position
	_angle = randf() * TAU
	_hop_timer = randf_range(1.0, hop_interval)
	_visual = get_node_or_null("Visual") as Node3D
	_find_anim(self)


func _find_anim(n: Node) -> void:
	for ch in n.get_children():
		if ch is AnimationPlayer and _anim_player == null:
			_anim_player = ch as AnimationPlayer
			_anim_player.stop()
			return
		_find_anim(ch)


func _process(delta: float) -> void:
	_angle += delta * swim_speed
	var nx: float = cos(_angle) * swim_radius
	var nz: float = sin(_angle) * swim_radius * 0.65
	var y_off: float = sin(_angle * 3.0) * 0.04
	if _hop_elapsed >= 0.0:
		_hop_elapsed += delta
		var t: float = _hop_elapsed / 0.65
		if t >= 1.0:
			_hop_elapsed = -1.0
			_hop_timer = hop_interval + randf_range(-0.8, 1.2)
		else:
			y_off += sin(t * PI) * hop_height
	else:
		_hop_timer -= delta
		if _hop_timer <= 0.0:
			_hop_elapsed = 0.0
	var next_pos := _origin + Vector3(nx, y_off, nz)
	var dir := next_pos - position
	dir.y = 0.0
	position = next_pos
	if dir.length_squared() > 0.00001:
		rotation.y = atan2(dir.x, dir.z)
	if _anim_player != null:
		var track: String = "Take 001"
		if not _anim_player.has_animation(track):
			var list: PackedStringArray = _anim_player.get_animation_list()
			if list.is_empty():
				return
			track = list[0]
		if _anim_player.assigned_animation != track:
			_anim_player.assigned_animation = track
		var start_t: float = 3.75
		var span: float = (119.0 - 90.0) / 24.0
		_anim_time = fmod(_anim_time + delta * 1.1, span)
		_anim_player.seek(start_t + _anim_time, true)
