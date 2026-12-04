class_name MeshFactory
extends RefCounted

const TILE_LENGTH := 25.0

static var _material: StandardMaterial3D
static var _glow_material: StandardMaterial3D

static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 0.72
		_material.metallic = 0.12
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if ResourceLoader.exists("res://assets/textures/detail_albedo.png"):
			_material.albedo_texture = load("res://assets/textures/detail_albedo.png")
			_material.normal_texture = load("res://assets/textures/detail_normal.png")
			_material.uv1_scale = Vector3(1.1, 1.1, 1.1)
			_material.normal_scale = 0.12
	return _material

static func glow_material() -> StandardMaterial3D:
	if _glow_material == null:
		_glow_material = StandardMaterial3D.new()
		_glow_material.vertex_color_use_as_albedo = true
		_glow_material.roughness = 0.35
		_glow_material.metallic = 0.55
		_glow_material.emission_enabled = true
		_glow_material.emission = Color(0.35, 0.3, 0.15)
		_glow_material.emission_energy_multiplier = 0.7
	return _glow_material

static func _mi(g: GeoBuilder, glow: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = g.commit()
	m.material_override = glow_material() if glow else material()
	m.cast_shadow = 1 if glow == false else 0
	return m

static func _sign_sprite(path: String, width: float, pos: Vector3) -> Sprite3D:
	var s := Sprite3D.new()
	if ResourceLoader.exists(path):
		s.texture = load(path)
	s.pixel_size = width / 512.0
	s.position = pos
	s.cast_shadow = 0
	return s

static func _star(g: GeoBuilder, center: Vector3, size: float, color: Color) -> void:
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var p := center + Vector3(cos(a) * size * 0.5, sin(a) * size * 0.5, 0)
		g.box(p, Vector3(size * 0.42, size * 0.12, 0.05), color, Vector3(0, 0, a))
		g.box(p, Vector3(size * 0.12, size * 0.42, 0.05), color, Vector3(0, 0, a))

static func make_character(id: int, rabbi: bool = false, outfit: Dictionary = {}) -> Node3D:
	var c := CharacterDefs.get_character(id)
	var coat: Color = c["coat"]
	var trim: Color = c["trim"]
	var hat_col: Color = Color(0.06, 0.07, 0.1)
	if not outfit.is_empty():
		coat = outfit.get("coat", coat)
		trim = outfit.get("trim", trim)
		hat_col = outfit.get("hat", hat_col)
	var skin: Color = c["skin"]
	var hair := Color(0.09, 0.065, 0.06)
	if rabbi:
		coat = Color(0.1, 0.11, 0.19)
		trim = Color(0.96, 0.95, 0.88)
		skin = Color(0.93, 0.76, 0.6)
	var root := Node3D.new()
	var body := GeoBuilder.new()
	body.box(Vector3(0, 0.94, 0), Vector3(0.66, 0.78, 0.42), coat)
	body.box(Vector3(-0.2, 0.56, -0.05), Vector3(0.24, 0.44, 0.36), coat * 0.88)
	body.box(Vector3(0.2, 0.56, -0.05), Vector3(0.24, 0.44, 0.36), coat * 0.88)
	body.bevel_box(Vector3(0, 0.58, 0), Vector3(0.7, 0.11, 0.45), 0.025, Color(0.09, 0.09, 0.13))
	body.box(Vector3(0, 0.58, 0.24), Vector3(0.13, 0.13, 0.04), trim)
	body.box(Vector3(-0.1, 1.2, 0.22), Vector3(0.17, 0.42, 0.04), Color(0.95, 0.93, 0.86))
	body.box(Vector3(0.1, 1.2, 0.22), Vector3(0.17, 0.42, 0.04), Color(0.95, 0.93, 0.86))
	body.box(Vector3(0, 1.34, 0), Vector3(0.48, 0.13, 0.46), trim)
	body.box(Vector3(-0.18, 1.05, 0.22), Vector3(0.06, 0.3, 0.05), trim)
	body.box(Vector3(0.18, 1.05, 0.22), Vector3(0.06, 0.3, 0.05), trim)
	body.box(Vector3(-0.18, 0.89, 0.25), Vector3(0.1, 0.05, 0.08), trim * 0.9)
	body.box(Vector3(0.18, 0.89, 0.25), Vector3(0.1, 0.05, 0.08), trim * 0.9)
	body.box(Vector3(0, 0.9, 0.23), Vector3(0.035, 0.35, 0.03), trim)
	body.box(Vector3(0, 1.02, 0.23), Vector3(0.04, 0.04, 0.03), trim)
	body.box(Vector3(0, 0.78, 0.23), Vector3(0.04, 0.04, 0.03), trim)
	body.sphere(Vector3(0, 1.6, 0), 0.24, 6, 11, skin)
	body.sphere(Vector3(-0.24, 1.58, 0), 0.07, 4, 7, skin)
	body.sphere(Vector3(0.24, 1.58, 0), 0.07, 4, 7, skin)
	body.box(Vector3(0, 1.56, 0.24), Vector3(0.07, 0.07, 0.13), skin)
	body.box(Vector3(-0.1, 1.65, 0.215), Vector3(0.075, 0.045, 0.025), Color(0.98, 0.98, 0.95))
	body.box(Vector3(0.1, 1.65, 0.215), Vector3(0.075, 0.045, 0.025), Color(0.98, 0.98, 0.95))
	body.box(Vector3(-0.1, 1.65, 0.23), Vector3(0.03, 0.035, 0.02), Color(0.12, 0.08, 0.07))
	body.box(Vector3(0.1, 1.65, 0.23), Vector3(0.03, 0.035, 0.02), Color(0.12, 0.08, 0.07))
	body.box(Vector3(-0.1, 1.72, 0.21), Vector3(0.09, 0.025, 0.02), hair)
	body.box(Vector3(0.1, 1.72, 0.21), Vector3(0.09, 0.025, 0.02), hair)
	if bool(c["beard"]) or rabbi:
		var beard_col: Color = Color(0.96, 0.96, 0.93) if rabbi else hair
		body.sphere(Vector3(0, 1.46, 0.13), 0.18, 5, 9, beard_col, Vector3(1.0, 0.85, 0.6))
		body.box(Vector3(0, 1.4, 0.27), Vector3(0.1, 0.1, 0.04), skin)
		for i in range(3):
			body.box(Vector3((float(i) - 1.0) * 0.1, 1.34, 0.26), Vector3(0.025, 0.18, 0.025), beard_col)
	for side in [-1, 1]:
		body.sphere(Vector3(side * 0.22, 1.53, 0.06), 0.055, 4, 7, hair, Vector3(0.7, 1.6, 1.0))
	body.sphere(Vector3(0, 1.58, -0.17), 0.22, 5, 9, hair, Vector3(1, 1, 0.55))
	body.box(Vector3(0, 1.08, -0.22), Vector3(0.5, 0.62, 0.04), coat * 1.08)
	body.box(Vector3(0, 1.38, -0.23), Vector3(0.52, 0.07, 0.05), trim * 1.05)
	body.box(Vector3(0, 0.62, -0.23), Vector3(0.6, 0.09, 0.05), trim * 0.85)
	for side in [-1, 1]:
		body.box(Vector3(side * 0.19, 0.44, -0.25), Vector3(0.04, 0.5, 0.04), trim)
		body.box(Vector3(side * 0.19, 0.44, -0.27), Vector3(0.09, 0.05, 0.05), trim * 0.9)
	var hat: int = int(c["hat"])
	if rabbi:
		hat = 0
	match hat:
		0:
			body.cylinder(Vector3(0, 1.81, 0), 0.33, 0.07, 12, hat_col)
			body.cylinder(Vector3(0, 1.96, 0), 0.22, 0.24, 12, hat_col)
			body.cylinder(Vector3(0, 1.85, 0), 0.225, 0.045, 12, trim * 0.55)
		1:
			body.cylinder(Vector3(0, 1.8, 0), 0.37, 0.28, 12, Color(0.84, 0.79, 0.71))
			body.cylinder(Vector3(0, 1.96, 0), 0.26, 0.09, 12, Color(0.96, 0.93, 0.86))
			body.cylinder(Vector3(0, 1.7, 0), 0.38, 0.06, 12, trim * 0.7)
		2:
			body.sphere(Vector3(0, 1.76, 0), 0.27, 4, 12, trim, Vector3(1, 0.42, 1))
			body.cylinder(Vector3(0, 1.72, 0), 0.27, 0.03, 12, trim * 0.7)
		3:
			body.cylinder(Vector3(0, 1.8, 0), 0.32, 0.05, 12, Color(0.97, 0.96, 0.91))
			body.cylinder(Vector3(0, 1.9, 0), 0.21, 0.18, 12, Color(0.97, 0.96, 0.91))
			body.cylinder(Vector3(0, 1.83, 0), 0.213, 0.03, 12, trim)
		4:
			body.sphere(Vector3(0, 1.77, 0), 0.28, 4, 12, hat_col, Vector3(1, 0.32, 1))
			body.box(Vector3(0, 1.73, 0.24), Vector3(0.2, 0.04, 0.05), trim)
	root.add_child(_mi(body))
	for side in [-1, 1]:
		var arm_g := GeoBuilder.new()
		arm_g.box(Vector3(0, -0.28, 0), Vector3(0.19, 0.58, 0.21), coat)
		arm_g.box(Vector3(0, -0.6, 0), Vector3(0.2, 0.18, 0.22), skin)
		arm_g.box(Vector3(0, -0.05, 0.11), Vector3(0.2, 0.05, 0.03), trim)
		var arm := _mi(arm_g)
		arm.position = Vector3(side * 0.43, 1.24, 0)
		root.add_child(arm)
		root.set_meta("arm_l" if side < 0 else "arm_r", arm)
		var leg_g := GeoBuilder.new()
		leg_g.box(Vector3(0, -0.29, 0), Vector3(0.24, 0.58, 0.26), Color(0.13, 0.13, 0.18))
		leg_g.box(Vector3(0, -0.58, 0.06), Vector3(0.26, 0.13, 0.38), Color(0.07, 0.07, 0.1))
		leg_g.box(Vector3(0, -0.52, 0.18), Vector3(0.26, 0.04, 0.08), trim * 0.6)
		var leg := _mi(leg_g)
		leg.position = Vector3(side * 0.18, 0.58, 0)
		root.add_child(leg)
		root.set_meta("leg_l" if side < 0 else "leg_r", leg)
	if rabbi:
		root.scale = Vector3.ONE * 1.12
	return root

static func ground_tile_mesh(ground: Color, accent: Color) -> ArrayMesh:
	var g := GeoBuilder.new()
	g.box(Vector3(0, -0.15, 0), Vector3(8.4, 0.3, TILE_LENGTH), ground)
	for side in [-1, 1]:
		g.box(Vector3(side * 3.9, 0.07, 0), Vector3(0.5, 0.14, TILE_LENGTH), ground * 0.72)
		g.box(Vector3(side * 3.6, 0.055, 0), Vector3(0.08, 0.03, TILE_LENGTH), accent * 0.45)
	for lane in [-1.2, 1.2]:
		for i in range(9):
			g.box(Vector3(lane, 0.012, -10.0 + float(i) * 2.6), Vector3(0.07, 0.008, 1.2), accent * 0.55)
	for i in range(6):
		var z: float = -10.0 + float(i) * 4.0
		g.box(Vector3(-2.9, 0.011, z), Vector3(0.5, 0.006, 0.5), ground * 0.55)
		g.box(Vector3(2.9, 0.011, z + 1.5), Vector3(0.5, 0.006, 0.5), ground * 0.55)
	return g.commit()

static func make_ground_tile(ground: Color, accent: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ground_tile_mesh(ground, accent)
	m.material_override = material()
	m.cast_shadow = 0
	return m

static func make_building(seed: int, palette: Array, accent: Color) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var h := rng.randf_range(6.0, 15.0)
	var w := rng.randf_range(2.8, 4.6)
	var col: Color = palette[rng.randi() % palette.size()]
	var g := GeoBuilder.new()
	g.box(Vector3(0, h * 0.5, 0), Vector3(w, h, w * 0.85), col)
	g.box(Vector3(0, h + 0.18, 0), Vector3(w + 0.28, 0.36, w * 0.85 + 0.28), col * 0.75)
	g.box(Vector3(0, h + 0.42, 0), Vector3(w * 0.7, 0.12, w * 0.6), col * 0.6)
	g.box(Vector3(0, 0.9, w * 0.44), Vector3(0.9, 1.8, 0.1), Color(0.16, 0.13, 0.14))
	g.box(Vector3(0, 1.75, w * 0.48), Vector3(1.1, 0.12, 0.2), accent * 0.7)
	var rows: int = mini(int(h / 1.8), 7)
	for r in range(rows):
		for cidx in range(3):
			if rng.randf() < 0.18:
				continue
			var x := (float(cidx) - 1.0) * w * 0.3
			var lit: bool = rng.randf() < 0.5
			var wc: Color = accent if lit else Color(0.08, 0.12, 0.22)
			g.box(Vector3(x, 2.5 + float(r) * 1.8, w * 0.435), Vector3(0.55, 0.8, 0.06), wc)
			g.box(Vector3(x, 2.5 + float(r) * 1.8, w * 0.47), Vector3(0.65, 0.9, 0.03), col * 0.6)
			if r % 2 == 0:
				g.box(Vector3(x, 2.5 + float(r) * 1.8 + 0.42, w * 0.48), Vector3(0.7, 0.05, 0.06), accent * 0.8)
		if r < rows - 1:
			g.box(Vector3(0, 2.5 + float(r) * 1.8 + 0.98, w * 0.45), Vector3(w * 0.9, 0.09, 0.1), col * 0.55)
	if rng.randf() < 0.5:
		g.cylinder(Vector3(w * 0.25, h + 1.0, -w * 0.2), 0.5, 0.9, 8, col * 0.7)
	return _mi(g)

static func make_lamp() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3(0, 2.4, 0), 0.1, 4.8, 8, Color(0.17, 0.19, 0.25))
	g.box(Vector3(0, 0.15, 0), Vector3(0.45, 0.3, 0.45), Color(0.14, 0.15, 0.2))
	g.box(Vector3(0.25, 4.8, 0), Vector3(0.55, 0.09, 0.1), Color(0.17, 0.19, 0.25))
	g.box(Vector3(0.48, 4.62, 0), Vector3(0.35, 0.2, 0.35), Color(1.0, 0.9, 0.62))
	g.box(Vector3(0.48, 4.5, 0), Vector3(0.42, 0.06, 0.42), Color(0.2, 0.2, 0.24))
	return _mi(g, true)

static func make_tree() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3(0, 0.9, 0), 0.16, 1.8, 8, Color(0.34, 0.23, 0.14))
	g.cone(Vector3(0, 2.2, 0), 1.05, 2.3, 9, Color(0.13, 0.4, 0.24))
	g.cone(Vector3(0, 3.1, 0), 0.82, 1.8, 9, Color(0.18, 0.49, 0.28))
	g.cone(Vector3(0, 3.8, 0), 0.56, 1.2, 9, Color(0.23, 0.56, 0.32))
	return _mi(g)

