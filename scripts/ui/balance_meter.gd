class_name BalanceMeter
extends Control
## Custom-drawn cozy semicircular balance dial (Concept 1 & 2, bottom-left, 320x180).
## Maps +/-12 degrees of raft roll onto Red / Yellow / Green / Yellow / Red arc segments.

@export var max_angle_deg: float = 12.0

var roll_deg: float = 0.0
var _display_roll: float = 0.0


func set_roll_deg(deg: float) -> void:
	roll_deg = clampf(deg, -max_angle_deg, max_angle_deg)


func _process(delta: float) -> void:
	var prev: float = _display_roll
	_display_roll = lerpf(_display_roll, roll_deg, 1.0 - exp(-14.0 * delta))
	if absf(_display_roll - prev) > 0.01:
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.5
	var cy: float = h * 0.84
	var outer_r: float = minf(w * 0.48, h * 0.80)
	var arc_r: float = outer_r * 0.78
	var arc_w: float = outer_r * 0.28

	# Soft drop shadow under cream semicircle
	_draw_filled_semi(Vector2(cx, cy + 7.0), outer_r + 3.0, Color(0.18, 0.14, 0.10, 0.24))
	# Cream outer housing + warm brown outline
	_draw_filled_semi(Vector2(cx, cy), outer_r + 2.0, Color("#D8C3A0"))
	_draw_filled_semi(Vector2(cx, cy), outer_r - 3.0, Color("#FFF7E6"))

	# Five colored zones across PI..2*PI (left = -12 deg, top = 0 deg, right = +12 deg)
	# Angles: PI = -12 deg, 1.5*PI = 0 deg, 2*PI = +12 deg
	# Zones: Red (-12..-8), Yellow (-8..-4), Green (-4..+4), Yellow (+4..+8), Red (+8..+12)
	var zones := [
		[0.0,        1.0 / 6.0, Color("#F0654A")], # Left red
		[1.0 / 6.0,  2.0 / 6.0, Color("#FFCB42")], # Left yellow
		[2.0 / 6.0,  4.0 / 6.0, Color("#56D658")], # Center green
		[4.0 / 6.0,  5.0 / 6.0, Color("#FFCB42")], # Right yellow
		[5.0 / 6.0,  1.0,       Color("#F0654A")], # Right red
	]
	for z in zones:
		var a0: float = PI + float(z[0]) * PI
		var a1: float = PI + float(z[1]) * PI
		draw_arc(Vector2(cx, cy), arc_r, a0, a1, 20, z[2] as Color, arc_w, true)

	# Subtle divider lines between zones
	for frac in [1.0 / 6.0, 2.0 / 6.0, 4.0 / 6.0, 5.0 / 6.0]:
		var ang: float = PI + frac * PI
		var p_in := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (arc_r - arc_w * 0.5)
		var p_out := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (arc_r + arc_w * 0.5)
		draw_line(p_in, p_out, Color("#FFF7E6"), 3.0, true)

	# Brown tapered pointer needle
	var norm: float = clampf(_display_roll / max_angle_deg, -1.0, 1.0)
	var needle_ang: float = PI * 1.5 + norm * (PI * 0.47)
	var dir := Vector2(cos(needle_ang), sin(needle_ang))
	var perp := Vector2(-dir.y, dir.x)
	var tip := Vector2(cx, cy) + dir * (arc_r + arc_w * 0.25)
	var base_l := Vector2(cx, cy) + perp * 9.0
	var base_r := Vector2(cx, cy) - perp * 9.0
	draw_colored_polygon(PackedVector2Array([base_l, tip, base_r]), Color("#6A4329"))

	# Center pivot dot
	draw_circle(Vector2(cx, cy), 17.0, Color("#5A361E"))
	draw_circle(Vector2(cx, cy), 11.0, Color("#8A5B3A"))


func _draw_filled_semi(center: Vector2, radius: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var segs: int = 36
	for i in range(segs + 1):
		var a: float = PI + (float(i) / float(segs)) * PI
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius))
	pts.append(center + Vector2(radius, 18.0))
	pts.append(center + Vector2(-radius, 18.0))
	draw_colored_polygon(pts, col)
