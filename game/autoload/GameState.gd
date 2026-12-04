extends Node

signal state_changed
signal coins_changed(amount: int)
signal achievement_unlocked(entry: Dictionary)
signal mission_completed(entry: Dictionary)
signal daily_claimed(reward: int, streak: int)

const SAVE_PATH := "user://bachur_run_save.json"
const SAVE_VERSION := 1

var data: Dictionary = {}

func _ready() -> void:
	load_game()
	apply_graphics()

func _default_data() -> Dictionary:
	var upgrades: Dictionary = {}
	for k in CharacterDefs.UPGRADES.keys():
		upgrades[k] = 0
	var powerups: Dictionary = {}
	for k in CharacterDefs.POWERUPS.keys():
		powerups[k] = 0
	return {
		"version": SAVE_VERSION,
		"coins": 0,
		"gems": 0,
		"selected_character": 1,
		"unlocked_characters": [1, 2, 3, 4],
		"unlocked_outfits": [1],
		"selected_outfit": 1,
		"upgrades": upgrades,
		"powerups": powerups,
		"stats": {
			"runs": 0,
			"total_coins": 0,
			"total_distance": 0,
			"best_distance": 0,
			"best_score": 0,
			"best_coins": 0,
			"records": 0,
			"slides": 0,
			"jumps": 0,
			"dodges": 0
		},
		"achievements": [],
		"daily": {"date": "", "streak": 0, "claimed": false, "missions": []},
		"settings": {"graphics": 0, "sfx": true, "music": true, "vibration": true, "voice": true}
	}

func load_game() -> void:
	data = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		_refresh_daily()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		_refresh_daily()
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		_refresh_daily()
		return
	var loaded: Dictionary = parsed
	for key in data.keys():
		if loaded.has(key):
			if typeof(loaded[key]) == typeof(data[key]):
				data[key] = loaded[key]
	var defaults := _default_data()
	var stats: Dictionary = data["stats"]
	for k in defaults["stats"].keys():
		if not stats.has(k):
			stats[k] = defaults["stats"][k]
	var ups: Dictionary = data["upgrades"]
	for k in defaults["upgrades"].keys():
		if not ups.has(k):
			ups[k] = 0
	var pus: Dictionary = data["powerups"]
	for k in defaults["powerups"].keys():
		if not pus.has(k):
			pus[k] = 0
	_refresh_daily()

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open("user://")
	if dir != null:
		var base := "bachur_run_save.json"
		if dir.file_exists(base):
			dir.remove(base)
		dir.rename(base + ".tmp", base)
	state_changed.emit()

func reset_progress() -> void:
	data = _default_data()
	_refresh_daily()
	save_game()

func get_coins() -> int:
	return int(data["coins"])

func get_gems() -> int:
	return int(data["gems"])

func add_coins(amount: int) -> void:
	data["coins"] = max(0, int(data["coins"]) + amount)
	if amount > 0:
		data["stats"]["total_coins"] = int(data["stats"]["total_coins"]) + amount
		coins_changed.emit(amount)
	save_game()

func spend_coins(amount: int) -> bool:
	if int(data["coins"]) < amount:
		return false
	data["coins"] = int(data["coins"]) - amount
	coins_changed.emit(-amount)
	save_game()
	return true

func add_gems(amount: int) -> void:
	data["gems"] = max(0, int(data["gems"]) + amount)
	save_game()

func get_stat(key: String) -> int:
	return int(data["stats"].get(key, 0))

func is_character_unlocked(id: int) -> bool:
	for v in data["unlocked_characters"]:
		if int(v) == id:
			return true
	return false

func unlock_character(id: int, free: bool = false) -> bool:
	if is_character_unlocked(id):
		return false
	var c := CharacterDefs.get_character(id)
	if not free and not spend_coins(int(c["price"])):
		return false
	data["unlocked_characters"].append(id)
	data["selected_character"] = id
	save_game()
	check_achievements()
	return true

func select_character(id: int) -> void:
	if is_character_unlocked(id):
		data["selected_character"] = id
		save_game()

func get_selected_character() -> Dictionary:
	return CharacterDefs.get_character(int(data["selected_character"]))

func is_outfit_unlocked(id: int) -> bool:
	for v in data["unlocked_outfits"]:
		if int(v) == id:
			return true
	return false

func unlock_outfit(id: int) -> bool:
	if is_outfit_unlocked(id):
		return false
	var o := CharacterDefs.get_outfit(id)
	if not spend_coins(int(o["price"])):
		return false
	data["unlocked_outfits"].append(id)
	data["selected_outfit"] = id
	save_game()
	return true

func select_outfit(id: int) -> void:
	if is_outfit_unlocked(id):
		data["selected_outfit"] = id
		save_game()

func get_selected_outfit() -> Dictionary:
	return CharacterDefs.get_outfit(int(data["selected_outfit"]))

func get_upgrade_level(kind: String) -> int:
	return int(data["upgrades"].get(kind, 0))

func purchase_upgrade(kind: String) -> bool:
	var level := get_upgrade_level(kind)
	var cost := CharacterDefs.upgrade_cost(kind, level)
	if cost <= 0 or level >= int(CharacterDefs.UPGRADES[kind]["max"]):
		return false
	if not spend_coins(cost):
		return false
	data["upgrades"][kind] = level + 1
	save_game()
	return true

