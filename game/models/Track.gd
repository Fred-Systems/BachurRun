class_name Track
extends Node3D

signal neighborhood_changed(hood: Dictionary)

const LANE_X := [-2.2, 0.0, 2.2]
const GROUND_COUNT := 6
const TILE_LENGTH := 30.0

var ground_tiles: Array[MeshInstance3D] = []
var props: Array[Dictionary] = []
var entities: Array[Dictionary] = []
var hood: Dictionary = CharacterDefs.NEIGHBORHOODS[0]
var rng := RandomNumberGenerator.new()
var spawn_accum: float = 0.0
var spawn_gap: float = 15.0
var difficulty: float = 0.0
var spin: float = 0.0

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
	for i in range(GROUND_COUNT):
		var tile := MeshFactory.make_ground_tile(hood["ground"], hood["accent"])
		tile.position.z = -float(i) * TILE_LENGTH
		add_child(tile)
		ground_tiles.append(tile)
	for i in range(20):
		var z := -float(i) * 8.0
		for side in [-1, 1]:
			var node: MeshInstance3D
			if i % 4 == 2:
				node = MeshFactory.make_lamp()
			elif i % 4 == 3 and int(hood["id"]) != 3:
				node = MeshFactory.make_tree()
			else:
				node = MeshFactory.make_building(i * 7 + side + int(hood["id"]) * 100, hood["buildings"], hood["accent"])
				node.set_meta("kind", "building")
			node.position = Vector3(side * rng.randf_range(5.6, 8.5), 0, z)
			node.rotation.y = 0.0 if side < 0 else PI
			add_child(node)
			props.append({"node": node, "z": z})
	spawn_accum = 0.0
	spawn_gap = 15.0 - difficulty * 5.0

func apply_neighborhood(neighborhood: Dictionary) -> void:
	if neighborhood["id"] == hood["id"]:
		return
	hood = neighborhood
	for tile in ground_tiles:
		var g := GeoBuilder.new()
		g.box(Vector3(0, -0.16, -15), Vector3(8.0, 0.3, 30.0), hood["ground"])
		g.box(Vector3(-1.1, 0.0, -15), Vector3(0.05, 0.02, 30.0), hood["accent"] * 0.5)
		g.box(Vector3(1.1, 0.0, -15), Vector3(0.05, 0.02, 30.0), hood["accent"] * 0.5)
		tile.mesh = g.commit()
	for p in props:
		var node: MeshInstance3D = p["node"]
		if node.get_meta("kind", "") == "building":
			node.queue_free()
			var b := MeshFactory.make_building(rng.randi(), hood["buildings"], hood["accent"])
			b.position = node.position
			b.set_meta("kind", "building")
			add_child(b)
			p["node"] = b
	neighborhood_changed.emit(hood)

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

func _coin_line(lane: int, z: float, count: int, height: float = 0.9) -> void:
	for i in range(count):
		var e := _add_entity(MeshFactory.make_coin(), "coin", lane, z - float(i) * 1.7, height)
		e["value"] = 1

func _arc(lane: int, z: float, count: int) -> void:
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var h := 0.9 + sin(t * PI) * 1.3
		var e := _add_entity(MeshFactory.make_coin(), "coin", lane, z - float(i) * 1.7, h)
		e["value"] = 1

