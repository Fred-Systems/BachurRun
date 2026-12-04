class_name Track
extends Node3D

signal neighborhood_changed(hood: Dictionary)

const LANE_X := [-2.4, 0.0, 2.4]
const GROUND_COUNT := 8
const TILE_LENGTH := 25.0
const PROP_COUNT := 30
const PROP_SPACING := 7.0
const BUS_ROOF := 2.5

var ground_tiles: Array[MeshInstance3D] = []
var props: Array[Dictionary] = []
var entities: Array[Dictionary] = []
var hood: Dictionary = CharacterDefs.NEIGHBORHOODS[0]
var rng := RandomNumberGenerator.new()
var spawn_accum: float = 0.0
var spawn_gap: float = 12.0
var difficulty: float = 0.0
var spin: float = 0.0
var pattern_count: int = 0
var skyline_nodes: Array[MeshInstance3D] = []
var scenery_mode: int = 0
var scenery_nodes: Array[MeshInstance3D] = []

func setup(neighborhood: Dictionary, start_difficulty: float) -> void:
	hood = neighborhood
	difficulty = start_difficulty
	rng.seed = int(Time.get_ticks_usec()) + 12345
	_clear_entities()
	for child in ground_tiles:
		child.queue_free()
	ground_tiles.clear()
	for p in props:
		p["node"].queue_free()
	props.clear()
	for b in skyline_nodes:
		b.queue_free()
	skyline_nodes.clear()
	for i in range(GROUND_COUNT):
		var tile := MeshFactory.make_ground_tile(hood["ground"], hood["accent"])
		tile.position.z = TILE_LENGTH * 0.5 - float(i) * TILE_LENGTH
		add_child(tile)
		ground_tiles.append(tile)
	for i in range(PROP_COUNT):
		var z := 21.0 - float(i) * PROP_SPACING
		if i % 10 == 0 and i > 0:
			var arch := MeshFactory.make_arch(hood)
			arch.position = Vector3(0, 0, z)
			add_child(arch)
			props.append({"node": arch, "z": z})
			continue
		for side in [-1, 1]:
			var node := _make_prop(i, side)
			node.position = Vector3(side * rng.randf_range(5.4, 8.2), 0, z)
			node.rotation.y = 0.0 if side < 0 else PI
			if side > 0:
				for child in node.get_children():
					if child is Sprite3D:
						child.rotation.y = PI
			add_child(node)
			props.append({"node": node, "z": z})
	for i in range(16):
		var b := MeshFactory.make_building(900 + i, hood["buildings"], hood["accent"])
		b.position = Vector3((float(i) - 7.5) * 3.6, 0, -195.0 - float(i % 3) * 8.0)
		b.scale = Vector3.ONE * 1.7
		b.set_meta("kind", "skyline")
		add_child(b)
		skyline_nodes.append(b)
	spawn_accum = 0.0
	spawn_gap = 12.0 - difficulty * 4.0
	pattern_count = 0

func _make_prop(i: int, side: int) -> MeshInstance3D:
	var choice := (i + side + 1) % 7
	if choice == 2:
		return MeshFactory.make_lamp()
	if choice == 3:
		return MeshFactory.make_tree()
	if choice == 4:
		return MeshFactory.make_bench()
	if choice == 5:
		return MeshFactory.make_sign(hood, i)
	var node := MeshFactory.make_building(i * 7 + side + int(hood["id"]) * 100, hood["buildings"], hood["accent"])
	node.set_meta("kind", "building")
	return node

func apply_neighborhood(neighborhood: Dictionary) -> void:
	if neighborhood["id"] == hood["id"]:
		return
	hood = neighborhood
	for tile in ground_tiles:
		tile.mesh = MeshFactory.ground_tile_mesh(hood["ground"], hood["accent"])
	for old in skyline_nodes:
		old.queue_free()
	skyline_nodes.clear()
	for i in range(16):
		var b := MeshFactory.make_building(900 + i, hood["buildings"], hood["accent"])
		b.position = Vector3((float(i) - 7.5) * 3.6, 0, -195.0 - float(i % 3) * 8.0)
		b.scale = Vector3.ONE * 1.7
		b.set_meta("kind", "skyline")
		add_child(b)
		skyline_nodes.append(b)
	for p in props:
		var node: MeshInstance3D = p["node"]
		if str(node.get_meta("kind", "")) == "arch":
			continue
		node.queue_free()
		var replacement := _make_prop(rng.randi() % PROP_COUNT, 1)
		replacement.position = node.position
		replacement.rotation.y = node.rotation.y
		add_child(replacement)
		p["node"] = replacement
	neighborhood_changed.emit(hood)

