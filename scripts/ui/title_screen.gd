class_name TitleScreen
extends Control
## Cozy animated title screen over live Dock 1 river:
## Bobbing "Critter Raft" letters, "Built by Gemini 4 Neon" subtitle,
## big emerald Play button (380x120), and Settings gear button.

signal play_pressed()
signal settings_pressed()

var _letters: Array[Control] = []
var _base_ys: Array[float] = []
var _time: float = 0.0


func _ready() -> void:
	var row: Node = get_node_or_null("CenterVBox/LogoRow")
	if row != null:
		for ch in row.get_children():
			if ch is Control:
				_letters.append(ch as Control)
				_base_ys.append((ch as Control).position.y)

	var play_btn: BaseButton = get_node_or_null("CenterVBox/BtnRow/PlayBtn") as BaseButton
	if play_btn != null:
		play_btn.pressed.connect(func() -> void: play_pressed.emit())
	var gear_btn: BaseButton = get_node_or_null("CenterVBox/BtnRow/SettingsBtn") as BaseButton
	if gear_btn != null:
		gear_btn.pressed.connect(func() -> void: settings_pressed.emit())


func show_animated() -> void:
	visible = true
	modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta * 3.2
	for i in range(_letters.size()):
		var c: Control = _letters[i]
		c.position.y = _base_ys[i] + sin(_time + float(i) * 0.45) * 9.0