static func make_bench() -> MeshInstance3D:
	var g := GeoBuilder.new()
	for i in range(3):
		g.box(Vector3(0, 0.65 + float(i) * 0.18, 0.02 * float(i)), Vector3(1.5, 0.1, 0.42), Color(0.55, 0.36, 0.2))
	for side in [-1, 1]:
		g.box(Vector3(side * 0.62, 0.34, 0), Vector3(0.1, 0.7, 0.5), Color(0.16, 0.18, 0.22))
		g.box(Vector3(side * 0.62, 0.9, -0.2), Vector3(0.1, 0.5, 0.1), Color(0.16, 0.18, 0.22))
	return _mi(g)

static func make_sign(hood: Dictionary, seed: int) -> MeshInstance3D:
	var g := GeoBuilder.new()
	var accent: Color = hood["accent"]
	g.cylinder(Vector3(0, 1.7, 0), 0.08, 3.4, 7, Color(0.2, 0.22, 0.28))
	g.box(Vector3(0, 3.1, 0), Vector3(1.7, 0.85, 0.12), Color(0.1, 0.26, 0.42))
	g.box(Vector3(0, 3.1, 0.07), Vector3(1.55, 0.7, 0.03), accent * 0.85)
	_star(g, Vector3(-0.55, 3.1, 0.1), 0.28, Color(0.1, 0.25, 0.4))
	for i in range(3):
		g.box(Vector3(0.1 + float(i) * 0.2, 3.1, 0.1), Vector3(0.09, 0.45, 0.03), Color(0.08, 0.2, 0.35))
	g.box(Vector3(0, 2.45, 0), Vector3(1.2, 0.12, 0.12), accent)
	var node := _mi(g, true)
	node.add_child(_sign_sprite("res://assets/art/hebrew_sign.png", 1.5, Vector3(0, 3.1, 0.12)))
	return node

