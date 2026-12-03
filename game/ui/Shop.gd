extends Control

var tab: int = 1
var content: VBoxContainer
var coins_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.48)
	UIKit.top_bar(self, "SHOP")
	coins_label = UIKit.label("COINS  %d" % GameState.get_coins(), 20, UIKit.GOLD)
	coins_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	coins_label.position = Vector2(0, 62)
	add_child(coins_label)
	var tabs := HBoxContainer.new()
	tabs.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tabs.position = Vector2(0, 92)
	tabs.add_theme_constant_override("separation", 4)
	add_child(tabs)
	var names := ["OUTFITS", "UPGRADES", "POWER-UPS", "BOCHURIM"]
	for i in range(names.size()):
		var b := UIKit.button(names[i], Vector2(108, 44), i == tab)
		b.pressed.connect(_on_tab.bind(i))
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_CENTER)
	scroll.size = Vector2(458, 640)
	scroll.position = Vector2(0, 30)
	add_child(scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(438, 0)
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	_rebuild()

func _on_tab(t: int) -> void:
	tab = t
	AudioManager.play_sfx("sfx_click")
	_rebuild()

func _rebuild() -> void:
	for c in content.get_children():
		c.queue_free()
	coins_label.text = "COINS  %d   GEMS  %d" % [GameState.get_coins(), GameState.get_gems()]
	match tab:
		0: _outfits()
		1: _upgrades()
		2: _powerups()
		_: _characters()

func _row(icon: Control, title: String, desc: String, button_text: String, action: Callable) -> void:
	var row := UIKit.panel(Vector2(430, 88), true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	icon.custom_minimum_size = Vector2(52, 52)
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UIKit.label(title, 18, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UIKit.label(desc, 13, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(v)
	var b := UIKit.button(button_text, Vector2(110, 48), true)
	b.pressed.connect(action)
	h.add_child(b)
	content.add_child(row)

func _swatch(color: Color, trim: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(52, 52)
	var bg := ColorRect.new()
	bg.color = color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(bg)
	var stripe := ColorRect.new()
	stripe.color = trim
	stripe.anchor_left = 0.0
	stripe.anchor_right = 1.0
	stripe.anchor_top = 0.7
	stripe.anchor_bottom = 1.0
	c.add_child(stripe)
	return c

func _outfits() -> void:
	for o in CharacterDefs.OUTFITS:
		var id := int(o["id"])
		var owned := GameState.is_outfit_unlocked(id)
		var active := int(GameState.data["selected_outfit"]) == id
		var text := "EQUIPPED" if active else ("WEAR" if owned else "%d" % int(o["price"]))
		_row(_swatch(o["coat"], o["trim"]), str(o["name"]), "Original outfit design", text, _buy_outfit.bind(id))

func _upgrades() -> void:
	var icons := {"magnet": "magnet.png", "shield": "shield.png", "jump": "boost.png", "coins": "coin.png", "score": "star.png", "headstart": "boost.png"}
	for k in CharacterDefs.UPGRADES.keys():
		var u: Dictionary = CharacterDefs.UPGRADES[k]
		var level := GameState.get_upgrade_level(k)
		var maxlvl := int(u["max"])
		var cost := CharacterDefs.upgrade_cost(k, level)
		var text := "MAX" if level >= maxlvl else "%d" % cost
		var desc := str(u["desc"]) + "   (Lv %d/%d)" % [level, maxlvl]
		_row(UIKit.icon(icons[k], 48), str(u["name"]), desc, text, _buy_upgrade.bind(k))

func _powerups() -> void:
	for k in CharacterDefs.POWERUPS.keys():
		var p: Dictionary = CharacterDefs.POWERUPS[k]
		_row(UIKit.icon(str(p["icon"]), 48), str(p["name"]), str(p["desc"]) + "   Owned: %d" % GameState.get_powerup_count(k), "%d" % int(p["price"]), _buy_powerup.bind(k))

func _characters() -> void:
	for c in CharacterDefs.CHARACTERS:
		var id := int(c["id"])
		var owned := GameState.is_character_unlocked(id)
		var text := "OWNED" if owned else "%d" % int(c["price"])
		_row(UIKit.portrait(id, 52), str(c["name"]), str(c["group"]) + "  -  " + str(c["desc"]).substr(0, 34), text, _buy_character.bind(id))

func _buy_outfit(id: int) -> void:
	if GameState.is_outfit_unlocked(id):
		GameState.select_outfit(id)
		UIKit.toast(self, "Outfit equipped!")
	else:
		_do_purchase(GameState.unlock_outfit(id), "Outfit unlocked!")
	_rebuild()

func _buy_upgrade(kind: String) -> void:
	_do_purchase(GameState.purchase_upgrade(kind), "Upgrade improved!")
	_rebuild()

func _buy_powerup(kind: String) -> void:
	_do_purchase(GameState.buy_powerup(kind), "Power-up added!")
	_rebuild()

func _buy_character(id: int) -> void:
	_do_purchase(GameState.unlock_character(id), "Bochur unlocked!")
	_rebuild()

func _do_purchase(ok: bool, message: String) -> void:
	if ok:
		AudioManager.play_sfx("sfx_unlock")
		UIKit.toast(self, message)
	else:
		AudioManager.play_sfx("sfx_hit")
		UIKit.toast(self, "Not enough coins!", Color(1, 0.4, 0.4))