func _spawn_pattern(z: float) -> void:
	var roll: int = rng.randi() % 100
	var lane: int = rng.randi() % 3
	if roll < 30:
		_coin_line(lane, z, rng.randi_range(5, 8))
	elif roll < 48:
		var obs: int = rng.randi() % 4
		var e := _add_entity(MeshFactory.make_obstacle(obs, hood["accent"]), "obstacle", lane, z)
		e["variant"] = obs
		var other := (lane + 1 + rng.randi() % 2) % 3
		_coin_line(other, z - 2.0, 4)
	elif roll < 66:
		var obs: int = rng.randi() % 2
		var e := _add_entity(MeshFactory.make_obstacle(obs, hood["accent"]), "obstacle", lane, z)
		e["variant"] = obs
		_arc(lane, z - 1.0, 5)
	elif roll < 76 and difficulty > 0.15:
		var v := MeshFactory.make_vehicle()
		var e := _add_entity(v, "vehicle", lane, z)
		e["value"] = 2
		e["drift"] = rng.randf_range(-0.55, 0.55)
		var other := (lane + 1) % 3
		_coin_line(other, z - 2.0, 4)
	elif roll < 84:
		_add_entity(MeshFactory.make_record(), "record", lane, z, 1.0)
		_coin_line(lane, z - 2.0, 4)
	elif roll < 90:
		_add_entity(MeshFactory.make_prize(), "prize", lane, z, 0.7)
		_coin_line((lane + 1) % 3, z - 2.0, 3)
	else:
		var kinds: Array = CharacterDefs.POWERUPS.keys()
		var kind: String = kinds[rng.randi() % kinds.size()]
		var e := _add_entity(MeshFactory.make_powerup(kind), "powerup", lane, z, 0.9)
		e["powerup"] = kind
		_coin_line(lane, z - 3.0, 3)

func update(delta: float, speed: float, player_x: float, player_y: float, sliding: bool, magnet_radius: float) -> Array:
	var events: Array = []
	var move := speed * delta
	spin += delta * 4.0
	for tile in ground_tiles:
		tile.position.z += move
		if tile.position.z > 20.0:
			tile.position.z -= GROUND_COUNT * TILE_LENGTH
	for p in props:
		p["z"] += move
		var node: MeshInstance3D = p["node"]
		node.position.z = p["z"]
		if p["z"] > 16.0:
			p["z"] -= 160.0
			node.position.z = p["z"]
	spawn_accum += move
	while spawn_accum >= spawn_gap:
		spawn_accum -= spawn_gap
		_spawn_pattern(-125.0)
		spawn_gap = 15.0 - difficulty * 5.0
	var keep: Array[Dictionary] = []
	for e in entities:
		var node: Node3D = e["node"]
		e["z"] += move
		node.position.z = e["z"]
		if e["type"] == "vehicle":
			var target: float = float(LANE_X[int(e["lane"])]) + float(e.get("drift", 0.0)) * sin(e["z"] * 0.06)
			node.position.x = lerpf(node.position.x, target, delta * 1.8)
			node.rotation.y = sin(e["z"] * 0.06) * 0.12
		elif e["type"] == "coin" or e["type"] == "record" or e["type"] == "powerup":
			node.rotation.y = spin
		elif e["type"] == "prize":
			node.rotation.y = spin * 0.5
		if magnet_radius > 0.0 and (e["type"] == "coin" or e["type"] == "record"):
			var dz: float = absf(e["z"])
			if dz < magnet_radius and not bool(e["hit"]):
				node.position.x = lerpf(node.position.x, player_x, delta * 6.0)
				node.position.z = lerpf(node.position.z, 0.0, delta * 3.0)
				e["z"] = node.position.z
		if not bool(e["hit"]) and absf(e["z"]) < 1.05:
			var dx: float = absf(node.position.x - player_x)
			if dx < 1.0:
				if e["type"] == "coin" or e["type"] == "record" or e["type"] == "prize" or e["type"] == "powerup":
					if player_y < 2.6:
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
						safe = player_y > 1.7
					if safe:
						if not bool(e["avoided"]):
							e["avoided"] = true
							events.append({"event": "dodge"})
					else:
						e["hit"] = true
						events.append({"event": "hit", "kind": e["type"]})
		if e["z"] > 14.0:
			node.queue_free()
		else:
			keep.append(e)
	entities = keep
	return events

func set_obstacle_variant(e: Dictionary, variant: int) -> void:
	e["variant"] = variant
