class_name MeshFactory
extends RefCounted

static var _material: StandardMaterial3D

static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 0.78
		_material.metallic = 0.08
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material

static func _mi(g: GeoBuilder) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = g.commit()
	m.material_override = material()
	m.cast_shadow = 0
	return m

static func make_character(id: int, rabbi: bool = false, outfit: Dictionary = {}) -> Node3D:
	var c := CharacterDefs.get_character(id)
	var coat: Color = c["coat"]
	var trim: Color = c["trim"]
	var hat_col: Color = Color(0.07, 0.07, 0.1)
	if not outfit.is_empty():
		coat = outfit.get("coat", coat)
		trim = outfit.get("trim", trim)
		hat_col = outfit.get("hat", hat_col)
	var skin: Color = c["skin"]
	var hair := Color(0.09, 0.07, 0.07)
	if rabbi:
		coat = Color(0.12, 0.13, 0.2)
		trim = Color(0.94, 0.93, 0.86)
		skin = Color(0.93, 0.76, 0.6)
	var root := Node3D.new()
	var body := GeoBuilder.new()
	body.box(Vector3(0, 0.95, 0), Vector3(0.64, 0.8, 0.4), coat)
	body.box(Vector3(0, 1.33, 0), Vector3(0.46, 0.14, 0.42), trim)
	body.box(Vector3(0, 0.56, 0), Vector3(0.68, 0.1, 0.43), trim)
	body.box(Vector3(0.2, 0.42, 0.22), Vector3(0.035, 0.52, 0.035), trim)
	body.box(Vector3(-0.2, 0.42, 0.22), Vector3(0.035, 0.52, 0.035), trim)
	body.sphere(Vector3(0, 1.58, 0), 0.23, 5, 9, skin)
	body.box(Vector3(0, 1.55, 0.23), Vector3(0.06, 0.06, 0.1), skin)
	body.box(Vector3(-0.1, 1.62, 0.21), Vector3(0.05, 0.035, 0.02), hair)
	body.box(Vector3(0.1, 1.62, 0.21), Vector3(0.05, 0.035, 0.02), hair)
	if bool(c["beard"]) or rabbi:
		var beard_col: Color = Color(0.95, 0.95, 0.92) if rabbi else hair
		body.sphere(Vector3(0, 1.45, 0.12), 0.17, 4, 8, beard_col, Vector3(1.0, 0.78, 0.55))
	var hat: int = int(c["hat"])
	if rabbi:
		hat = 0
	match hat:
		0:
			body.cylinder(Vector3(0, 1.8, 0), 0.31, 0.06, 10, hat_col)
			body.cylinder(Vector3(0, 1.94, 0), 0.21, 0.22, 10, hat_col)
		1:
			body.cylinder(Vector3(0, 1.79, 0), 0.36, 0.26, 10, Color(0.83, 0.78, 0.7))
			body.cylinder(Vector3(0, 1.94, 0), 0.24, 0.08, 10, Color(0.95, 0.92, 0.85))
		2:
			body.sphere(Vector3(0, 1.72, 0), 0.25, 3, 10, trim, Vector3(1, 0.48, 1))
		3:
			body.cylinder(Vector3(0, 1.78, 0), 0.3, 0.05, 10, Color(0.96, 0.95, 0.9))
			body.cylinder(Vector3(0, 1.88, 0), 0.2, 0.16, 10, Color(0.96, 0.95, 0.9))
		4:
			body.sphere(Vector3(0, 1.74, 0), 0.26, 3, 10, hat_col, Vector3(1, 0.35, 1))
	root.add_child(_mi(body))
	for side in [-1, 1]:
		var arm_g := GeoBuilder.new()
		arm_g.box(Vector3(0, -0.28, 0), Vector3(0.17, 0.58, 0.19), coat)
		arm_g.box(Vector3(0, -0.61, 0), Vector3(0.18, 0.17, 0.21), skin)
		var arm := _mi(arm_g)
		arm.position = Vector3(side * 0.41, 1.24, 0)
		root.add_child(arm)
		root.set_meta("arm_l" if side < 0 else "arm_r", arm)
		var leg_g := GeoBuilder.new()
		leg_g.box(Vector3(0, -0.29, 0), Vector3(0.22, 0.58, 0.24), Color(0.12, 0.12, 0.16))
		leg_g.box(Vector3(0, -0.59, 0.05), Vector3(0.24, 0.12, 0.36), Color(0.07, 0.07, 0.09))
		var leg := _mi(leg_g)
		leg.position = Vector3(side * 0.17, 0.58, 0)
		root.add_child(leg)
		root.set_meta("leg_l" if side < 0 else "leg_r", leg)
	if rabbi:
		root.scale = Vector3.ONE * 1.08
	return root

