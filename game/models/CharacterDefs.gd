class_name CharacterDefs
extends RefCounted

const CHARACTERS: Array[Dictionary] = [
	{"id": 1, "name": "Shloimy", "group": "Litvish", "coat": Color(0.13, 0.17, 0.36), "trim": Color(0.95, 0.78, 0.32), "hat": 0, "skin": Color(0.92, 0.73, 0.55), "beard": true, "price": 0, "speed": 1.0, "coins": 0.0, "jump": 1.0, "magnet": 0.0, "desc": "A steady yeshiva bochur from Lakewood."},
	{"id": 2, "name": "Yankel", "group": "Chasidish", "coat": Color(0.42, 0.13, 0.31), "trim": Color(0.98, 0.85, 0.42), "hat": 1, "skin": Color(0.94, 0.76, 0.59), "beard": true, "price": 0, "speed": 1.03, "coins": 0.05, "jump": 1.0, "magnet": 0.0, "desc": "Quick feet and a joyful heart."},
	{"id": 3, "name": "Dovid", "group": "Sephardi", "coat": Color(0.12, 0.35, 0.33), "trim": Color(0.98, 0.88, 0.55), "hat": 2, "skin": Color(0.79, 0.56, 0.38), "beard": true, "price": 0, "speed": 1.05, "coins": 0.08, "jump": 1.02, "magnet": 0.0, "desc": "Jerusalem streets are his playground."},
	{"id": 4, "name": "Yerachmiel", "group": "Yeshivish", "coat": Color(0.22, 0.24, 0.29), "trim": Color(0.85, 0.86, 0.9), "hat": 0, "skin": Color(0.9, 0.7, 0.52), "beard": true, "price": 0, "speed": 1.01, "coins": 0.0, "jump": 1.05, "magnet": 0.0, "desc": "Light on his feet, heavy in Torah."},
	{"id": 5, "name": "Moishe", "group": "Litvish", "coat": Color(0.17, 0.2, 0.45), "trim": Color(1.0, 0.84, 0.4), "hat": 0, "skin": Color(0.95, 0.78, 0.62), "beard": false, "price": 250, "speed": 1.04, "coins": 0.1, "jump": 1.0, "magnet": 0.0, "desc": "Cutting through traffic like a knife."},
	{"id": 6, "name": "Moshe Chaim", "group": "Chasidish", "coat": Color(0.56, 0.17, 0.2), "trim": Color(1.0, 0.9, 0.55), "hat": 1, "skin": Color(0.93, 0.75, 0.58), "beard": true, "price": 400, "speed": 1.02, "coins": 0.15, "jump": 1.03, "magnet": 0.0, "desc": "A Crown Heights original."},
	{"id": 7, "name": "Yosef", "group": "Sephardi", "coat": Color(0.16, 0.42, 0.4), "trim": Color(0.99, 0.82, 0.34), "hat": 2, "skin": Color(0.72, 0.5, 0.34), "beard": false, "price": 550, "speed": 1.06, "coins": 0.12, "jump": 1.04, "magnet": 0.0, "desc": "Runs like the wind through the shuk."},
	{"id": 8, "name": "Alter", "group": "Litvish", "coat": Color(0.11, 0.14, 0.3), "trim": Color(0.9, 0.75, 0.3), "hat": 0, "skin": Color(0.91, 0.71, 0.53), "beard": true, "price": 750, "speed": 1.08, "coins": 0.1, "jump": 1.0, "magnet": 0.05, "desc": "The rosh yeshiva of the track."},
	{"id": 9, "name": "Berel", "group": "Chasidish", "coat": Color(0.28, 0.12, 0.42), "trim": Color(1.0, 0.86, 0.45), "hat": 1, "skin": Color(0.94, 0.77, 0.6), "beard": true, "price": 950, "speed": 1.07, "coins": 0.18, "jump": 1.02, "magnet": 0.0, "desc": "Dancing between obstacles."},
	{"id": 10, "name": "Chaim", "group": "Sephardi", "coat": Color(0.62, 0.36, 0.11), "trim": Color(1.0, 0.92, 0.62), "hat": 2, "skin": Color(0.8, 0.58, 0.4), "beard": true, "price": 1200, "speed": 1.09, "coins": 0.2, "jump": 1.05, "magnet": 0.0, "desc": "Boro Park's golden boy."},
	{"id": 11, "name": "Reuven", "group": "Yerushalmi", "coat": Color(0.19, 0.3, 0.52), "trim": Color(0.98, 0.88, 0.5), "hat": 3, "skin": Color(0.88, 0.66, 0.48), "beard": true, "price": 1500, "speed": 1.1, "coins": 0.22, "jump": 1.06, "magnet": 0.0, "desc": "Old City alleyways cannot slow him."},
	{"id": 12, "name": "Simcha", "group": "Chasidish", "coat": Color(0.13, 0.45, 0.37), "trim": Color(1.0, 0.88, 0.38), "hat": 1, "skin": Color(0.93, 0.74, 0.56), "beard": false, "price": 1850, "speed": 1.11, "coins": 0.25, "jump": 1.04, "magnet": 0.05, "desc": "Always smiling, never caught."},
	{"id": 13, "name": "Menachem", "group": "Litvish", "coat": Color(0.24, 0.16, 0.39), "trim": Color(0.96, 0.79, 0.36), "hat": 0, "skin": Color(0.9, 0.69, 0.5), "beard": true, "price": 2300, "speed": 1.12, "coins": 0.28, "jump": 1.05, "magnet": 0.08, "desc": "A legend of the Lakewood track."},
	{"id": 14, "name": "Eliyahu", "group": "Sephardi", "coat": Color(0.1, 0.38, 0.48), "trim": Color(1.0, 0.86, 0.42), "hat": 4, "skin": Color(0.75, 0.53, 0.36), "beard": false, "price": 2800, "speed": 1.14, "coins": 0.3, "jump": 1.08, "magnet": 0.1, "desc": "The fastest bochur in Jerusalem."}
]

