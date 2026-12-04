extends Node3D

const STATE_COUNTDOWN := 0
const STATE_PLAYING := 1
const STATE_PAUSED := 2
const STATE_OVER := 3

var state: int = STATE_COUNTDOWN
var track: Track
var player: Player
var chaser: Node3D
var hud: Control
var camera: Camera3D
var world_env: WorldEnvironment
var current_hood: Dictionary
var holiday: Dictionary
var scenery_mode: int = -1

var distance: float = 0.0
var score: int = 0
var coins_run: int = 0
var records: int = 0
var slides: int = 0
var jumps: int = 0
var dodges: int = 0
var combo: int = 0
var on_bus: Dictionary = {}
var on_zip: bool = false
var zip_time: float = 0.0
var speed: float = 14.0
var gap: float = 7.0
var countdown: float = 1.6
var warning_timer: float = 0.0
var voice_cooldown: float = 0.0
var powerups: Dictionary = {"Magnet": 0.0, "Shield": 0.0, "Boost": 0.0, "Double": 0.0, "Slow": 0.0}
var base_jump_scale: float = 1.0
var overlay: Control
var _touch_start: Vector2 = Vector2.ZERO
var _touch_index: int = -1

func _ready() -> void:
	holiday = CharacterDefs.holiday()
	current_hood = CharacterDefs.get_neighborhood(GameState.get_stat("best_distance"))
	_build_world()
	_build_player()
	_build_hud()
	AudioManager.play_music("music_run")
	hud.big_message("READY!", 1.0)

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = current_hood["sky"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.52, 0.68)
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_light_color = current_hood["sky"]
	env.fog_depth_begin = 65.0
	env.fog_depth_end = 175.0
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.35
	sun.rotation = Vector3(-0.72, -0.55, 0.0)
	var gfx := int(GameState.get_setting("graphics"))
	if gfx >= 1:
		sun.shadow_enabled = true
		sun.shadow_map_size = 1024 if gfx == 1 else 2048
		sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.45
	fill.light_color = Color(0.6, 0.72, 1.0)
	fill.rotation = Vector3(-0.3, 2.6, 0.0)
	add_child(fill)
	camera = Camera3D.new()
	camera.fov = 66.0
	camera.near = 0.1
	camera.far = 240.0
	camera.position = Vector3(0, 4.4, 13.5)
	camera.rotation = Vector3(-0.23, 0, 0)
	add_child(camera)
	track = Track.new()
	add_child(track)
	track.setup(current_hood, clampf(float(GameState.get_stat("best_distance")) / 6000.0, 0.0, 0.5) * 0.4)

func _build_player() -> void:
	player = Player.new()
	add_child(player)
	player.setup(GameState.get_selected_character(), GameState.get_selected_outfit(), GameState.get_upgrade_level("jump"))
	base_jump_scale = player.jump_scale
	var dust := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	dust.mesh = quad
	dust.amount = 24
	dust.lifetime = 0.55
	dust.direction = Vector3.UP
	dust.spread = 0.7
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.6
	dust.gravity = Vector3(0, 1.2, 0)
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.4
	dust.color = Color(0.85, 0.78, 0.62, 0.45)
	dust.emitting = true
	dust.position = Vector3(0, 0.08, 0.1)
	player.add_child(dust)
	player.jumped.connect(func(): jumps += 1; AudioManager.play_sfx("sfx_jump"); _voice("voice_jump", "UP!"))
	player.slid.connect(func(): slides += 1; AudioManager.play_sfx("sfx_slide"))
	chaser = MeshFactory.make_character(8, true, {})
	chaser.rotation.y = PI
	add_child(chaser)
	chaser.position = Vector3(0, -0.3, gap)

func _build_hud() -> void:
	hud = preload("res://game/game/HUD.gd").new()
	add_child(hud)
	hud.pause_pressed.connect(toggle_pause)

func _process(delta: float) -> void:
	if state == STATE_COUNTDOWN:
		countdown -= delta
		if countdown <= 0.0:
			state = STATE_PLAYING
			hud.big_message("GO!", 0.5)
		player.update(delta * 0.4, 0.3)
		return
	if state != STATE_PLAYING:
		return
	elapsed_step(delta)

