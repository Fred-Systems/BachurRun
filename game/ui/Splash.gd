extends Control

var _leaving: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.18)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_preset(Control.PRESET_CENTER)
	logo.size = Vector2(420, 210)
	logo.position = Vector2(0, -110)
	logo.scale = Vector2(0.6, 0.6)
	add_child(logo)
	var tag := UIKit.label("A Jewish Neighborhood Adventure", 18, UIKit.TEAL)
	tag.set_anchors_preset(Control.PRESET_CENTER)
	tag.position = Vector2(0, 15)
	add_child(tag)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(280, 16)
	bar.set_anchors_preset(Control.PRESET_CENTER)
	bar.position = Vector2(0, 230)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIKit.style_dark())
	bar.add_theme_stylebox_override("fill", UIKit.style_gold())
	add_child(bar)
	var tw := create_tween()
	tw.tween_property(logo, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween()
	tw2.tween_property(bar, "value", 100.0, 2.2)
	for i in range(18):
		var star := ColorRect.new()
		star.color = Color(1.0, 0.92, 0.65, 0.8)
		star.size = Vector2(3 + i % 3, 3 + i % 3)
		star.position = Vector2(fmod(float(i * 83), 470.0), fmod(float(i * 131), 850.0))
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(star)
		var t := create_tween()
		t.tween_property(star, "position:y", star.position.y + 120.0, 1.8 + float(i % 5) * 0.3)
		t.parallel().tween_property(star, "modulate:a", 0.0, 1.8)
	await get_tree().create_timer(2.4).timeout
	_leave()

func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	AudioManager.play_sfx("sfx_click")
	SceneRouter.goto(SceneRouter.MAIN_MENU)

func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_leave()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_leave()