func set_scenery(mode: int) -> void:
	if scenery_mode == mode:
		return
	scenery_mode = mode
	for n in scenery_nodes:
		n.queue_free()
	scenery_nodes.clear()
	var g := GeoBuilder.new()
	var dark := Color(0.1, 0.12, 0.18)
	if mode == 1:
		for side in [-1, 1]:
			g.box(Vector3(side * 4.4, 1.05, -80), Vector3(0.24, 0.18, 160), dark)
			for i in range(9):
				g.box(Vector3(side * 4.4, 0.55, -150.0 + float(i) * 18.0), Vector3(0.24, 1.1, 0.28), dark)
			g.box(Vector3(side * 4.4, 1.18, -80), Vector3(0.12, 0.06, 160), hood["accent"])
	elif mode == 2:
		g.box(Vector3(0, 6.2, -80), Vector3(9.4, 0.4, 160), dark)
		for side in [-1, 1]:
			g.box(Vector3(side * 4.7, 3.1, -80), Vector3(0.3, 6.2, 160), dark)
			for i in range(10):
				g.box(Vector3(side * 4.5, 4.3, -150.0 + float(i) * 16.0), Vector3(0.12, 0.35, 1.2), hood["accent"])
	if g.vertices.size() > 0:
		var m := MeshInstance3D.new()
		m.mesh = g.commit()
		m.material_override = MeshFactory.material()
		m.cast_shadow = 0
		add_child(m)
		scenery_nodes.append(m)

func _clear_entities() -> void:
	for e in entities:
		e["node"].queue_free()
	entities.clear()

func _add_entity(node: Node3D, type: String, lane: int, z: float, y: float = 0.0) -> Dictionary:
	node.position = Vector3(LANE_X[lane], y, z)
	add_child(node)
	var e := {"node": node, "type": type, "lane": lane, "z": z, "y": y, "hit": false, "avoided": false, "value": 1}
	entities.append(e)
	return e

func _coin_line(lane: int, z: float, count: int, height: float = 0.95) -> void:
	for i in range(count):
		var e := _add_entity(MeshFactory.make_coin(), "coin", lane, z - float(i) * 1.6, height)
		e["value"] = 1

func _arc(lane: int, z: float, count: int) -> void:
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var h := 0.95 + sin(t * PI) * 1.5
		var e := _add_entity(MeshFactory.make_coin(), "coin", lane, z - float(i) * 1.6, h)
		e["value"] = 1

func _spawn_vehicle(z: float) -> void:
	var lane := rng.randi() % 3
	var e := _add_entity(MeshFactory.make_vehicle(hood["accent"]), "vehicle", lane, z)
	e["value"] = 2
	e["drift"] = 0.0
	e["x"] = LANE_X[lane]
	e["drift_dir"] = 1 if rng.randf() < 0.5 else -1
	e["drift_timer"] = rng.randf_range(0.6, 1.4)
	e["wheels"] = e["node"].get_meta("wheels", [])
	var other := (lane + 1) % 3
	_coin_line(other, z - 2.0, 5)
	if difficulty > 0.35:
		var lane2 := (lane + 2) % 3
		var e2 := _add_entity(MeshFactory.make_vehicle(hood["accent"]), "vehicle", lane2, z - 7.0)
		e2["drift_dir"] = -1
		e2["x"] = LANE_X[lane2]
		e2["drift_timer"] = rng.randf_range(0.6, 1.4)
		e2["wheels"] = e2["node"].get_meta("wheels", [])

