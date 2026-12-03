class_name GeoBuilder
extends RefCounted

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()

func _uv(p: Vector3) -> Vector2:
	return Vector2((p.x + p.z * 0.6) * 0.55, (p.y + p.z * 0.25) * 0.55)

func _put(p: Vector3, n: Vector3, c: Color) -> int:
	vertices.append(p)
	normals.append(n.normalized())
	colors.append(c)
	uvs.append(_uv(p))
	return vertices.size() - 1

func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color, n: Vector3 = Vector3.ZERO) -> void:
	var normal := n if n != Vector3.ZERO else (b - a).cross(c - a).normalized()
	var i0 := _put(a, normal, color)
	var i1 := _put(b, normal, color)
	var i2 := _put(c, normal, color)
	indices.append_array([i0, i1, i2])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, n: Vector3 = Vector3.ZERO) -> void:
	var normal := n if n != Vector3.ZERO else (b - a).cross(c - a).normalized()
	var i0 := _put(a, normal, color)
	var i1 := _put(b, normal, color)
	var i2 := _put(c, normal, color)
	var i3 := _put(d, normal, color)
	indices.append_array([i0, i1, i2, i0, i2, i3])

func box(center: Vector3, size: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(rot)
	var h := size * 0.5
	var pts := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z),
		Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z),
		Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)
	]
	for i in range(8):
		pts[i] = center + basis * pts[i]
	var faces := [
		[4, 5, 6, 7, Vector3.FORWARD], [1, 0, 3, 2, Vector3.BACK],
		[5, 1, 2, 6, Vector3.RIGHT], [0, 4, 7, 3, Vector3.LEFT],
		[7, 6, 2, 3, Vector3.UP], [0, 1, 5, 4, Vector3.DOWN]
	]
	for f in faces:
		var n: Vector3 = basis * f[4]
		quad(pts[f[0]], pts[f[1]], pts[f[2]], pts[f[3]], color, n)

func bevel_box(center: Vector3, size: Vector3, bevel: float, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var b := mini(bevel, mini(size.x, mini(size.y, size.z)) * 0.42)
	if b <= 0.001:
		box(center, size, color, rot)
		return
	var basis := Basis.from_euler(rot)
	var h := size * 0.5
	var ix := h.x - b
	var iy := h.y - b
	var iz := h.z - b
	var faces: Array = [
		[[Vector3(h.x, -iy, -iz), Vector3(h.x, iy, -iz), Vector3(h.x, iy, iz), Vector3(h.x, -iy, iz)], Vector3.RIGHT],
		[[Vector3(-h.x, -iy, iz), Vector3(-h.x, iy, iz), Vector3(-h.x, iy, -iz), Vector3(-h.x, -iy, -iz)], Vector3.LEFT],
		[[Vector3(-ix, h.y, -iz), Vector3(ix, h.y, -iz), Vector3(ix, h.y, iz), Vector3(-ix, h.y, iz)], Vector3.UP],
		[[Vector3(-ix, -h.y, iz), Vector3(ix, -h.y, iz), Vector3(ix, -h.y, -iz), Vector3(-ix, -h.y, -iz)], Vector3.DOWN],
		[[Vector3(-ix, -iy, h.z), Vector3(ix, -iy, h.z), Vector3(ix, iy, h.z), Vector3(-ix, iy, h.z)], Vector3.FORWARD],
		[[Vector3(ix, -iy, -h.z), Vector3(-ix, -iy, -h.z), Vector3(-ix, iy, -h.z), Vector3(ix, iy, -h.z)], Vector3.BACK]
	]
	var edge_list: Array = []
	for fi in range(faces.size()):
		var corners: Array = faces[fi][0]
		var n: Vector3 = faces[fi][1]
		var world: Array = []
		for p in corners:
			world.append(center + basis * p)
		quad(world[0], world[1], world[2], world[3], color, basis * n)
		for i in range(4):
			edge_list.append({"a": world[i], "b": world[(i + 1) % 4], "used": false})
	var edge_color := color * 0.9
	for i in range(edge_list.size()):
		if bool(edge_list[i]["used"]):
			continue
		var ei: Dictionary = edge_list[i]
		for j in range(i + 1, edge_list.size()):
			var ej: Dictionary = edge_list[j]
			if bool(ej["used"]):
				continue
			if (ei["a"] - ej["b"]).length() < 0.0001 and (ei["b"] - ej["a"]).length() < 0.0001:
				var n: Vector3 = (ei["b"] - ei["a"]).cross(ej["b"] - ej["a"]).normalized()
				quad(ei["a"], ei["b"], ej["a"], ej["b"], edge_color, n)
				ei["used"] = true
				ej["used"] = true
				break
	var corner_color := color * 0.82
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var c1 := center + basis * Vector3(sx * h.x, sy * iy, sz * iz)
				var c2 := center + basis * Vector3(sx * ix, sy * h.y, sz * iz)
				var c3 := center + basis * Vector3(sx * ix, sy * iy, sz * h.z)
				var n := (c2 - c1).cross(c3 - c1).normalized()
				triangle(c1, c2, c3, corner_color, n)

func cylinder(center: Vector3, radius: float, height: float, segments: int, color: Color, rot: Vector3 = Vector3.ZERO, top_color: Color = Color(1, 1, 1, 0)) -> void:
	var basis := Basis.from_euler(rot)
	var cap: Color = color if top_color.a <= 0.0 else top_color
	var half := height * 0.5
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := center + basis * Vector3(cos(a0) * radius, -half, sin(a0) * radius)
		var p1 := center + basis * Vector3(cos(a0) * radius, half, sin(a0) * radius)
		var p2 := center + basis * Vector3(cos(a1) * radius, half, sin(a1) * radius)
		var p3 := center + basis * Vector3(cos(a1) * radius, -half, sin(a1) * radius)
		var n := (basis * Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))).normalized()
		quad(p0, p1, p2, p3, color, n)
		triangle(center + basis * Vector3(0, half, 0), p1, p2, cap, basis * Vector3.UP)
		triangle(center + basis * Vector3(0, -half, 0), p3, p0, cap, basis * Vector3.DOWN)

func cone(center: Vector3, radius: float, height: float, segments: int, color: Color) -> void:
	var top := center + Vector3.UP * height * 0.5
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := center + Vector3(cos(a0) * radius, -height * 0.5, sin(a0) * radius)
		var p1 := center + Vector3(cos(a1) * radius, -height * 0.5, sin(a1) * radius)
		triangle(p0, p1, top, color)

func sphere(center: Vector3, radius: float, rings: int, segments: int, color: Color, scale: Vector3 = Vector3.ONE) -> void:
	for r in range(rings):
		var t0 := PI * float(r) / float(rings) - PI * 0.5
		var t1 := PI * float(r + 1) / float(rings) - PI * 0.5
		for s in range(segments):
			var a0 := TAU * float(s) / float(segments)
			var a1 := TAU * float(s + 1) / float(segments)
			var p00 := _sphere_point(t0, a0, center, radius, scale)
			var p01 := _sphere_point(t0, a1, center, radius, scale)
			var p10 := _sphere_point(t1, a0, center, radius, scale)
			var p11 := _sphere_point(t1, a1, center, radius, scale)
			quad(p00, p10, p11, p01, color, (p00 + p01 + p10 + p11) * 0.25 - center)

func _sphere_point(t: float, a: float, center: Vector3, radius: float, scale: Vector3) -> Vector3:
	var n := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
	return center + Vector3(n.x * scale.x, n.y * scale.y, n.z * scale.z) * radius

func commit() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