func elapsed_step(delta: float) -> void:
	var slow := 0.55 if powerups["Slow"] > 0.0 else 1.0
	var headstart := 1.0 + float(GameState.get_upgrade_level("headstart")) * 0.04 if distance < 20.0 else 1.0
	speed = (14.0 + minf(distance / 90.0, 18.0) + minf(score / 4500.0, 5.0)) * slow * headstart
	speed = minf(speed, 38.0)
	camera.fov = lerpf(camera.fov, clampf(64.0 + (speed - 14.0) * 0.5, 64.0, 79.0), clampf(delta * 1.4, 0.0, 1.0))
	distance += speed * delta * 0.42
	score = int(distance * 10.0 * (1.0 + 0.1 * float(GameState.get_upgrade_level("score"))) * (1.0 + minf(float(combo) * 0.02, 1.0)) * (2.0 if not on_bus.is_empty() else (1.5 if on_zip else 1.0)))
	track.difficulty = clampf(distance / 6000.0, 0.0, 1.0)
	var mode: int = (int(distance) / 700) % 4
	if mode != scenery_mode:
		scenery_mode = mode
		track.set_scenery(mode)
		var names := ["CITY STREETS", "BRIDGE AHEAD", "TUNNEL AHEAD", "WINDING ROAD"]
		hud.big_message(names[mode], 1.2)
	if mode == 3:
		var sway := sin(distance * 0.012)
		camera.position.x = lerpf(camera.position.x, sway * 0.6, clampf(delta * 1.5, 0.0, 1.0))
		camera.rotation.y = lerpf(camera.rotation.y, sway * 0.025, clampf(delta * 1.5, 0.0, 1.0))
	else:
		camera.position.x = lerpf(camera.position.x, 0.0, clampf(delta * 1.5, 0.0, 1.0))
		camera.rotation.y = lerpf(camera.rotation.y, 0.0, clampf(delta * 1.5, 0.0, 1.0))
	var hood := CharacterDefs.get_neighborhood(int(distance))
	if hood["id"] != current_hood["id"]:
		current_hood = hood
		track.apply_neighborhood(hood)
		world_env.environment.background_color = hood["sky"]
		world_env.environment.fog_light_color = hood["sky"]
		hud.big_message("Welcome to " + str(hood["name"]) + "!", 1.4)
		AudioManager.play_sfx("sfx_unlock")
	if on_zip:
		player.on_zip = true
		player.y = player.zip_y
		player.position.y = player.y
		player.vy = 0.0
		zip_time -= delta
		if zip_time <= 0.0:
			on_zip = false
			player.release_zip()
			hud.big_message("ZIPLINE COMPLETE!", 0.9)
	if not on_bus.is_empty():
		player.on_bus = on_bus
		player.y = float(on_bus.get("roof_y", 2.5))
		player.position.y = player.y
		player.vy = 0.0
	var magnet_radius := 0.0
	if powerups["Magnet"] > 0.0 or not on_bus.is_empty():
		magnet_radius = 16.0 + float(GameState.get_upgrade_level("magnet")) * 6.0
	var events: Array = track.update(delta, speed, player.get_x(), player.get_y(), player.sliding, magnet_radius, player.vy)
	for ev in events:
		_handle_event(ev)
	player.update(delta, speed / 13.0)
	gap = minf(7.0, gap + delta * 0.26)
	chaser.position.z = gap
	chaser.position.x = lerpf(chaser.position.x, player.position.x, clampf(delta * 3.0, 0.0, 1.0))
	chaser.position.y = -0.3 + sin(distance * 0.45) * 0.08
	_animate_chaser(delta)
	warning_timer -= delta
	voice_cooldown -= delta
	if gap < 4.5 and warning_timer <= 0.0:
		warning_timer = 1.6
		AudioManager.play_sfx("sfx_chaser", 1.0, -6.0)
		_voice("voice_rabbi", "THE RABBI IS CATCHING YOU!")
	for k in powerups.keys():
		if powerups[k] > 0.0:
			powerups[k] = maxf(0.0, powerups[k] - delta)
			if powerups[k] == 0.0 and k == "Boost":
				player.jump_scale = base_jump_scale
	if gap <= 1.6:
		_end_run()
		return
	hud.update_data(score, coins_run, int(distance), GameState.get_stat("best_distance"), str(holiday["name"]), powerups, gap, speed, combo, not on_bus.is_empty())

