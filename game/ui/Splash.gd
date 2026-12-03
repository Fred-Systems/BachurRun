extends Control

var _leaving: bool = false
var _logo: TextureRect
var _glow: TextureRect
var _tagline: Label
var _bar: ProgressBar

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.1)
	var vw := get_viewport_rect().size.x
	var logo_w := mini(430.0, vw - 36.0)
	var glow_w := mini(520.0, vw - 8.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in range(34):
		var dot := ColorRect.new()
		var size := 2.0 + float(i % 4)
		dot.size = Vector2(size, size)
		dot.color = Color(1.0, 0.9 + float(i % 3) * 0.03, 0.62, rng.randf_range(0.25, 0.85))
		dot.position = Vector2(rng.randf_range(0, 480), rng.randf_range(-100, 850))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dot)
		var tw := create_tween()
		tw.tween_property(dot, "position:y", dot.position.y + rng.randf_range(160, 400), rng.randf_range(1.6, 3.2))
		tw.parallel().tween_property(dot, "modulate:a", 0.0, rng.randf_range(1.6, 3.2))
	_glow = TextureRect.new()
	_glow.texture = load("res://assets/art/splash_logo_glow.png")
	_glow.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_glow.set_anchors_preset(Control.PRESET_CENTER)
	_glow.size = Vector2(glow_w, glow_w * 0.5)
	_glow.position = Vector2(0, -120)
	_glow.modulate.a = 0.0
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/art/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.set_anchors_preset(Control.PRESET_CENTER)
	_logo.size = Vector2(logo_w, logo_w * 0.5)
	_logo.position = Vector2(0, -120)
	_logo.scale = Vector2(0.55, 0.55)
	_logo.modulate.a = 0.0
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	_tagline = UIKit.label("A JEWISH NEIGHBORHOOD ADVENTURE", 17, UIKit.TEAL)
	_tagline.set_anchors_preset(Control.PRESET_CENTER)
	_tagline.position = Vector2(0, 30)
	_tagline.modulate.a = 0.0
	add_child(_tagline)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(280, 14)
	_bar.set_anchors_preset(Control.PRESET_CENTER)
	_bar.position = Vector2(0, 210)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UIKit.style_dark())
	_bar.add_theme_stylebox_override("fill", UIKit.style_gold())
	add_child(_bar)
	var hint := UIKit.label("tap to skip", 13, Color(0.8, 0.82, 0.92))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.position = Vector2(0, -18)
	add_child(hint)
	var intro := create_tween()
	intro.tween_property(_logo, "modulate:a", 1.0, 0.5)
	intro.parallel().tween_property(_logo, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	intro.parallel().tween_property(_glow, "modulate:a", 0.85, 0.8)
	var intro2 := create_tween()
	intro2.tween_interval(0.45)
	intro2.tween_property(_tagline, "modulate:a", 1.0, 0.5)
	var load_tw := create_tween()
	load_tw.tween_property(_bar, "value", 100.0, 2.4)
	AudioManager.play_music("music_menu")
	await get_tree().create_timer(2.5).timeout
	_leave()

func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_logo, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(_glow, "modulate:a", 0.0, 0.25)
	await tw.finished
	SceneRouter.goto(SceneRouter.MAIN_MENU)

func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_leave()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_leave()
