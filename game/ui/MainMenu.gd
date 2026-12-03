extends Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.42)
	AudioManager.play_music("music_menu")
	var logo := TextureRect.new()
	logo.texture = load("res://assets/art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_preset(Control.PRESET_CENTER)
	logo.size = Vector2(360, 180)
	logo.position = Vector2(0, -292)
	add_child(logo)
	var stats := UIKit.panel(Vector2(420, 56))
	var sh := HBoxContainer.new()
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	sh.add_theme_constant_override("separation", 12)
	stats.add_child(sh)
	sh.add_child(UIKit.icon("coin.png", 30))
	var coins := UIKit.label(str(GameState.get_coins()), 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	sh.add_child(coins)
	sh.add_child(UIKit.icon("gem.png", 30))
	sh.add_child(UIKit.label(str(GameState.get_gems()), 22, UIKit.TEAL, HORIZONTAL_ALIGNMENT_LEFT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(spacer)
	sh.add_child(UIKit.label("BEST %d m" % GameState.get_stat("best_distance"), 17, UIKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	stats.position = Vector2(30, 120)
	add_child(stats)
	var menu := VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_CENTER)
	menu.custom_minimum_size = Vector2(320, 420)
	menu.add_theme_constant_override("separation", 7)
	menu.position = Vector2(0, 55)
	add_child(menu)
	var play := UIKit.button("PLAY!", Vector2(300, 64), true)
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
	var chars := UIKit.button("CHARACTERS")
	chars.pressed.connect(func(): SceneRouter.goto(SceneRouter.CHARACTERS))
	menu.add_child(chars)
	var shop := UIKit.button("SHOP")
	shop.pressed.connect(func(): SceneRouter.goto(SceneRouter.SHOP))
	menu.add_child(shop)
	var missions := UIKit.button("MISSIONS")
	missions.pressed.connect(func(): SceneRouter.goto(SceneRouter.MISSIONS))
	menu.add_child(missions)
	var ach := UIKit.button("ACHIEVEMENTS")
	ach.pressed.connect(func(): SceneRouter.goto(SceneRouter.ACHIEVEMENTS))
	menu.add_child(ach)
	var settings := UIKit.button("SETTINGS")
	settings.pressed.connect(func(): SceneRouter.goto(SceneRouter.SETTINGS))
	menu.add_child(settings)
	var hood := CharacterDefs.get_neighborhood(GameState.get_stat("best_distance"))
	var banner := TextureRect.new()
	banner.texture = load(str(hood["banner"]))
	banner.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.size = Vector2(400, 125)
	banner.position = Vector2(0, 315)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner)
	var info := UIKit.label("Now running: " + str(hood["name"]) + "   |   " + str(CharacterDefs.holiday()["name"]), 15, UIKit.CREAM)
	info.set_anchors_preset(Control.PRESET_CENTER)
	info.position = Vector2(0, 372)
	add_child(info)
	var footer := UIKit.label("Bachur Run v" + _version() + "  -  Offline. No ads. No accounts.", 13, Color(0.75, 0.78, 0.9))
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.position = Vector2(0, -22)
	add_child(footer)

func _refresh_daily_button(b: Button) -> void:
	var d := GameState.get_daily()
	if bool(d["claimed"]):
		b.text = "DAILY GIFT CLAIMED"
		b.disabled = true
	else:
		b.text = "DAILY GIFT  +%d" % (50 + 25 * (int(d["streak"]) - 1))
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