const OUTFITS: Array[Dictionary] = [
	{"id": 1, "name": "Classic Shabbos", "coat": Color(0.13, 0.17, 0.36), "trim": Color(0.95, 0.78, 0.32), "hat": Color(0.08, 0.09, 0.12), "price": 0},
	{"id": 2, "name": "Golden Tzitzis", "coat": Color(0.16, 0.2, 0.44), "trim": Color(1.0, 0.85, 0.3), "hat": Color(0.1, 0.1, 0.14), "price": 300},
	{"id": 3, "name": "Purim Royal", "coat": Color(0.55, 0.14, 0.45), "trim": Color(1.0, 0.9, 0.4), "hat": Color(0.4, 0.1, 0.35), "price": 450},
	{"id": 4, "name": "Chanukah Blue", "coat": Color(0.1, 0.34, 0.6), "trim": Color(0.95, 0.9, 0.75), "hat": Color(0.06, 0.2, 0.42), "price": 450},
	{"id": 5, "name": "Pesach White", "coat": Color(0.9, 0.89, 0.83), "trim": Color(0.85, 0.68, 0.25), "hat": Color(0.16, 0.16, 0.2), "price": 600},
	{"id": 6, "name": "Tishrei Emerald", "coat": Color(0.11, 0.42, 0.3), "trim": Color(1.0, 0.87, 0.4), "hat": Color(0.08, 0.26, 0.19), "price": 750},
	{"id": 7, "name": "Midnight Run", "coat": Color(0.09, 0.1, 0.18), "trim": Color(0.35, 0.85, 0.95), "hat": Color(0.05, 0.05, 0.08), "price": 900},
	{"id": 8, "name": "Mitzvah Tanker", "coat": Color(0.76, 0.55, 0.12), "trim": Color(1.0, 0.96, 0.72), "hat": Color(0.3, 0.2, 0.06), "price": 1100}
]

