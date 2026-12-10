class_name RiverObstacle
extends Node3D
## Dodgeable river obstacle (drifting log, river boulder, or swimming river animal).
## Individually placed and editable in RiverWorld/Obstacles.

enum ObstacleKind {
	ROCK,
	LOG,
	SWIMMER,
}

@export var kind: ObstacleKind = ObstacleKind.ROCK
@export var hit_radius: float = 1.25
@export var bump_roll_deg: float = 28.0
@export var bob_amplitude: float = 0.08
@export var bob_speed: float = 2.0
@export var patrol_amplitude: float = 0.0
@export var patrol_speed: float = 0.8
@export var patrol_axis: Vector3 = Vector3.RIGHT

var _base_pos: Vector3 = Vector3.ZERO
var _phase: float = 0.0
var _cooldown: float = 0.0
var _visual: Node3D = null


func _ready() -> void:
	_base_pos = position
	_phase = fmod(absf(position.x * 1.7 + position.z * 0.9), TAU)
	_visual = get_node_or_null("Visual") as Node3D
	# Start swim animation on swimming animal obstacles if present
	var anim: AnimationPlayer = _find_anim_player(self)
	if anim != null:
		var clips: PackedStringArray = anim.get_animation_list()
		if not clips.is_empty():
			var clip_name: String = clips[0]
			var a: Animation = anim.get_animation(clip_name)
			if a != null:
				a.loop_mode = Animation.LOOP_LINEAR
			anim.play(clip_name)


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var res: AnimationPlayer = _find_anim_player(ch)
		if res != null:
			return res
	return null


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
	_phase += delta
	var bob_y: float = sin(_phase * bob_speed) * bob_amplitude
	var offset: Vector3 = Vector3(0.0, bob_y, 0.0)
	if patrol_amplitude > 0.01:
		var s: float = sin(_phase * patrol_speed)
		offset += patrol_axis.normalized() * (s * patrol_amplitude)
		if _visual != null:
			var vel_dir: float = cos(_phase * patrol_speed)
			var target_yaw: float = atan2(patrol_axis.x * vel_dir, patrol_axis.z * vel_dir)
			_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, minf(1.0, delta * 5.0))
	position = _base_pos + offset
	if kind == ObstacleKind.LOG and _visual != null:
		_visual.rotation.z = sin(_phase * 1.4) * 0.08


func can_hit() -> bool:
	return _cooldown <= 0.0


func trigger_hit_feedback() -> void:
	_cooldown = 1.6
	if _visual != null:
		var base_sc: Vector3 = _visual.scale
		_visual.scale = base_sc * Vector3(1.16, 0.84, 1.16)
		var tw: Tween = create_tween()
		tw.tween_property(_visual, "scale", base_sc, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
