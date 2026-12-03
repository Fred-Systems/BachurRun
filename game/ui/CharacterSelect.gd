extends Control

var _grid: GridContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.48)
	UIKit.top_bar(self, "CHARACTERS")
	var coins := UIKit.label("COINS  %d" % GameState.get_coins(), 20, UIKit.GOLD)
	coins.set_anchors_preset(Control.PRESET_TOP_WIDE)
	coins.position = Vector2(0, 62)
	add_child(coins)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_CENTER)
	scroll.size = Vector2(458, 660)
	scroll.position = Vector2(0, 38)
	add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.custom_minimum_size = Vector2(438, 0)
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)
	_rebuild()

func _rebuild() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for def in CharacterDefs.CHARACTERS:
		var id := int(def["id"])
		var card := UIKit.panel(Vector2(208, 232), true)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		card.add_child(v)
		var portrait := UIKit.portrait(id, 86)
		portrait.set_h_size_flags(Control.SIZE_SHRINK_CENTER)
		v.add_child(portrait)
		v.add_child(UIKit.label(str(def["name"]), 19, UIKit.GOLD))
		v.add_child(UIKit.label(str(def["group"]), 14, UIKit.TEAL))
		var stats := "SPD %d  COIN %d%%  JUMP %d%%" % [
			int((float(def["speed"]) - 0.9) * 100),
			int(float(def["coins"]) * 100),
			int((float(def["jump"]) - 0.9) * 100)
		]
		v.add_child(UIKit.label(stats, 12, UIKit.CREAM))
		var unlocked := GameState.is_character_unlocked(id)
		var b: Button
		if unlocked:
			b = UIKit.button("SELECT" if int(GameState.data["selected_character"]) != id else "SELECTED", Vector2(180, 42), int(GameState.data["selected_character"]) == id)
		else:
			b = UIKit.button("UNLOCK  %d" % int(def["price"]), Vector2(180, 42), true)
		b.pressed.connect(_on_action.bind(id))
		v.add_child(b)
		_grid.add_child(card)

func _on_action(id: int) -> void:
	AudioManager.play_sfx("sfx_click")
	if GameState.is_character_unlocked(id):
		GameState.select_character(id)
		UIKit.toast(self, CharacterDefs.get_character(id)["name"] + " selected!")
	else:
		if GameState.unlock_character(id):
			AudioManager.play_sfx("sfx_unlock")
			UIKit.toast(self, "Unlocked " + CharacterDefs.get_character(id)["name"] + "!")
		else:
			UIKit.toast(self, "Not enough coins!", Color(1, 0.4, 0.4))
	_rebuild()