static func make_building(seed: int, palette: Array, accent: Color) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var h := rng.randf_range(5.0, 13.0)
	var w := rng.randf_range(2.6, 4.4)
	var col: Color = palette[rng.randi() % palette.size()]
	var g := GeoBuilder.new()
	g.box(Vector3(0, h * 0.5, 0), Vector3(w, h, w * 0.85), col)
	g.box(Vector3(0, h + 0.12, 0), Vector3(w + 0.2, 0.24, w * 0.85 + 0.2), accent * 0.55)
	var rows: int = mini(int(h / 1.7), 6)
	for r in range(rows):
		for cidx in range(3):
			if rng.randf() < 0.25:
				continue
			var x := (float(cidx) - 1.0) * w * 0.29
			var wc: Color = accent if rng.randf() < 0.45 else Color(0.1, 0.14, 0.24)
			g.box(Vector3(x, 1.4 + float(r) * 1.7, w * 0.43), Vector3(0.5, 0.7, 0.05), wc)
	return _mi(g)

static func make_obstacle(kind: int, accent: Color) -> MeshInstance3D:
	var g := GeoBuilder.new()
	match kind:
		0:
			g.box(Vector3(0, 0.3, 0), Vector3(1.9, 0.55, 0.35), Color(0.92, 0.55, 0.16))
			g.box(Vector3(0, 0.32, 0.19), Vector3(1.7, 0.18, 0.03), Color(0.15, 0.16, 0.2))
			g.box(Vector3(-0.6, 0.32, 0.2), Vector3(0.22, 0.2, 0.03), Color(1, 1, 0.9))
			g.box(Vector3(0.6, 0.32, 0.2), Vector3(0.22, 0.2, 0.03), Color(1, 1, 0.9))
		1:
			g.box(Vector3(-0.95, 0.8, 0), Vector3(0.16, 1.6, 0.2), Color(0.45, 0.47, 0.55))
			g.box(Vector3(0.95, 0.8, 0), Vector3(0.16, 1.6, 0.2), Color(0.45, 0.47, 0.55))
			g.box(Vector3(0, 1.62, 0), Vector3(2.05, 0.2, 0.25), accent)
		2:
			g.box(Vector3(0, 0.7, 0), Vector3(1.5, 1.4, 1.2), Color(0.42, 0.31, 0.22))
			g.box(Vector3(0, 1.42, 0), Vector3(1.6, 0.1, 1.3), Color(0.3, 0.22, 0.16))
		3:
			g.cylinder(Vector3(0, 0.45, 0), 0.65, 0.9, 9, Color(0.84, 0.68, 0.36))
			g.cylinder(Vector3(0, 0.92, 0), 0.62, 0.05, 9, Color(0.95, 0.8, 0.47))
		4:
			g.cone(Vector3(0, 0.45, 0), 0.45, 0.9, 9, Color(0.95, 0.45, 0.12))
			g.box(Vector3(0, 0.06, 0), Vector3(0.9, 0.12, 0.9), Color(0.2, 0.2, 0.22))
	return _mi(g)

static func make_vehicle() -> MeshInstance3D:
	var g := GeoBuilder.new()
	var blue := Color(0.1, 0.3, 0.52)
	var gold := Color(1.0, 0.8, 0.3)
	g.box(Vector3(0, 1.0, 0), Vector3(1.85, 1.35, 3.3), blue)
	g.box(Vector3(0, 1.72, 0), Vector3(1.95, 0.14, 3.4), gold)
	g.box(Vector3(0, 1.52, 1.66), Vector3(1.5, 0.42, 0.05), Color(0.55, 0.85, 1.0))
	g.box(Vector3(0.94, 1.32, 0), Vector3(0.05, 0.5, 2.3), Color(0.55, 0.85, 1.0))
	g.box(Vector3(-0.94, 1.32, 0), Vector3(0.05, 0.5, 2.3), Color(0.55, 0.85, 1.0))
	g.box(Vector3(0, 2.05, 0.5), Vector3(1.3, 0.55, 0.1), gold)
	g.box(Vector3(0, 2.05, 0.56), Vector3(0.16, 0.5, 0.04), blue)
	g.box(Vector3(0, 2.05, 0.56), Vector3(0.5, 0.16, 0.04), blue)
	for x in [-0.96, 0.96]:
		for z in [-1.05, 1.05]:
			g.cylinder(Vector3(x, 0.42, z), 0.42, 0.2, 9, Color(0.08, 0.08, 0.1), Vector3(0, 0, PI * 0.5))
			g.cylinder(Vector3(x + (0.12 if x > 0 else -0.12), 0.42, z), 0.2, 0.22, 8, Color(0.7, 0.7, 0.75), Vector3(0, 0, PI * 0.5))
	g.box(Vector3(-0.6, 0.85, 1.69), Vector3(0.3, 0.18, 0.06), Color(1.0, 0.96, 0.75))
	g.box(Vector3(0.6, 0.85, 1.69), Vector3(0.3, 0.18, 0.06), Color(1.0, 0.96, 0.75))
	return _mi(g)

