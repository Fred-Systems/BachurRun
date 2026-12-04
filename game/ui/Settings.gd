extends Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.55)
	var back := UIKit.top_bar(self, "SETTINGS")
	back.pressed.connect(func(): SceneRouter.goto(SceneRouter.MAIN_MENU))
	var scroll := UIKit.content_scroll(self, 110.0, 18.0)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(420, 0)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	var gpanel := UIKit.panel(Vector2(420, 74), true)
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 10)
	gpanel.add_child(gh)
	gh.add_child(UIKit.label("GRAPHICS", 19, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(210, 44)
	opt.add_theme_font_override("font", UIKit.font())
	opt.add_theme_font_size_override("font_size", 17)
	opt.add_item("LOW  -  30 FPS / light")
	opt.add_item("MEDIUM  -  45 FPS")
	opt.add_item("HIGH  -  60 FPS")
	opt.selected = int(GameState.get_setting("graphics"))
	opt.item_selected.connect(func(i: int):
		GameState.set_setting("graphics", i)
		AudioManager.play_sfx("sfx_click")
	)
	gh.add_child(opt)
	v.add_child(gpanel)
	for item in [
		{"key": "music", "text": "MUSIC"},
		{"key": "sfx", "text": "SOUND EFFECTS"},
		{"key": "vibration", "text": "VIBRATION"},
		{"key": "voice", "text": "VOICE CUES"}
	]:
		var row := UIKit.panel(Vector2(420, 62))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		h.add_child(UIKit.label(str(item["text"]), 19, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(spacer)
		var chk := CheckButton.new()
		chk.set_pressed_no_signal(bool(GameState.get_setting(str(item["key"]))))
		chk.toggled.connect(func(on: bool):
			GameState.set_setting(str(item["key"]), on)
			if str(item["key"]) == "music":
				AudioManager.set_music_enabled(on)
			elif str(item["key"]) == "sfx":
				AudioManager.set_sfx_enabled(on)
				AudioManager.play_sfx("sfx_click")
			elif str(item["key"]) == "voice":
				AudioManager.set_voice_enabled(on)
				AudioManager.play_voice("voice_coin")
		)
		h.add_child(chk)
		v.add_child(row)
	var update := UIKit.button("CHECK FOR UPDATES", Vector2(320, 56), true)
	update.pressed.connect(func(): UpdateChecker.check())
	v.add_child(update)
	v.add_child(UIKit.label("Updates are optional. Everything else works offline.", 14, UIKit.TEAL))
	var credits := UIKit.button("MUSIC & AUDIO CREDITS", Vector2(320, 52))
	credits.pressed.connect(_show_credits)
	v.add_child(credits)
	var reset := UIKit.button("RESET ALL PROGRESS", Vector2(320, 52))
	reset.pressed.connect(_confirm_reset)
	v.add_child(reset)
	var about := UIKit.panel(Vector2(420, 110))
	var av := VBoxContainer.new()
	about.add_child(av)
	av.add_child(UIKit.label("BACHUR RUN v" + _version(), 19, UIKit.GOLD))
	av.add_child(UIKit.label("Original art, music and code. No ads, accounts or tracking.", 14, UIKit.CREAM))
	av.add_child(UIKit.label("Package: com.fredsystems.bachurrun", 13, UIKit.TEAL))
	v.add_child(about)
	var confirm := AcceptDialog.new()
	confirm.title = "RESET PROGRESS"
	confirm.dialog_text = "Delete all coins, characters, records and achievements? This cannot be undone."
	confirm.get_ok_button().text = "RESET"
	confirm.confirmed.connect(func():
		GameState.reset_progress()
		AudioManager.set_music_enabled(bool(GameState.get_setting("music")))
		AudioManager.set_sfx_enabled(bool(GameState.get_setting("sfx")))
		UIKit.toast(self, "Progress reset")
	)
	add_child(confirm)
	_confirm_dialog = confirm

var _confirm_dialog: AcceptDialog
var _credits_dialog: AcceptDialog

func _confirm_reset() -> void:
	_confirm_dialog.popup_centered(Vector2(400, 200))

func _show_credits() -> void:
	if _credits_dialog == null:
		_credits_dialog = AcceptDialog.new()
		_credits_dialog.title = "MUSIC & AUDIO CREDITS"
		_credits_dialog.get_ok_button().text = "CLOSE"
		_credits_dialog.custom_minimum_size = Vector2(420, 480)
		add_child(_credits_dialog)
	_credits_dialog.dialog_text = AudioCredits.text()
	_credits_dialog.popup_centered(Vector2(430, 520))

func _version() -> String:
	var f := FileAccess.open("res://version.json", FileAccess.READ)
	if f == null:
		return "1.0.0"
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return str(parsed.get("version", "1.0.0"))
	return "1.0.0"
