extends Node3D
## Build-time portrait capture utility (GDD Section 13 & 15).
## Renders each of the 12 critters once into a 256x256 PNG with transparent background
## in res://assets/ui/portraits/<id>.png so runtime HUD bubbles have zero 3D render cost.

const CRITTER_IDS := [
	"hippo", "rhino", "boar", "whale",
	"corgi", "red_panda", "goat", "seal",
	"owl", "duck", "rat", "bee",
]

var done: bool = false


func _ready() -> void:
	_capture_all()


func _capture_all() -> void:
	var vp: SubViewport = get_node("SubViewport") as SubViewport
	var holder: Node3D = vp.get_node("CritterHolder") as Node3D
	var cam: Camera3D = vp.get_node("Camera3D") as Camera3D
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await get_tree().process_frame

	for id in CRITTER_IDS:
		for ch in holder.get_children():
			ch.queue_free()
		await get_tree().process_frame
		var packed: PackedScene = load("res://scenes/critters/critter_%s.tscn" % id)
		var c: Critter = packed.instantiate() as Critter
		holder.add_child(c)
		c.enter_dock_state()
		c.position = Vector3(0.0, -c.collider_height * 0.48, 0.0)
		c.rotation_degrees = Vector3(0.0, 22.0, 0.0)
		var dist: float = clampf(maxf(c.collider_height, c.footprint_radius * 2.1) * 1.95, 1.25, 2.5)
		cam.position = Vector3(0.0, 0.18, dist)
		cam.look_at(Vector3(0.0, 0.02, 0.0), Vector3.UP)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		var out_path: String = ProjectSettings.globalize_path("res://assets/ui/portraits/%s.png" % id)
		img.save_png(out_path)
		print("PORTRAIT_SAVED ", id)

	done = true
	print("ALL_PORTRAITS_DONE")