static func make_obstacle(kind: int, accent: Color) -> MeshInstance3D:
	var g := GeoBuilder.new()
	match kind:
		0:
			g.box(Vector3(0, 0.32, 0), Vector3(2.0, 0.6, 0.4), Color(0.94, 0.55, 0.13))
			g.box(Vector3(0, 0.34, 0.22), Vector3(1.8, 0.22, 0.04), Color(0.12, 0.13, 0.18))
			for i in range(4):
				g.box(Vector3(-0.75 + float(i) * 0.5, 0.34, 0.25), Vector3(0.2, 0.24, 0.03), Color(1, 1, 0.9))
			for side in [-1, 1]:
				g.box(Vector3(side * 0.9, 0.32, 0.24), Vector3(0.12, 0.62, 0.12), Color(0.2, 0.2, 0.24))
		1:
			for side in [-1, 1]:
				g.box(Vector3(side * 1.0, 0.85, 0), Vector3(0.18, 1.7, 0.22), Color(0.42, 0.45, 0.52))
				g.box(Vector3(side * 1.0, 0.06, 0), Vector3(0.4, 0.12, 0.4), Color(0.2, 0.22, 0.26))
			g.box(Vector3(0, 1.65, 0), Vector3(2.2, 0.24, 0.3), accent)
			g.box(Vector3(0, 1.65, 0.17), Vector3(2.0, 0.1, 0.03), Color(1, 0.9, 0.4))
		2:
			g.box(Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.3), Color(0.5, 0.35, 0.22))
			for i in range(3):
				g.box(Vector3(0, 0.35 + float(i) * 0.45, 0.66), Vector3(1.5, 0.09, 0.05), Color(0.32, 0.22, 0.14))
			g.box(Vector3(0, 1.52, 0), Vector3(1.75, 0.12, 1.4), Color(0.3, 0.21, 0.14))
			_star(g, Vector3(0, 0.85, 0.68), 0.35, accent)
		3:
			g.cylinder(Vector3(0, 0.48, 0), 0.7, 0.95, 10, Color(0.84, 0.67, 0.35))
			g.cylinder(Vector3(0, 0.96, 0), 0.68, 0.06, 10, Color(0.95, 0.8, 0.45))
			for i in range(3):
				g.cylinder(Vector3(0, 0.2 + float(i) * 0.3, 0), 0.71, 0.05, 10, Color(0.7, 0.52, 0.26))
		4:
			g.cone(Vector3(0, 0.5, 0), 0.48, 1.0, 10, Color(0.96, 0.45, 0.1))
			g.cylinder(Vector3(0, 0.38, 0), 0.4, 0.12, 10, Color(1, 0.95, 0.85))
			g.box(Vector3(0, 0.06, 0), Vector3(1.0, 0.12, 1.0), Color(0.2, 0.2, 0.24))
	return _mi(g)