func _handle_event(ev: Dictionary) -> void:
	var kind := str(ev.get("event", ""))
	if kind == "collect":
		var item := str(ev["kind"])
		if item == "coin":
			var c := GameState.get_selected_character()
			var mult := (1.0 + float(c["coins"]) + 0.2 * float(GameState.get_upgrade_level("coins"))) * (2.0 if powerups["Double"] > 0.0 else 1.0)
			coins_run += int(round(float(ev["value"]) * mult))
			AudioManager.play_sfx("sfx_coin", 1.0 + float(coins_run % 5) * 0.04, -4.0)
		elif item == "record":
			_voice("voice_record", "RECORD FOUND!")
			records += 1
			coins_run += 12
			AudioManager.play_sfx("sfx_unlock")
		elif item == "prize":
			coins_run += 40
			GameState.add_gems(1)
			AudioManager.play_sfx("sfx_finish")
		elif item == "powerup":
			_activate_powerup(str(ev.get("powerup", "magnet")))
	elif kind == "land_bus":
		_voice("voice_bus", "NICE JUMP! ON THE BUS!")
		on_bus = ev.get("bus", {})
		player.on_bus = on_bus
		combo += 3
		AudioManager.play_sfx("sfx_powerup")
		hud.big_message("ON THE BUS!  2x SCORE", 1.2)
	elif kind == "bus_end":
		on_bus = {}
		player.on_bus = {}
	elif kind == "train_end":
		_voice("voice_train", "ALL ABOARD!")
		on_bus = {}
		player.on_bus = {}
		distance += 650.0
		var next_hood := CharacterDefs.get_neighborhood(int(distance))
		current_hood = next_hood
		track.apply_neighborhood(next_hood)
		world_env.environment.background_color = next_hood["sky"]
		world_env.environment.fog_light_color = next_hood["sky"]
		hud.big_message("TRAIN TO " + str(next_hood["name"]) + "!", 1.8)
		AudioManager.play_sfx("sfx_unlock")
	elif kind == "grab_zip":
		_voice("voice_zip", "HOLD ON TIGHT!")
		on_zip = true
		zip_time = 5.0
		player.on_zip = true
		player.y = player.zip_y
		player.vy = 0.0
		AudioManager.play_sfx("sfx_powerup")
		hud.big_message("ZIPLINE!  1.5x SCORE", 1.2)
	elif kind == "dodge":
		dodges += 1
		combo += 1
	elif kind == "hit":
		combo = 0
		on_bus = {}
		player.on_bus = {}
		if player.is_hit_invulnerable():
			return
		if powerups["Shield"] > 0.0:
			powerups["Shield"] = 0.0
			player.invuln = 1.6
			AudioManager.play_sfx("sfx_powerup")
			hud.big_message("SHIELD SAVED YOU!", 0.9)
			return
		if GameState.consume_powerup("revive"):
			gap = 6.0
			player.invuln = 2.5
			AudioManager.play_sfx("sfx_unlock")
			AudioManager.vibrate(60)
			hud.big_message("REVIVED! KEEP RUNNING!", 1.4)
			return
		player.invuln = 2.0
		_voice("voice_watchout", "WATCH OUT!")
		AudioManager.play_sfx("sfx_hit")
		AudioManager.vibrate(120)
		_end_run()

func _activate_powerup(kind: String) -> void:
	AudioManager.play_sfx("sfx_powerup")
	match kind:
		"magnet": powerups["Magnet"] = 12.0
		"shield": powerups["Shield"] = 1.0
		"boost":
			powerups["Boost"] = 12.0
			player.jump_scale = base_jump_scale * 1.35
			player.force_jump()
		"double": powerups["Double"] = 12.0
		"slow": powerups["Slow"] = 8.0
	hud.big_message(kind.to_upper() + "!", 0.8)

func toggle_pause() -> void:
	if state == STATE_PLAYING:
		state = STATE_PAUSED
		AudioManager.pause_music(true)
		_show_pause()
	elif state == STATE_PAUSED:
		state = STATE_PLAYING
		AudioManager.pause_music(false)
		if overlay:
			overlay.queue_free()
			overlay = null

