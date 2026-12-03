extends Node

const SPLASH := "res://scenes/splash.tscn"
const MAIN_MENU := "res://scenes/main_menu.tscn"
const CHARACTERS := "res://scenes/character_select.tscn"
const SHOP := "res://scenes/shop.tscn"
const MISSIONS := "res://scenes/missions.tscn"
const ACHIEVEMENTS := "res://scenes/achievements.tscn"
const SETTINGS := "res://scenes/settings.tscn"
const RUNNER := "res://scenes/runner.tscn"

var payload: Dictionary = {}
var _busy: bool = false
var _fade_layer: CanvasLayer

func goto(path: String, data: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	payload = data
	var layer := CanvasLayer.new()
	layer.layer = 120
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	get_tree().root.add_child(layer)
	_fade_layer = layer
	var t := create_tween()
	t.tween_property(shade, "color:a", 1.0, 0.16)
	await t.finished
	var err: int = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Scene change failed: %s (%d)" % [path, err])
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(shade, "color:a", 0.0, 0.2)
	await t2.finished
	layer.queue_free()
	_fade_layer = null
	_busy = false

func back_to_menu() -> void:
	goto(MAIN_MENU)

func restart_run() -> void:
	goto(RUNNER)

func current_scene_path() -> String:
	var s := get_tree().current_scene
	if s == null:
		return ""
	return s.scene_file_path

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or (event as InputEventKey).echo:
		return
	if (event as InputEventKey).keycode != KEY_BACK:
		return
	var path := current_scene_path()
	if path == RUNNER or path == SPLASH or path == MAIN_MENU or path.is_empty():
		get_viewport().set_input_as_handled()
		return
	goto(MAIN_MENU)
	get_viewport().set_input_as_handled()
