class_name RiverProgressBar
extends Control
## Custom-drawn cozy river progress bar (Concept 1 & 3, top-right, 660x90).
## Shows animated wavy turquoise water fill, 4 dock ticks, sliding mini raft icon, and checkered flag.

@export var raft_icon: Texture2D = preload("res://assets/ui/icons/raft_mini.png")
@export var flag_icon: Texture2D = preload("res://assets/ui/icons/flag_checkered.png")

var progress: float = 0.0
var _wave_time: float = 0.0
var _sb_shadow: StyleBoxFlat = null
var _sb_border: StyleBoxFlat = null
var _sb_fill: StyleBoxFlat = null
var _sb_track: StyleBoxFlat = null


func _ready() -> void:
	_sb_shadow = StyleBoxFlat.new()
	_sb_shadow.bg_color = Color(0.15, 0.12, 0.08, 0.22)
	_sb_border = StyleBoxFlat.new()
	_sb_border.bg_color = Color("#D6C19D")
	_sb_fill = StyleBoxFlat.new()
	_sb_fill.bg_color = Color("#FFF7E6")
	_sb_track = StyleBoxFlat.new()
	_sb_track.bg_color = Color("#DCEFF5")


func set_progress(p: float) -> void:
	progress = clampf(p, 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_wave_time += delta * 4.0
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var pad_x: float = 22.0
	var pad_y: float = 18.0
	var track_w: float = w - pad_x * 2.0 - 52.0
	var track_h: float = h - pad_y * 2.0
	var track_rect := Rect2(pad_x, pad_y, track_w, track_h)

	# Outer cream capsule shadow + border + fill (zero per-frame allocations)
	_draw_pill(_sb_shadow, Rect2(0.0, 5.0, w, h - 4.0), h * 0.48)
	_draw_pill(_sb_border, Rect2(0.0, 0.0, w, h - 4.0), h * 0.48)
	_draw_pill(_sb_fill, Rect2(4.0, 4.0, w - 8.0, h - 12.0), (h - 8.0) * 0.48)

	# Recessed empty river track
	_draw_pill(_sb_track, track_rect, track_h * 0.46)

	# Filled animated wavy blue water up to progress
	var fill_w: float = maxf(24.0, track_w * progress)
	var pts := PackedVector2Array()
	var steps: int = 24
	var x0: float = track_rect.position.x + 4.0
	var x1: float = track_rect.position.x + fill_w
	var y_top: float = track_rect.position.y + 8.0
	var y_bot: float = track_rect.end.y - 4.0
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: float = lerpf(x0, x1, t)
		var wy: float = y_top + sin(px * 0.08 - _wave_time) * 3.5
		pts.append(Vector2(px, wy))
	pts.append(Vector2(x1, y_bot))
	pts.append(Vector2(x0, y_bot))
	draw_colored_polygon(pts, Color("#24A5EB"))

	# Dock tick marks (Docks 1, 2, 3, 4 at 0%, 24%, 51%, 75%)
	for frac in [0.0, 115.0 / 475.0, 240.0 / 475.0, 355.0 / 475.0]:
		var tx: float = track_rect.position.x + track_w * frac
		draw_circle(Vector2(tx, track_rect.end.y - 6.0), 5.0, Color("#B97E46"))

	# Mini raft icon riding at progress
	if raft_icon != null:
		var rx: float = clampf(track_rect.position.x + track_w * progress, track_rect.position.x + 26.0, track_rect.end.x - 16.0)
		var ry: float = track_rect.position.y + track_h * 0.44 + sin(_wave_time * 1.2) * 2.0
		draw_texture_rect(raft_icon, Rect2(rx - 30.0, ry - 30.0, 60.0, 60.0), false)

	# Checkered finish flag on right end
	if flag_icon != null:
		draw_texture_rect(flag_icon, Rect2(w - 76.0, 8.0, 64.0, 68.0), false)


func _draw_pill(sb: StyleBoxFlat, rect: Rect2, radius: float) -> void:
	if sb == null:
		return
	var r: int = int(radius)
	if sb.corner_radius_top_left != r:
		sb.set_corner_radius_all(r)
	draw_style_box(sb, rect)
