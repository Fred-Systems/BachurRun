class_name UIKit
extends RefCounted

static var _font: Font
static var _font_bold: Font
static var _style_dark: StyleBoxTexture
static var _style_light: StyleBoxTexture
static var _style_gold: StyleBoxTexture

const GOLD := Color(1.0, 0.83, 0.36)
const NAVY := Color(0.05, 0.07, 0.17, 0.92)
const CREAM := Color(0.98, 0.95, 0.86)
const TEAL := Color(0.35, 0.92, 0.78)

static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/DejaVuSans.ttf")
	return _font

static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = load("res://assets/fonts/DejaVuSans.ttf")
	return _font_bold

static func _style(path: String, margin: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.set_expand_margin_all(margin)
	return sb

static func style_dark() -> StyleBoxTexture:
	if _style_dark == null:
		_style_dark = _style("res://assets/art/panel.png", 14)
	return _style_dark

static func style_light() -> StyleBoxTexture:
	if _style_light == null:
		_style_light = _style("res://assets/art/panel_light.png", 14)
	return _style_light

static func style_gold() -> StyleBoxTexture:
	if _style_gold == null:
		_style_gold = _style("res://assets/art/button_gold.png", 12)
	return _style_gold

static func background(root: Control, dim: float = 0.45) -> TextureRect:
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = load("res://assets/art/splash_bg.png")
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.09, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	return bg

static func label(text: String, size: int = 20, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ls := LabelSettings.new()
	ls.font = font()
	ls.font_size = size
	ls.font_color = color
	ls.outline_color = Color(0.02, 0.02, 0.06, 0.85)
	ls.outline_size = 2
	l.label_settings = ls
	return l

static func title(text: String, size: int = 34) -> Label:
	var l := label(text, size, GOLD)
	var ls := l.label_settings
	ls.font = font_bold()
	ls.font_size = size
	ls.font_color = GOLD
	ls.outline_color = Color(0.25, 0.08, 0.02, 0.95)
	ls.outline_size = 4
	l.label_settings = ls
	return l

static func button(text: String, size: Vector2 = Vector2(280, 58), gold: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font_bold())
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.1, 0.15))
	b.add_theme_stylebox_override("normal", style_gold() if gold else style_dark())
	b.add_theme_stylebox_override("hover", style_gold() if gold else style_light())
	b.add_theme_stylebox_override("pressed", style_dark())
	b.add_theme_stylebox_override("disabled", style_dark())
	return b

static func panel(min_size: Vector2 = Vector2(420, 100), light: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := style_light() if light else style_dark()
	p.add_theme_stylebox_override("panel", sb)
	return p

static func icon(name: String, size: int = 40) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/art/%s" % name)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func portrait(id: int, size: int = 96) -> TextureRect:
	return icon("portrait_%02d.png" % id, size)

static func progress(value: int, maximum: int, width: int = 240) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(width, 20)
	p.min_value = 0
	p.max_value = maxf(1, float(maximum))
	p.value = float(value)
	p.show_percentage = false
	p.add_theme_stylebox_override("background", style_dark())
	p.add_theme_stylebox_override("fill", style_gold())
	return p

static func top_bar(root: Control, title_text: String, back_text: String = "BACK") -> Button:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 8.0
	bar.offset_right = -8.0
	bar.offset_top = 4.0
	bar.custom_minimum_size = Vector2(0, 60)
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	var back := button(back_text, Vector2(100, 48))
	back.set_meta("action", "back")
	bar.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var t := title(title_text, 26)
	t.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.add_child(t)
	return back

static func toast(root: Control, message: String, color: Color = GOLD) -> void:
	var l := label(message, 22, color)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(0, -120)
	root.add_child(l)
	var tw := root.create_tween()
	tw.tween_property(l, "position:y", -190, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

static func content_scroll(root: Control, top: float = 96.0, bottom: float = 12.0) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.anchor_left = 0.0
	s.anchor_right = 1.0
	s.anchor_top = 0.0
	s.anchor_bottom = 1.0
	s.offset_left = 10.0
	s.offset_right = -10.0
	s.offset_top = top
	s.offset_bottom = -bottom
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(s)
	return s
