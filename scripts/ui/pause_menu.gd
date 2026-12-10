class_name PauseMenu
extends Control
## Cozy cream pause & settings card: Resume, Restart, Music/SFX volume sliders, Mute, Title.

signal resume_pressed()
signal restart_pressed()
signal title_pressed()

var music_slider: HSlider = null
var sfx_slider: HSlider = null
var mute_btn: CheckButton = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var res_b: BaseButton = get_node_or_null("Card/VBox/ResumeBtn") as BaseButton
	if res_b != null:
		res_b.pressed.connect(func() -> void: resume_pressed.emit())
	var rst_b: BaseButton = get_node_or_null("Card/VBox/RestartBtn") as BaseButton
	if rst_b != null:
		rst_b.pressed.connect(func() -> void: restart_pressed.emit())
	var ttl_b: BaseButton = get_node_or_null("Card/VBox/TitleBtn") as BaseButton
	if ttl_b != null:
		ttl_b.pressed.connect(func() -> void: title_pressed.emit())

	music_slider = get_node_or_null("Card/VBox/MusicRow/MusicSlider") as HSlider
	sfx_slider = get_node_or_null("Card/VBox/SfxRow/SfxSlider") as HSlider
	mute_btn = get_node_or_null("Card/VBox/MuteToggle") as CheckButton

	if music_slider != null:
		music_slider.value_changed.connect(_on_music_changed)
	if sfx_slider != null:
		sfx_slider.value_changed.connect(_on_sfx_changed)
	if mute_btn != null:
		mute_btn.toggled.connect(_on_mute_toggled)


func refresh_sliders() -> void:
	var ac: Node = get_tree().current_scene.get_node_or_null("AudioController") if get_tree().current_scene != null else null
	if ac != null:
		if music_slider != null and ac.get("music_volume") != null:
			music_slider.set_value_no_signal(float(ac.get("music_volume")))
		if sfx_slider != null and ac.get("sfx_volume") != null:
			sfx_slider.set_value_no_signal(float(ac.get("sfx_volume")))
		if mute_btn != null and ac.get("is_muted") != null:
			mute_btn.set_pressed_no_signal(bool(ac.get("is_muted")))


func _on_music_changed(val: float) -> void:
	var ac: Node = get_tree().current_scene.get_node_or_null("AudioController") if get_tree().current_scene != null else null
	if ac != null and ac.has_method("set_music_volume"):
		ac.call("set_music_volume", val)


func _on_sfx_changed(val: float) -> void:
	var ac: Node = get_tree().current_scene.get_node_or_null("AudioController") if get_tree().current_scene != null else null
	if ac != null and ac.has_method("set_sfx_volume"):
		ac.call("set_sfx_volume", val)


func _on_mute_toggled(toggled: bool) -> void:
	var ac: Node = get_tree().current_scene.get_node_or_null("AudioController") if get_tree().current_scene != null else null
	if ac != null and ac.has_method("set_muted"):
		ac.call("set_muted", toggled)