static func make_coin() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3.ZERO, 0.32, 0.07, 12, Color(1.0, 0.78, 0.2), Vector3(PI * 0.5, 0, 0))
	g.cylinder(Vector3(0, 0, 0.041), 0.22, 0.02, 12, Color(1.0, 0.92, 0.5), Vector3(PI * 0.5, 0, 0))
	return _mi(g)

static func make_record() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3.ZERO, 0.36, 0.05, 14, Color(0.06, 0.06, 0.09), Vector3(PI * 0.5, 0, 0))
	g.cylinder(Vector3(0, 0, 0.035), 0.15, 0.02, 12, Color(0.95, 0.7, 0.25), Vector3(PI * 0.5, 0, 0))
	return _mi(g)

static func make_prize() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.box(Vector3(0, 0.3, 0), Vector3(0.6, 0.6, 0.6), Color(0.85, 0.2, 0.28))
	g.box(Vector3(0, 0.31, 0.32), Vector3(0.14, 0.62, 0.04), Color(1.0, 0.85, 0.35))
	g.box(Vector3(0, 0.62, 0), Vector3(0.14, 0.08, 0.64), Color(1.0, 0.85, 0.35))
	return _mi(g)

static func make_powerup(kind: String) -> MeshInstance3D:
	var col: Color = Color(0.4, 0.9, 1.0)
	match kind:
		"magnet": col = Color(0.95, 0.3, 0.35)
		"shield": col = Color(0.4, 0.75, 1.0)
		"boost": col = Color(0.5, 1.0, 0.6)
		"double": col = Color(1.0, 0.85, 0.3)
		"slow": col = Color(0.75, 0.5, 1.0)
	var g := GeoBuilder.new()
	g.sphere(Vector3(0, 0.42, 0), 0.33, 5, 9, col)
	g.cylinder(Vector3(0, 0.42, 0), 0.47, 0.06, 12, Color(1, 1, 1, 0))
	return _mi(g)

static func make_ground_tile(ground: Color, accent: Color) -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.box(Vector3(0, -0.16, -15), Vector3(8.0, 0.3, 30.0), ground)
	g.box(Vector3(-1.1, 0.0, -15), Vector3(0.05, 0.02, 30.0), accent * 0.5)
	g.box(Vector3(1.1, 0.0, -15), Vector3(0.05, 0.02, 30.0), accent * 0.5)
	g.box(Vector3(-3.7, 0.02, -15), Vector3(0.5, 0.08, 30.0), ground * 0.7)
	g.box(Vector3(3.7, 0.02, -15), Vector3(0.5, 0.08, 30.0), ground * 0.7)
	return _mi(g)

static func make_lamp() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3(0, 2.0, 0), 0.08, 4.0, 7, Color(0.2, 0.22, 0.28))
	g.box(Vector3(0, 4.05, 0), Vector3(0.55, 0.18, 0.55), Color(1.0, 0.9, 0.6))
	return _mi(g)

static func make_tree() -> MeshInstance3D:
	var g := GeoBuilder.new()
	g.cylinder(Vector3(0, 0.8, 0), 0.14, 1.6, 7, Color(0.35, 0.25, 0.16))
	g.cone(Vector3(0, 2.1, 0), 1.0, 2.2, 8, Color(0.16, 0.4, 0.25))
	g.cone(Vector3(0, 3.0, 0), 0.75, 1.6, 8, Color(0.2, 0.5, 0.3))
	return _mi(g)
