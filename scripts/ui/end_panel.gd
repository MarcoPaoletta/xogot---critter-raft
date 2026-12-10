class_name EndPanel
extends Control
## Concept 3 sunset picnic results card:
## 3 chunky golden stars popping in sequentially with scale overshoot + chime,
## coin-stack critters count, yellow ruler tower height, score, and big Play Again button.

signal play_again_pressed()
signal title_pressed()

@export var star_gold_tex: Texture2D = preload("res://assets/ui/icons/star_gold.png")
@export var star_empty_tex: Texture2D = preload("res://assets/ui/icons/star_empty.png")

var star_nodes: Array[TextureRect] = []
var count_label: Label = null
var height_label: Label = null
var score_label: Label = null
var card: Control = null


func _ready() -> void:
	card = get_node_or_null("TopCard") as Control
	for i in range(3):
		var st: TextureRect = get_node_or_null("TopCard/VBox/StarsRow/Star%d" % i) as TextureRect
		if st != null:
			star_nodes.append(st)
	count_label = get_node_or_null("TopCard/VBox/StatsRow/CritterStat/Row/Value") as Label
	height_label = get_node_or_null("TopCard/VBox/StatsRow/HeightStat/Row/Value") as Label
	score_label = get_node_or_null("TopCard/VBox/ScoreLabel") as Label

	var again_btn: BaseButton = get_node_or_null("PlayAgainBtn") as BaseButton
	if again_btn != null:
		again_btn.pressed.connect(func() -> void: play_again_pressed.emit())
	var title_btn: BaseButton = get_node_or_null("TitleBtn") as BaseButton
	if title_btn != null:
		title_btn.pressed.connect(func() -> void: title_pressed.emit())


func show_results(stars: int, arriving_count: int, tower_height: float, score: int) -> void:
	visible = true
	if count_label != null:
		count_label.text = str(arriving_count)
	if height_label != null:
		height_label.text = "%.1fm" % tower_height
	if score_label != null:
		score_label.text = "Score  %d" % score

	for st in star_nodes:
		st.texture = star_empty_tex
		st.pivot_offset = st.size * 0.5
		st.scale = Vector2(0.85, 0.85)

	if card != null:
		card.modulate.a = 0.0
		card.position.y = -40.0
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(card, "position:y", 38.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_animate_stars(stars)


func _animate_stars(stars: int) -> void:
	var ac: Node = get_tree().current_scene.get_node_or_null("AudioController") if get_tree().current_scene != null else null
	await get_tree().create_timer(0.45).timeout
	for i in range(mini(stars, star_nodes.size())):
		if not visible:
			return
		var st: TextureRect = star_nodes[i]
		st.texture = star_gold_tex
		st.pivot_offset = st.size * 0.5
		st.scale = Vector2(0.15, 0.15)
		var tw: Tween = create_tween()
		tw.tween_property(st, "scale", Vector2(1.18, 1.18), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(st, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
		if ac != null and ac.has_method("play_star_chime"):
			ac.call("play_star_chime", i)
		await get_tree().create_timer(0.32).timeout
