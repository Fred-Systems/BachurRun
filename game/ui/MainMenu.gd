extends Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.42)
	AudioManager.play_music("music_menu")
	var root_box := VBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.offset_left = 16
	root_box.offset_right = -16
	root_box.offset_top = 12
	root_box.offset_bottom = -12
	root_box.add_theme_constant_override("separation", 7)
	add_child(root_box)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 150)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root_box.add_child(logo)
	var stats := UIKit.panel(Vector2(400, 92))
	var sv := VBoxContainer.new()
	sv.set_anchors_preset(Control.PRESET_FULL_RECT)
	sv.add_theme_constant_override("separation", 2)
	stats.add_child(sv)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	sv.add_child(sh)
	sh.add_child(UIKit.icon("coin.png", 28))
	sh.add_child(UIKit.label(str(GameState.get_coins()), 20, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	sh.add_child(UIKit.icon("gem.png", 28))
	sh.add_child(UIKit.label(str(GameState.get_gems()), 20, UIKit.TEAL, HORIZONTAL_ALIGNMENT_LEFT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(spacer)
	sh.add_child(UIKit.label("RECORDS", 15, UIKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	var records := HBoxContainer.new()
	records.add_theme_constant_override("separation", 8)
	sv.add_child(records)
	records.add_child(UIKit.label("DIST %d m" % GameState.get_stat("best_distance"), 15, UIKit.TEAL))
	records.add_child(UIKit.label("SCORE %d" % GameState.get_stat("best_score"), 15, UIKit.GOLD))
	records.add_child(UIKit.label("COINS %d" % GameState.get_stat("best_coins"), 15, UIKit.GOLD))
	root_box.add_child(stats)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(430, 0)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.add_theme_constant_override("separation", 8)
	scroll.add_child(menu)
	var play := UIKit.button("PLAY!", Vector2(300, 62), true)
	play.pressed.connect(func(): SceneRouter.goto(SceneRouter.RUNNER))
	menu.add_child(play)
	var daily := UIKit.button("DAILY GIFT")
	_refresh_daily_button(daily)
	daily.pressed.connect(func():
		if GameState.claim_daily():
			AudioManager.play_sfx("sfx_daily")
			_refresh_daily_button(daily)
	)
	GameState.daily_claimed.connect(func(reward: int, streak: int):
		UIKit.toast(self, "+%d coins  |  %d day streak!" % [reward, streak])
	)
	menu.add_child(daily)
	for entry in [
		{"text": "CHARACTERS", "scene": SceneRouter.CHARACTERS},
		{"text": "SHOP", "scene": SceneRouter.SHOP},
		{"text": "MISSIONS", "scene": SceneRouter.MISSIONS},
		{"text": "ACHIEVEMENTS", "scene": SceneRouter.ACHIEVEMENTS},
		{"text": "SETTINGS", "scene": SceneRouter.SETTINGS}
	]:
		var b := UIKit.button(str(entry["text"]))
		b.pressed.connect(func(): SceneRouter.goto(str(entry["scene"])))
		menu.add_child(b)
	var hood := CharacterDefs.get_neighborhood(GameState.get_stat("best_distance"))
	var banner := TextureRect.new()
	banner.texture = load(str(hood["banner"]))
	banner.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.custom_minimum_size = Vector2(0, 120)
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(banner)
	menu.add_child(UIKit.label("Now running: " + str(hood["name"]) + "  |  " + str(CharacterDefs.holiday()["name"]), 15, UIKit.TEAL))
	var footer := UIKit.label("Bachur Run v" + _version() + "  -  Offline. No ads. No accounts.", 13, Color(0.75, 0.78, 0.9))
	root_box.add_child(footer)

func _refresh_daily_button(b: Button) -> void:
	var d := GameState.get_daily()
	if bool(d["claimed"]):
		b.text = "DAILY GIFT CLAIMED"
		b.disabled = true
	else:
		b.text = "DAILY GIFT  +%d" % mini(50 + 25 * (int(d["streak"]) - 1), 300)
		b.disabled = false

func _version() -> String:
	var f := FileAccess.open("res://version.json", FileAccess.READ)
	if f == null:
		return "1.0.0"
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return str(parsed.get("version", "1.0.0"))
	return "1.0.0"