static func make_vehicle(accent: Color = Color(1, 0.8, 0.3)) -> MeshInstance3D:
	var g := GeoBuilder.new()
	var blue := Color(0.09, 0.29, 0.5)
	var gold: Color = accent
	g.bevel_box(Vector3(0, 1.05, 0), Vector3(2.0, 1.45, 3.6), 0.12, blue)
	g.box(Vector3(0, 1.82, 0), Vector3(2.1, 0.16, 3.75), gold)
	g.box(Vector3(0, 1.95, -0.3), Vector3(1.75, 0.5, 1.5), blue * 0.8)
	g.box(Vector3(0, 1.95, 1.15), Vector3(1.75, 0.35, 0.9), gold * 0.8)
	g.box(Vector3(1.02, 1.4, 0), Vector3(0.06, 0.65, 2.6), Color(0.55, 0.85, 1.0))
	g.box(Vector3(-1.02, 1.4, 0), Vector3(0.06, 0.65, 2.6), Color(0.55, 0.85, 1.0))
	g.box(Vector3(0, 1.42, 1.82), Vector3(1.6, 0.55, 0.06), Color(0.6, 0.88, 1.0))
	g.box(Vector3(0, 1.42, -1.82), Vector3(1.6, 0.55, 0.06), Color(0.45, 0.7, 0.9))
	g.box(Vector3(0, 2.35, 0.45), Vector3(1.5, 0.7, 0.14), gold)
	_star(g, Vector3(0, 2.35, 0.54), 0.42, blue)
	g.box(Vector3(0, 2.35, 0.57), Vector3(0.12, 0.45, 0.04), blue)
	g.box(Vector3(0, 2.35, 0.57), Vector3(0.45, 0.12, 0.04), blue)
	for side in [-1, 1]:
		g.box(Vector3(side * 1.06, 1.75, 1.4), Vector3(0.22, 0.18, 0.4), blue)
		g.box(Vector3(side * 0.62, 0.8, 1.83), Vector3(0.38, 0.2, 0.08), Color(1, 0.97, 0.78))
		g.box(Vector3(side * 0.62, 0.8, -1.83), Vector3(0.3, 0.16, 0.08), Color(0.9, 0.2, 0.15))
	g.box(Vector3(0, 0.62, 1.85), Vector3(2.05, 0.16, 0.16), Color(0.7, 0.72, 0.78))
	g.box(Vector3(0, 0.62, -1.85), Vector3(2.05, 0.16, 0.16), Color(0.7, 0.72, 0.78))
	g.box(Vector3(0, 2.72, -0.3), Vector3(0.5, 0.24, 0.3), Color(0.9, 0.2, 0.2))
	var body := _mi(g)
	var wheels: Array = []
	for x in [-1.02, 1.02]:
		for z in [-1.15, 1.15]:
			var wg := GeoBuilder.new()
			wg.cylinder(Vector3.ZERO, 0.43, 0.22, 10, Color(0.07, 0.07, 0.09))
			wg.cylinder(Vector3.ZERO, 0.2, 0.24, 9, Color(0.72, 0.74, 0.78))
			var wheel := _mi(wg)
			wheel.position = Vector3(x, 0.43, z)
			wheel.rotation.z = PI * 0.5
			body.add_child(wheel)
			wheels.append(wheel)
	body.set_meta("wheels", wheels)
	body.add_child(_sign_sprite("res://assets/art/tank_sign.png", 1.2, Vector3(0, 2.35, 0.64)))
	return body