const UPGRADES: Dictionary = {
	"magnet": {"name": "Coin Magnet", "desc": "Pull nearby gold coins toward you", "base_cost": 180, "mult": 1.8, "max": 5},
	"shield": {"name": "Shield", "desc": "Start each run with a protective shield", "base_cost": 260, "mult": 1.9, "max": 5},
	"jump": {"name": "Super Jump", "desc": "Jump higher and land softer", "base_cost": 150, "mult": 1.7, "max": 5},
	"coins": {"name": "Coin Boost", "desc": "Earn more coins from every pickup", "base_cost": 220, "mult": 1.85, "max": 5},
	"score": {"name": "Score Boost", "desc": "Increase distance score by 10% per level", "base_cost": 240, "mult": 1.9, "max": 5},
	"headstart": {"name": "Head Start", "desc": "Begin each run with a speed boost", "base_cost": 300, "mult": 2.0, "max": 5}
}

const POWERUPS: Dictionary = {
	"magnet": {"name": "Magnet", "desc": "Collect coins from a distance", "icon": "magnet.png", "price": 120},
	"shield": {"name": "Shield", "desc": "Survive one collision", "icon": "shield.png", "price": 160},
	"boost": {"name": "Boost", "desc": "Super jump for 12 seconds", "icon": "boost.png", "price": 140},
	"double": {"name": "Double Coins", "desc": "2x coins for 12 seconds", "icon": "coin.png", "price": 200},
	"slow": {"name": "Slow Time", "desc": "Slow the world for 8 seconds", "icon": "star.png", "price": 180},
	"revive": {"name": "Revive", "desc": "Rare: continue once after a fatal crash", "icon": "heart.png", "price": 750}
}

const NEIGHBORHOODS: Array[Dictionary] = [
	{"id": 0, "name": "Crown Heights", "unlock": 0, "sky": Color(0.09, 0.13, 0.31), "ground": Color(0.26, 0.24, 0.31), "buildings": [Color(0.42, 0.33, 0.4), Color(0.3, 0.27, 0.38), Color(0.55, 0.42, 0.36)], "accent": Color(1.0, 0.78, 0.32), "banner": "res://assets/art/banner_crownheights.png"},
	{"id": 1, "name": "Boro Park", "unlock": 1200, "sky": Color(0.13, 0.1, 0.26), "ground": Color(0.3, 0.27, 0.26), "buildings": [Color(0.5, 0.36, 0.3), Color(0.36, 0.29, 0.35), Color(0.62, 0.47, 0.33)], "accent": Color(1.0, 0.66, 0.3), "banner": "res://assets/art/banner_boropark.png"},
	{"id": 2, "name": "Lakewood", "unlock": 3000, "sky": Color(0.08, 0.19, 0.3), "ground": Color(0.22, 0.31, 0.32), "buildings": [Color(0.31, 0.45, 0.47), Color(0.24, 0.35, 0.42), Color(0.42, 0.55, 0.5)], "accent": Color(0.5, 0.95, 0.75), "banner": "res://assets/art/banner_lakewood.png"},
	{"id": 3, "name": "Jerusalem", "unlock": 6000, "sky": Color(0.24, 0.16, 0.29), "ground": Color(0.52, 0.44, 0.32), "buildings": [Color(0.78, 0.68, 0.5), Color(0.62, 0.53, 0.42), Color(0.86, 0.76, 0.57)], "accent": Color(1.0, 0.86, 0.45), "banner": "res://assets/art/banner_jerusalem.png"}
]

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_run", "name": "First Steps", "desc": "Complete your first run", "stat": "runs", "target": 1, "coins": 100},
	{"id": "coins_500", "name": "Gold Rush", "desc": "Collect 500 coins in total", "stat": "total_coins", "target": 500, "coins": 200},
	{"id": "coins_5000", "name": "Treasurer", "desc": "Collect 5000 coins in total", "stat": "total_coins", "target": 5000, "coins": 600},
	{"id": "dist_1000", "name": "Around the Block", "desc": "Run 1000 metres in one run", "stat": "best_distance", "target": 1000, "coins": 200},
	{"id": "dist_3000", "name": "Long Road", "desc": "Run 3000 metres in one run", "stat": "best_distance", "target": 3000, "coins": 400},
	{"id": "dist_6000", "name": "Jerusalem Bound", "desc": "Run 6000 metres in one run", "stat": "best_distance", "target": 6000, "coins": 800},
	{"id": "records_10", "name": "DJ Bochur", "desc": "Collect 10 music records", "stat": "records", "target": 10, "coins": 250},
	{"id": "slides_100", "name": "Low Profile", "desc": "Slide 100 times", "stat": "slides", "target": 100, "coins": 250},
	{"id": "jumps_100", "name": "High Flyer", "desc": "Jump 100 times", "stat": "jumps", "target": 100, "coins": 250},
	{"id": "dodges_200", "name": "Nimble", "desc": "Dodge 200 obstacles", "stat": "dodges", "target": 200, "coins": 350},
	{"id": "unlock_5", "name": "Broad Church", "desc": "Unlock 5 characters", "stat": "unlocked", "target": 5, "coins": 400},
	{"id": "streak_7", "name": "Devout", "desc": "Claim 7 daily rewards in a row", "stat": "daily_streak", "target": 7, "coins": 500}
]

