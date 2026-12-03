extends Control

var _content: VBoxContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.background(self, 0.48)
	var back := UIKit.top_bar(self, "MISSIONS")
	back.pressed.connect(func(): SceneRouter.goto(SceneRouter.MAIN_MENU))
	var scroll := UIKit.content_scroll(self, 96.0, 16.0)
	_content = VBoxContainer.new()
	_content.custom_minimum_size = Vector2(430, 0)
	_content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_theme_constant_override("separation", 10)
	scroll.add_child(_content)
	_rebuild()

func _rebuild() -> void:
	for c in _content.get_children():
		c.queue_free()
	var daily: Dictionary = GameState.get_daily()
	var head := UIKit.panel(Vector2(420, 76), true)
	var hv := VBoxContainer.new()
	head.add_child(hv)
	hv.add_child(UIKit.label("DAILY REWARD  -  %d day streak" % int(daily["streak"]), 19, UIKit.GOLD))
	var gift := UIKit.button("CLAIM DAILY GIFT" if not bool(daily["claimed"]) else "ALREADY CLAIMED", Vector2(240, 44), true)
	gift.disabled = bool(daily["claimed"])
	gift.pressed.connect(func():
		if GameState.claim_daily():
			AudioManager.play_sfx("sfx_daily")
			UIKit.toast(self, "Daily reward claimed!")
			_rebuild()
	)
	hv.add_child(gift)
	_content.add_child(head)
	_content.add_child(UIKit.label("TODAY'S MISSIONS  (reset daily)", 20, UIKit.TEAL))
	for m in daily["missions"]:
		var prog := int(m.get("progress", 0))
		var target := int(m["target"])
		var row := UIKit.panel(Vector2(420, 112))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		row.add_child(v)
		v.add_child(UIKit.label(str(m["desc"]), 18, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(UIKit.progress(prog, target, 380))
		v.add_child(UIKit.label("%d / %d     reward %d coins" % [prog, target, int(m["coins"])], 14, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var b := UIKit.button("CLAIM" if prog >= target and not bool(m["claimed"]) else ("DONE" if bool(m["claimed"]) else "IN PROGRESS"), Vector2(180, 40), prog >= target and not bool(m["claimed"]))
		b.disabled = prog < target or bool(m["claimed"])
		b.pressed.connect(_claim.bind(str(m["key"])))
		v.add_child(b)
		_content.add_child(row)

func _claim(key: String) -> void:
	if GameState.claim_mission(key):
		AudioManager.play_sfx("sfx_unlock")
		UIKit.toast(self, "Mission complete!")
	_rebuild()