static func make_coin() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3.ZERO, 0.34, 0.08, 14, Color(1.0, 0.76, 0.16), Vector3(PI * 0.5, 0, 0))
	g.cylinder(Vector3(0, 0, 0.05), 0.26, 0.03, 14, Color(1.0, 0.9, 0.42), Vector3(PI * 0.5, 0, 0))
	_star(g, Vector3(0, 0, 0.075), 0.2, Color(0.85, 0.55, 0.1))
	return _mi(g, true)

static func make_record() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3.ZERO, 0.38, 0.06, 16, Color(0.05, 0.05, 0.08), Vector3(PI * 0.5, 0, 0))
	for i in range(3):
		g.cylinder(Vector3(0, 0, 0.04 + float(i) * 0.005), 0.3 - float(i) * 0.06, 0.01, 16, Color(0.16, 0.15, 0.2), Vector3(PI * 0.5, 0, 0))
	g.cylinder(Vector3(0, 0, 0.06), 0.15, 0.02, 12, Color(0.96, 0.72, 0.24), Vector3(PI * 0.5, 0, 0))
	return _mi(g)

static func make_prize() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.box(Vector3(0, 0.3, 0), Vector3(0.65, 0.6, 0.65), Color(0.86, 0.17, 0.26))
	g.box(Vector3(0, 0.3, 0.34), Vector3(0.16, 0.62, 0.05), Color(1, 0.86, 0.35))
	g.box(Vector3(0, 0.62, 0), Vector3(0.16, 0.08, 0.68), Color(1, 0.86, 0.35))
	g.box(Vector3(0, 0.68, 0), Vector3(0.28, 0.18, 0.28), Color(1, 0.86, 0.35))
	return _mi(g, true)

