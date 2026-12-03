extends Control

signal pause_pressed

var lbl_score: Label
var lbl_distance: Label
var lbl_coins: Label
var lbl_event: Label
var lbl_power: Label
var lbl_big: Label
var warning: ColorRect

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning = ColorRect.new()
	warning.color = Color(0.8, 0.05, 0.05, 0.0)
	warning.set_anchors_preset(Control.PRESET_FULL_RECT)
	warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warning)
	lbl_score = _place(UIKit.label("SCORE 0", 22, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 10), Vector2(220, 34))
	lbl_distance = _place(UIKit.label("0 m", 18, UIKit.TEAL, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 44), Vector2(200, 30))
	lbl_coins = _place(UIKit.label("0", 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_RIGHT), Vector2(330, 10), Vector2(135, 34))
	var coin_icon := UIKit.icon("coin.png", 34)
	coin_icon.position = Vector2(296, 10)
	add_child(coin_icon)
	lbl_event = _place(UIKit.label("", 17, UIKit.GOLD), Vector2(90, 72), Vector2(300, 28))
	var btn := UIKit.button("||", Vector2(54, 48))
	btn.position = Vector2(412, 70)
	btn.pressed.connect(func(): pause_pressed.emit())
	add_child(btn)
	lbl_power = _place(UIKit.label("", 17, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 742), Vector2(380, 80))
	lbl_big = UIKit.label("", 40, UIKit.GOLD)
	lbl_big.set_anchors_preset(Control.PRESET_CENTER)
	lbl_big.position = Vector2(0, -80)
	add_child(lbl_big)

func _place(l: Label, pos: Vector2, size: Vector2) -> Label:
	l.position = pos
	l.size = size
	add_child(l)
	return l

func update_data(score: int, coins: int, distance: int, best: int, event_name: String, powers: Dictionary, gap: float) -> void:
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
	warning.color.a = clampf((7.0 - gap) / 7.0 * 0.22, 0.0, 0.22)

func big_message(text: String, seconds: float = 0.8) -> void:
	lbl_big.text = text
	lbl_big.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(seconds * 0.6)
	tw.tween_property(lbl_big, "modulate:a", 0.0, seconds * 0.4)
