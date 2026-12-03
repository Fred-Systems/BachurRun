extends Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.48)
	UIKit.top_bar(self, "ACHIEVEMENTS")
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_CENTER)
	scroll.size = Vector2(458, 700)
	scroll.position = Vector2(0, 12)
	add_child(scroll)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(438, 0)
	v.add_theme_constant_override("separation", 7)
	scroll.add_child(v)
	var unlocked_count := 0
	for a in CharacterDefs.ACHIEVEMENTS:
		var id := str(a["id"])
		var unlocked := GameState.is_achievement_unlocked(id)
		if unlocked:
			unlocked_count += 1
		var value := GameState.get_stat(str(a["stat"]))
		if str(a["stat"]) == "unlocked":
			value = GameState.data["unlocked_characters"].size()
		var row := UIKit.panel(Vector2(430, 96), unlocked)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		h.add_child(UIKit.icon("trophy.png" if unlocked else "lock.png", 48))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(UIKit.label(str(a["name"]), 17, UIKit.GOLD if unlocked else UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT))
		info.add_child(UIKit.label(str(a["desc"]), 13, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT))
		info.add_child(UIKit.progress(mini(value, int(a["target"])), int(a["target"]), 300))
		h.add_child(UIKit.label("%d/%d" % [mini(value, int(a["target"])), int(a["target"])], 14, UIKit.TEAL))
		v.add_child(row)
	var summary := UIKit.label("UNLOCKED  %d / %d" % [unlocked_count, CharacterDefs.ACHIEVEMENTS.size()], 20, UIKit.GOLD)
	summary.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	summary.position = Vector2(0, -14)
	add_child(summary)