static func make_powerup(kind: String) -> MeshInstance3D:
	var col: Color = Color(0.4, 0.9, 1.0)
	match kind:
		"magnet": col = Color(0.95, 0.3, 0.35)
		"shield": col = Color(0.4, 0.75, 1.0)
		"boost": col = Color(0.5, 1.0, 0.6)
		"double": col = Color(1.0, 0.85, 0.3)
		"slow": col = Color(0.75, 0.5, 1.0)
	var g := GeoBuilder.new()
	g.sphere(Vector3(0, 0.45, 0), 0.36, 6, 12, col)
	g.cylinder(Vector3(0, 0.45, 0), 0.52, 0.06, 14, Color(1, 1, 1, 0))
	_star(g, Vector3(0, 0.45, 0.36), 0.22, Color(1, 1, 1))
	return _mi(g, true)

static func make_bus(accent: Color = Color(1, 0.8, 0.3)) -> MeshInstance3D:
	var g := GeoBuilder.new()
	var cream := Color(0.92, 0.89, 0.78)
	var gold: Color = accent
	var glass := Color(0.35, 0.62, 0.82)
	g.bevel_box(Vector3(0, 1.55, 0), Vector3(2.45, 2.7, 8.2), 0.18, cream)
	g.box(Vector3(0, 0.45, 0), Vector3(2.5, 0.35, 8.3), Color(0.18, 0.2, 0.26))
	g.box(Vector3(0, 2.62, 0), Vector3(2.5, 0.16, 8.3), gold)
	g.box(Vector3(0, 1.2, 0), Vector3(2.5, 0.18, 8.35), gold)
	g.box(Vector3(1.24, 1.85, 0), Vector3(0.05, 0.85, 7.5), glass)
	g.box(Vector3(-1.24, 1.85, 0), Vector3(0.05, 0.85, 7.5), glass)
	for i in range(7):
		var z: float = -3.2 + float(i) * 1.05
		g.box(Vector3(1.27, 1.85, z), Vector3(0.04, 0.9, 0.06), cream)
		g.box(Vector3(-1.27, 1.85, z), Vector3(0.04, 0.9, 0.06), cream)
	g.box(Vector3(1.25, 1.2, 3.0), Vector3(0.05, 1.25, 1.1), Color(0.16, 0.22, 0.3))
	g.box(Vector3(1.28, 1.2, 3.0), Vector3(0.03, 1.0, 0.9), glass)
	g.box(Vector3(0, 2.15, 4.14), Vector3(1.9, 0.38, 0.06), Color(0.08, 0.18, 0.3))
	_star(g, Vector3(-0.6, 2.15, 4.2), 0.24, gold)
	for i in range(3):
		g.box(Vector3(0.15 + float(i) * 0.22, 2.15, 4.2), Vector3(0.1, 0.25, 0.04), gold)
	for side in [-1, 1]:
		g.box(Vector3(side * 0.85, 0.78, 4.16), Vector3(0.42, 0.22, 0.08), Color(1, 0.97, 0.78))
		g.box(Vector3(side * 0.85, 0.78, -4.16), Vector3(0.34, 0.18, 0.08), Color(0.9, 0.2, 0.15))
	g.box(Vector3(0, 0.35, 4.2), Vector3(2.3, 0.14, 0.16), Color(0.6, 0.62, 0.68))
	g.box(Vector3(0, 0.35, -4.2), Vector3(2.3, 0.14, 0.16), Color(0.6, 0.62, 0.68))
	g.box(Vector3(0, 2.72, 0), Vector3(1.4, 0.08, 4.2), gold)
	var body := _mi(g)
	var wheels: Array = []
	for x in [-1.2, 1.2]:
		for z in [-2.8, 2.8]:
			var wg := GeoBuilder.new()
			wg.cylinder(Vector3.ZERO, 0.5, 0.22, 10, Color(0.07, 0.07, 0.09))
			wg.cylinder(Vector3.ZERO, 0.24, 0.24, 9, Color(0.75, 0.77, 0.8))
			var w := _mi(wg)
			w.position = Vector3(x, 0.5, z)
			w.rotation.z = PI * 0.5
			body.add_child(w)
			wheels.append(w)
	body.set_meta("wheels", wheels)
	body.add_child(_sign_sprite("res://assets/art/bus_sign.png", 1.6, Vector3(0, 2.16, 4.3)))
	return body