func _spawn_bus(z: float, forced_lane: int = -1) -> void:
	var lane: int = forced_lane if forced_lane >= 0 else rng.randi() % 3
	var node := MeshFactory.make_bus(hood["accent"])
	var e := _add_entity(node, "bus", lane, z)
	e["roof_y"] = BUS_ROOF
	e["x"] = LANE_X[lane]
	e["ride_time"] = 0.0
	e["riding"] = false
	e["wheels"] = node.get_meta("wheels", [])
	_coin_line(lane, z - 4.0, 6, BUS_ROOF + 0.6)

func _spawn_train(z: float) -> void:
	var lane := rng.randi() % 3
	var node := MeshFactory.make_train(hood["accent"])
	var e := _add_entity(node, "train", lane, z)
	e["roof_y"] = 3.0
	e["x"] = LANE_X[lane]
	e["ride_time"] = 6.0
	e["riding"] = false
	_coin_line(lane, z - 5.0, 8, 3.5)

func _spawn_zipline(z: float) -> void:
	var lane := rng.randi() % 3
	var node := MeshFactory.make_zipline()
	node.position.y = 4.2
	var e := _add_entity(node, "zipline", lane, z, 4.2)
	e["hit"] = false
	_coin_line(lane, z, 8, 3.8)

func _is_rideable(t: String) -> bool:
	return t == "bus" or t == "train"

func _spawn_pattern(z: float) -> void:
	pattern_count += 1
	if pattern_count % 10 == 0:
		_spawn_train(z)
		return
	if pattern_count % 7 == 0:
		_spawn_zipline(z)
		return
	if pattern_count % 6 == 0:
		_spawn_bus(z)
		return
	if pattern_count % 4 == 0:
		_spawn_vehicle(z)
		return
	var roll: int = rng.randi() % 100
	var lane: int = rng.randi() % 3
	if roll < 24:
		_coin_line(lane, z, rng.randi_range(5, 9))
	elif roll < 42:
		var obs: int = rng.randi() % 5
		var e := _add_entity(MeshFactory.make_obstacle(obs, hood["accent"]), "obstacle", lane, z)
		e["variant"] = obs
		_coin_line((lane + 1) % 3, z - 2.0, 4)
	elif roll < 56:
		var obs: int = rng.randi() % 2
		var e := _add_entity(MeshFactory.make_obstacle(obs, hood["accent"]), "obstacle", lane, z)
		e["variant"] = obs
		_arc(lane, z - 1.0, 6)
	elif roll < 68:
		_spawn_vehicle(z)
	elif roll < 76:
		_spawn_bus(z)
	elif roll < 80:
		_add_entity(MeshFactory.make_record(), "record", lane, z, 1.0)
		_coin_line(lane, z - 2.0, 4)
	elif roll < 88:
		_add_entity(MeshFactory.make_prize(), "prize", lane, z, 0.75)
		_coin_line((lane + 1) % 3, z - 2.0, 3)
	else:
		var kinds: Array = CharacterDefs.POWERUPS.keys()
		var kind: String = kinds[rng.randi() % kinds.size()]
		var e := _add_entity(MeshFactory.make_powerup(kind), "powerup", lane, z, 0.9)
		e["powerup"] = kind
		_coin_line(lane, z - 3.0, 3)