func _make_overlay(dim_alpha: float) -> VBoxContainer:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.08, dim_alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 14.0
	scroll.offset_right = -14.0
	scroll.offset_top = 40.0
	scroll.offset_bottom = -24.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(430, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", 9)
	scroll.add_child(box)
	return box

func _show_pause() -> void:
	var box := _make_overlay(0.78)
	var t := UIKit.title("PAUSED", 34)
	box.add_child(t)
	var resume := UIKit.button("RESUME", Vector2(280, 56), true)
	resume.pressed.connect(toggle_pause)
	box.add_child(resume)
	var restart := UIKit.button("RUN AGAIN")
	restart.pressed.connect(func(): SceneRouter.goto(SceneRouter.RUNNER))
	box.add_child(restart)
	var settings := UIKit.button("SETTINGS")
	settings.pressed.connect(func(): SceneRouter.goto(SceneRouter.SETTINGS))
	box.add_child(settings)
	var menu := UIKit.button("MAIN MENU")
	menu.pressed.connect(func(): SceneRouter.goto(SceneRouter.MAIN_MENU))
	box.add_child(menu)

func _end_run() -> void:
	if state == STATE_OVER:
		return
	state = STATE_OVER
	_voice("voice_finish", "NICE RUN!")
	AudioManager.play_sfx("sfx_finish")
	var d := int(distance)
	var newly := GameState.record_run(d, score, coins_run, records, slides, jumps, dodges)
	_show_game_over(newly)

func _show_game_over(unlocked: Array) -> void:
	var box := _make_overlay(0.82)
	box.add_child(UIKit.title("RUN COMPLETE", 30))
	var p := UIKit.panel(Vector2(360, 210))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	v.add_child(UIKit.label("DISTANCE   %d m" % int(distance), 22, UIKit.CREAM))
	v.add_child(UIKit.label("SCORE   %d" % score, 22, UIKit.GOLD))
	v.add_child(UIKit.label("COINS   %d" % coins_run, 22, UIKit.GOLD))
	v.add_child(UIKit.label("RECORDS   %d" % records, 20, UIKit.TEAL))
	v.add_child(UIKit.label("BEST DIST   %d m" % GameState.get_stat("best_distance"), 18, UIKit.TEAL))
	v.add_child(UIKit.label("BEST SCORE   %d" % GameState.get_stat("best_score"), 18, UIKit.GOLD))
	v.add_child(UIKit.label("BEST COINS   %d" % GameState.get_stat("best_coins"), 18, UIKit.GOLD))
	box.add_child(p)
	if unlocked.size() > 0:
		box.add_child(UIKit.label("ACHIEVEMENT: " + str(unlocked[0]["name"]), 18, UIKit.GOLD))
	var again := UIKit.button("RUN AGAIN", Vector2(300, 56), true)
	again.pressed.connect(func(): SceneRouter.goto(SceneRouter.RUNNER))
	box.add_child(again)
	var shop := UIKit.button("SHOP")
	shop.pressed.connect(func(): SceneRouter.goto(SceneRouter.SHOP))
	box.add_child(shop)
	var menu := UIKit.button("MAIN MENU")
	menu.pressed.connect(func(): SceneRouter.goto(SceneRouter.MAIN_MENU))
	box.add_child(menu)

func _voice(name: String, text: String) -> void:
	if voice_cooldown > 0.0:
		return
	voice_cooldown = 1.2
	AudioManager.play_voice(name)
	hud.voice_subtitle(text)

func _dismount() -> void:
	if not on_bus.is_empty():
		on_bus["riding"] = false
		on_bus = {}
		player.on_bus = {}
	if on_zip:
		on_zip = false
		player.release_zip()

func _ride_move(dir: int) -> void:
	if on_bus.is_empty():
		player.move_lane(dir)
		return
	var current_lane: int = int(on_bus.get("lane", 1))
	var target_lane: int = clampi(current_lane + dir, 0, 2)
	if target_lane == current_lane:
		return
	for e in track.entities:
		if e == on_bus or not (str(e["type"]) == "bus" or str(e["type"]) == "train"):
			continue
		if int(e["lane"]) == target_lane and absf(float(e["z"])) < 5.5 and not bool(e.get("hit", false)):
			on_bus["riding"] = false
			e["riding"] = true
			e["hit"] = true
			e["ride_time"] = 4.0
			on_bus = e
			player.on_bus = e
			player.position.x = float(e.get("x", player.position.x))
			AudioManager.play_sfx("sfx_coin")
			return
	_dismount()
	player.move_lane(dir)

func _animate_chaser(delta: float) -> void:
	if chaser == null:
		return
	var arm_l: MeshInstance3D = chaser.get_meta("arm_l")
	var arm_r: MeshInstance3D = chaser.get_meta("arm_r")
	var leg_l: MeshInstance3D = chaser.get_meta("leg_l")
	var leg_r: MeshInstance3D = chaser.get_meta("leg_r")
	var swing := sin(distance * 0.9) * 0.7
	if arm_l: arm_l.rotation.x = swing
	if arm_r: arm_r.rotation.x = -swing
	if leg_l: leg_l.rotation.x = -swing
	if leg_r: leg_r.rotation.x = swing

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touch_start = t.position
			_touch_index = t.index
		elif t.index == _touch_index and state == STATE_PLAYING:
			var d := t.position - _touch_start
			if absf(d.x) > 32.0 and absf(d.x) > absf(d.y):
				_ride_move(-1 if d.x < 0 else 1)
			elif d.y < -32.0:
				_dismount()
				player.jump()
			elif d.y > 32.0:
				_dismount()
				player.slide()
			else:
				var w: float = get_viewport().get_visible_rect().size.x
				if t.position.x < w * 0.34:
					_ride_move(-1)
				elif t.position.x > w * 0.66:
					_ride_move(1)
				else:
					_dismount()
					player.jump()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_BACK or k == KEY_ESCAPE or k == KEY_P:
			get_viewport().set_input_as_handled()
			if state == STATE_OVER:
				SceneRouter.goto(SceneRouter.MAIN_MENU)
			else:
				toggle_pause()
			return
		if state != STATE_PLAYING:
			return
		if k == KEY_LEFT or k == KEY_A:
			_ride_move(-1)
		elif k == KEY_RIGHT or k == KEY_D:
			_ride_move(1)
		elif k == KEY_UP or k == KEY_W or k == KEY_SPACE:
			_dismount()
			player.jump()
		elif k == KEY_DOWN or k == KEY_S:
			_dismount()
			player.slide()