static func make_arch(hood: Dictionary) -> MeshInstance3D:
	var g := GeoBuilder.new()
	var accent: Color = hood["accent"]
	var pillar := Color(0.16, 0.18, 0.26)
	for side in [-1, 1]:
		g.bevel_box(Vector3(side * 3.4, 2.3, 0), Vector3(0.45, 4.6, 0.5), 0.09, pillar)
		g.box(Vector3(side * 3.4, 0.18, 0), Vector3(0.7, 0.36, 0.8), accent * 0.6)
	g.bevel_box(Vector3(0, 4.85, 0), Vector3(7.3, 0.75, 0.65), 0.12, pillar)
	g.box(Vector3(0, 4.85, 0.35), Vector3(6.8, 0.45, 0.05), accent)
	_star(g, Vector3(-2.9, 4.85, 0.4), 0.28, pillar)
	_star(g, Vector3(2.9, 4.85, 0.4), 0.28, pillar)
	var node := _mi(g, true)
	node.add_child(_sign_sprite("res://assets/art/hebrew_sign.png", 4.6, Vector3(0, 4.85, 0.42)))
	return node

static func make_train(accent: Color = Color(1, 0.8, 0.3)) -> MeshInstance3D:
	var g := GeoBuilder.new()
	var steel := Color(0.58, 0.64, 0.72)
	var dark := Color(0.12, 0.16, 0.24)
	g.bevel_box(Vector3(0, 1.75, 0), Vector3(2.6, 2.9, 11.0), 0.2, steel)
	g.box(Vector3(0, 0.42, 0), Vector3(2.7, 0.3, 11.1), dark)
	g.box(Vector3(0, 3.08, 0), Vector3(2.7, 0.18, 11.1), accent)
	for side in [-1, 1]:
		g.box(Vector3(side * 1.32, 2.0, 0), Vector3(0.05, 0.8, 10.2), Color(0.3, 0.55, 0.78))
		for i in range(9):
			g.box(Vector3(side * 1.35, 2.0, -4.8 + float(i) * 1.2), Vector3(0.04, 0.85, 0.07), steel)
	g.box(Vector3(0, 2.0, 5.53), Vector3(2.0, 0.7, 0.06), Color(0.28, 0.52, 0.76))
	g.box(Vector3(0, 3.35, 0), Vector3(1.8, 0.18, 7.0), steel)
	for side in [-1, 1]:
		g.box(Vector3(side * 0.8, 0.7, 5.55), Vector3(0.4, 0.2, 0.08), Color(1, 0.96, 0.8))
	var node := _mi(g)
	node.add_child(_sign_sprite("res://assets/art/hebrew_sign.png", 2.2, Vector3(0, 2.0, 5.62)))
	return node

static func make_zipline() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3(0, 0, 0), 0.045, 16.0, 6, Color(0.85, 0.88, 0.92), Vector3(PI * 0.5, 0, 0))
	for z in [-6.0, 6.0]:
		g.box(Vector3(0, -0.35, z), Vector3(0.18, 0.7, 0.18), Color(0.2, 0.22, 0.28))
	var node := _mi(g, true)
	var handle := GeoBuilder.new()
	handle.box(Vector3(0, -0.35, 0), Vector3(0.7, 0.12, 0.12), Color(1.0, 0.8, 0.25))
	var h := _mi(handle, true)
	h.position = Vector3(0, 0, 0)
	node.add_child(h)
	return node
