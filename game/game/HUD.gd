extends Control

signal pause_pressed

var lbl_score: Label
var lbl_distance: Label
var lbl_coins: Label
var lbl_event: Label
var lbl_power: Label
var lbl_combo: Label
var lbl_revive: Label
var lbl_voice: Label
var lbl_big: Label
var warning: ColorRect
var speed_lines: Array[ColorRect] = []
var current_speed: float = 14.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning = ColorRect.new()
	warning.color = Color(0.8, 0.05, 0.05, 0.0)
	warning.set_anchors_preset(Control.PRESET_FULL_RECT)
	warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warning)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in range(18):
		var line := ColorRect.new()
		line.color = Color(1.0, 0.94, 0.72, 0.0)
		line.size = Vector2(2 + i % 3, 30 + i % 5 * 12)
		line.position = Vector2(rng.randf_range(10, 470), rng.randf_range(-100, 850))
		line.rotation = deg_to_rad(rng.randf_range(-8, 8))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		speed_lines.append(line)
	lbl_score = _place(UIKit.label("SCORE 0", 22, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 10), Vector2(220, 34))
	lbl_distance = _place(UIKit.label("0 m", 18, UIKit.TEAL, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 44), Vector2(210, 30))
	lbl_coins = _place(UIKit.label("0", 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_RIGHT), Vector2(330, 10), Vector2(135, 34))
	var coin_icon := UIKit.icon("coin.png", 34)
	coin_icon.position = Vector2(296, 10)
	add_child(coin_icon)
	lbl_event = _place(UIKit.label("", 17, UIKit.GOLD), Vector2(90, 72), Vector2(300, 28))
	var btn := UIKit.button("||", Vector2(54, 48))
	btn.position = Vector2(412, 70)
	btn.pressed.connect(func(): pause_pressed.emit())
	add_child(btn)
	lbl_combo = _place(UIKit.label("", 20, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 718), Vector2(380, 30))
	lbl_revive = _place(UIKit.label("", 15, Color(1, 0.55, 0.6), HORIZONTAL_ALIGNMENT_RIGHT), Vector2(260, 780), Vector2(200, 26))
	lbl_power = _place(UIKit.label("", 17, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 748), Vector2(380, 76))
	lbl_voice = _place(UIKit.label("", 16, Color(1, 0.92, 0.7), HORIZONTAL_ALIGNMENT_CENTER), Vector2(60, 104), Vector2(360, 28))
	lbl_big = UIKit.label("", 40, UIKit.GOLD)
	lbl_big.set_anchors_preset(Control.PRESET_CENTER)
	lbl_big.position = Vector2(0, -80)
	add_child(lbl_big)

func _process(delta: float) -> void:
	var intensity: float = clampf((current_speed - 15.0) / 22.0, 0.0, 1.0)
	for line in speed_lines:
		line.position.y += (120.0 + current_speed * 14.0) * delta
		if line.position.y > 870.0:
			line.position.y = -80.0
		line.color.a = intensity * 0.10

func _place(l: Label, pos: Vector2, size: Vector2) -> Label:
	l.position = pos
	l.size = size
	add_child(l)
	return l

func update_data(score: int, coins: int, distance: int, best: int, event_name: String, powers: Dictionary, gap: float, speed_value: float = 14.0, combo: int = 0, riding_bus: bool = false) -> void:
	current_speed = speed_value
	lbl_score.text = "SCORE %d" % score
	lbl_distance.text = "%d m   BEST %d m" % [distance, best]
	lbl_coins.text = str(coins)
	lbl_event.text = event_name
	var parts: Array[String] = []
	for k in powers.keys():
		var v: float = float(powers[k])
		if v > 0.0:
			parts.append("%s %ds" % [String(k).capitalize(), int(v)])
	var txt := ""
	for p in parts:
		txt += p + "  "
	lbl_power.text = txt
	if riding_bus:
		lbl_combo.text = "ON THE BUS  2x SCORE"
		lbl_combo.modulate = Color(0.4, 1.0, 0.7)
	elif combo > 1:
		lbl_combo.text = "COMBO x%d   +%d%%" % [combo, mini(combo * 2, 100)]
		lbl_combo.modulate = UIKit.GOLD
	else:
		lbl_combo.text = ""
	var revives: int = GameState.get_powerup_count("revive")
	lbl_revive.text = "REVIVE x%d" % revives if revives > 0 else ""
	warning.color.a = clampf((7.0 - gap) / 7.0 * 0.28, 0.0, 0.28)

func voice_subtitle(text: String) -> void:
	lbl_voice.text = text
	lbl_voice.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(lbl_voice, "modulate:a", 0.0, 0.5)

func big_message(text: String, seconds: float = 0.8) -> void:
	lbl_big.text = text
	lbl_big.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(seconds * 0.6)
	tw.tween_property(lbl_big, "modulate:a", 0.0, seconds * 0.4)