func get_powerup_count(kind: String) -> int:
	return int(data["powerups"].get(kind, 0))

func buy_powerup(kind: String) -> bool:
	var info: Dictionary = CharacterDefs.POWERUPS.get(kind, {})
	if info.is_empty():
		return false
	if not spend_coins(int(info["price"])):
		return false
	data["powerups"][kind] = get_powerup_count(kind) + 1
	save_game()
	return true

func consume_powerup(kind: String) -> bool:
	if get_powerup_count(kind) <= 0:
		return false
	data["powerups"][kind] = get_powerup_count(kind) - 1
	save_game()
	return true

func _today_string() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]

func _refresh_daily() -> void:
	var today := _today_string()
	var daily: Dictionary = data["daily"]
	if daily.get("date", "") == today:
		return
	var old: String = str(daily.get("date", ""))
	if old != "":
		var p: Dictionary = _date_to_dict(old)
		var t: int = int(Time.get_unix_time_from_datetime_dict(p)) + 86400
		var expected: Dictionary = Time.get_datetime_dict_from_unix_time(t)
		var expected_str := "%04d-%02d-%02d" % [int(expected["year"]), int(expected["month"]), int(expected["day"])]
		daily["streak"] = int(daily["streak"]) + 1 if expected_str == today else 1
	else:
		daily["streak"] = 1
	daily["date"] = today
	daily["claimed"] = false
	var seed: int = int(Time.get_unix_time_from_datetime_dict(_date_to_dict(today))) / 86400
	var pool: Array = CharacterDefs.MISSIONS.duplicate(true)
	var chosen: Array = []
	for i in range(3):
		var entry: Dictionary = pool[(seed + i * 3) % pool.size()].duplicate(true)
		entry["progress"] = 0
		entry["claimed"] = false
		chosen.append(entry)
	daily["missions"] = chosen
	save_game()

func _date_to_dict(s: String) -> Dictionary:
	var parts: PackedStringArray = s.split("-")
	return {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 12, "minute": 0, "second": 0}

func claim_daily() -> bool:
	_refresh_daily()
	var daily: Dictionary = data["daily"]
	if bool(daily["claimed"]):
		return false
	var streak: int = int(daily["streak"])
	var reward: int = mini(50 + 25 * (streak - 1), 300)
	daily["claimed"] = true
	add_coins(reward)
	daily_claimed.emit(reward, streak)
	save_game()
	return true

func get_daily() -> Dictionary:
	_refresh_daily()
	return data["daily"]

func update_missions(stat: String, amount: int) -> void:
	_refresh_daily()
	for m in data["daily"]["missions"]:
		if str(m["stat"]) == stat and not bool(m.get("claimed", false)):
			m["progress"] = mini(int(m.get("progress", 0)) + amount, int(m["target"]))

func claim_mission(key: String) -> bool:
	for m in data["daily"]["missions"]:
		if str(m["key"]) == key and not bool(m.get("claimed", false)):
			if int(m.get("progress", 0)) >= int(m["target"]):
				m["claimed"] = true
				add_coins(int(m["coins"]))
				mission_completed.emit(m)
				save_game()
				return true
	return false

func check_achievements() -> Array:
	var unlocked: Array = []
	for a in CharacterDefs.ACHIEVEMENTS:
		var id: String = str(a["id"])
		if id in data["achievements"]:
			continue
		var value := get_stat(str(a["stat"]))
		if str(a["stat"]) == "unlocked":
			value = data["unlocked_characters"].size()
		if value >= int(a["target"]):
			data["achievements"].append(id)
			add_coins(int(a["coins"]))
			var entry := a.duplicate(true)
			unlocked.append(entry)
			achievement_unlocked.emit(entry)
	save_game()
	return unlocked

func record_run(distance: int, score: int, coins: int, records: int, slides: int, jumps: int, dodges: int) -> Array:
	var s: Dictionary = data["stats"]
	s["runs"] = int(s["runs"]) + 1
	s["total_distance"] = int(s["total_distance"]) + distance
	s["best_distance"] = maxi(int(s["best_distance"]), distance)
	s["best_score"] = maxi(int(s["best_score"]), score)
	s["best_coins"] = maxi(int(s["best_coins"]), coins)
	s["records"] = int(s["records"]) + records
	s["slides"] = int(s["slides"]) + slides
	s["jumps"] = int(s["jumps"]) + jumps
	s["dodges"] = int(s["dodges"]) + dodges
	add_coins(coins)
	update_missions("coins", coins)
	update_missions("distance", distance)
	update_missions("jumps", jumps)
	update_missions("slides", slides)
	update_missions("dodges", dodges)
	update_missions("records", records)
	var newly := check_achievements()
	save_game()
	return newly

func is_achievement_unlocked(id: String) -> bool:
	return id in data["achievements"]

func get_setting(key: String) -> Variant:
	return data["settings"].get(key, false)

func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	if key == "graphics":
		apply_graphics()
	save_game()

func apply_graphics() -> void:
	match int(get_setting("graphics")):
		0:
			Engine.max_fps = 30
		1:
			Engine.max_fps = 45
		_:
			Engine.max_fps = 60