const MISSIONS: Array[Dictionary] = [
	{"key": "coins_100", "desc": "Collect 100 coins", "stat": "coins", "target": 100, "coins": 120},
	{"key": "coins_250", "desc": "Collect 250 coins", "stat": "coins", "target": 250, "coins": 260},
	{"key": "dist_800", "desc": "Run 800 metres", "stat": "distance", "target": 800, "coins": 180},
	{"key": "dist_1500", "desc": "Run 1500 metres", "stat": "distance", "target": 1500, "coins": 320},
	{"key": "jumps_20", "desc": "Jump 20 times", "stat": "jumps", "target": 20, "coins": 140},
	{"key": "slides_15", "desc": "Slide 15 times", "stat": "slides", "target": 15, "coins": 140},
	{"key": "dodges_25", "desc": "Dodge 25 obstacles", "stat": "dodges", "target": 25, "coins": 200},
	{"key": "records_3", "desc": "Collect 3 music records", "stat": "records", "target": 3, "coins": 220}
]

static func get_character(id: int) -> Dictionary:
	for c in CHARACTERS:
		if c["id"] == id:
			return c
	return CHARACTERS[0]

static func get_outfit(id: int) -> Dictionary:
	for o in OUTFITS:
		if o["id"] == id:
			return o
	return OUTFITS[0]

static func get_neighborhood(distance: int) -> Dictionary:
	var result: Dictionary = NEIGHBORHOODS[0]
	for n in NEIGHBORHOODS:
		if distance >= int(n["unlock"]):
			result = n
	return result

static func upgrade_cost(kind: String, level: int) -> int:
	var u: Dictionary = UPGRADES.get(kind, {})
	if u.is_empty():
		return 0
	return int(round(float(u["base_cost"]) * pow(float(u["mult"]), float(level))))

static func holiday() -> Dictionary:
	var d: Dictionary = Time.get_date_dict_from_system()
	var m: int = int(d["month"])
	var day: int = int(d["day"])
	if m == 2 or m == 3:
		return {"name": "Purim", "bonus": 2, "color": Color(1.0, 0.35, 0.6), "asset": ""}
	if m == 4 or m == 5:
		return {"name": "Pesach", "bonus": 2, "color": Color(0.95, 0.85, 0.5), "asset": ""}
	if m == 9 or m == 10:
		return {"name": "Tishrei", "bonus": 3, "color": Color(1.0, 0.7, 0.25), "asset": ""}
	if m == 12:
		return {"name": "Chanukah", "bonus": 2, "color": Color(0.4, 0.75, 1.0), "asset": ""}
	if m == 1 and day <= 5:
		return {"name": "Chanukah", "bonus": 2, "color": Color(0.4, 0.75, 1.0), "asset": ""}
	return {"name": "Everyday Mitzvah", "bonus": 1, "color": Color(1.0, 0.82, 0.35), "asset": ""}