func update(delta: float, speed: float, player_x: float, player_y: float, sliding: bool, magnet_radius: float, player_vy: float = 0.0) -> Array:
	var events: Array = []
	var move := speed * delta
	spin += delta * 4.5
	for tile in ground_tiles:
		tile.position.z += move
		if tile.position.z > TILE_LENGTH * 1.5:
			tile.position.z -= GROUND_COUNT * TILE_LENGTH
	for p in props:
		p["z"] += move
		var node: MeshInstance3D = p["node"]
		node.position.z = p["z"]
		if p["z"] > 21.0:
			p["z"] -= PROP_COUNT * PROP_SPACING
			node.position.z = p["z"]
	spawn_accum += move
	while spawn_accum >= spawn_gap:
		spawn_accum -= spawn_gap
		_spawn_pattern(-170.0)
		spawn_gap = 12.0 - difficulty * 4.0
	var keep: Array[Dictionary] = []
	for e in entities:
		var node: Node3D = e["node"]
		e["z"] += move
		node.position.z = e["z"]
		if _is_rideable(str(e["type"])):
			if bool(e.get("riding", false)):
				e["z"] = 0.0
				node.position.z = 0.0
				e["ride_time"] = float(e.get("ride_time", 0.0)) - delta
				if float(e["ride_time"]) <= 0.0:
					e["riding"] = false
					events.append({"event": "bus_end" if e["type"] == "bus" else "train_end"})
			else:
				e["z"] += move * 1.45
				node.position.z = e["z"]
			for w in e.get("wheels", []):
				if w is MeshInstance3D:
					w.rotate_z(delta * 6.0)
		elif e["type"] == "vehicle":
			var x: float = float(e.get("x", node.position.x))
			e["drift_timer"] = float(e.get("drift_timer", 0.0)) - delta
			var target_lane: int = int(e["lane"])
			if float(e["drift_timer"]) <= 0.0:
				target_lane = clampi(target_lane + int(e.get("drift_dir", 1)), 0, 2)
				if target_lane == int(e["lane"]):
					e["drift_dir"] = -int(e.get("drift_dir", 1))
					target_lane = clampi(target_lane + int(e["drift_dir"]), 0, 2)
				e["lane"] = target_lane
				e["drift_timer"] = rng.randf_range(0.9, 1.9)
			var target_x: float = float(LANE_X[target_lane])
			x = lerpf(x, target_x, clampf(delta * 2.4, 0.0, 1.0))
			e["x"] = x
			node.position.x = x
			node.rotation.y = clampf((target_x - x) * 0.12, -0.18, 0.18)
			var wheels: Array = e.get("wheels", [])
			for w in wheels:
				if w is MeshInstance3D:
					w.rotate_z(delta * 7.0)
		elif e["type"] == "coin" or e["type"] == "record" or e["type"] == "powerup":
			node.rotation.y = spin
		elif e["type"] == "prize":
			node.rotation.y = spin * 0.5
		if magnet_radius > 0.0 and (e["type"] == "coin" or e["type"] == "record"):
			if absf(e["z"]) < magnet_radius and not bool(e["hit"]):
				node.position.x = lerpf(node.position.x, player_x, delta * 7.0)
				node.position.z = lerpf(node.position.z, 0.0, delta * 3.5)
				e["z"] = node.position.z
		if e["type"] == "zipline" and not bool(e["hit"]):
			if absf(e["z"]) < 6.0 and absf(node.position.x - player_x) < 1.3 and player_vy <= 0.0 and player_y >= 3.2:
				e["hit"] = true
				events.append({"event": "grab_zip"})
		if _is_rideable(str(e["type"])) and not bool(e.get("riding", false)) and not bool(e["hit"]):
			var roof: float = float(e.get("roof_y", BUS_ROOF))
			var half_len := 5.6 if e["type"] == "train" else 4.0
			if absf(e["z"]) < half_len and absf(node.position.x - player_x) < 1.2 and player_vy <= 0.0 and player_y >= roof - 0.4:
				e["riding"] = true
				e["ride_time"] = float(e.get("ride_time", 5.0))
				e["hit"] = true
				events.append({"event": "land_bus", "bus": e})
		if not bool(e["hit"]) and absf(e["z"]) < 1.1:
			var dx: float = absf(node.position.x - player_x)
			if dx < 1.05:
				if e["type"] == "coin" or e["type"] == "record" or e["type"] == "prize" or e["type"] == "powerup":
					if player_y < 2.7:
						e["hit"] = true
						events.append({"event": "collect", "kind": e["type"], "value": e["value"], "powerup": e.get("powerup", "")})
						node.visible = false
				else:
					var safe := false
					if e["type"] == "obstacle":
						var idx: int = int(e.get("variant", 2))
						if idx == 0 or idx == 3 or idx == 4:
							safe = player_y > 0.85
						elif idx == 1:
							safe = sliding
					elif e["type"] == "vehicle":
						safe = player_y > 1.9
					elif _is_rideable(str(e["type"])):
						safe = player_y >= float(e.get("roof_y", BUS_ROOF)) - 0.4
					if safe:
						if not bool(e["avoided"]):
							e["avoided"] = true
							events.append({"event": "dodge"})
					else:
						e["hit"] = true
						events.append({"event": "hit", "kind": e["type"]})
		if e["z"] > 18.0:
			node.queue_free()
		else:
			keep.append(e)
	entities = keep
	return events
