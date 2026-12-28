class_name Kit
extends RefCounted
## Batches geometry per material, so a whole street becomes a handful of draw calls.

const TILE := 48.0
var tiles := {}            # tile -> {material -> SurfaceTool}
var tiled := false         # split by position, so whatever is out of view is never drawn

static func city() -> Kit:
	var k := Kit.new()
	k.tiled = true
	return k

func st(mat: Material, at: Vector3) -> SurfaceTool:
	var key := Vector2i(floori(at.x / TILE), floori(at.z / TILE)) if tiled else Vector2i.ZERO
	if not tiles.has(key):
		tiles[key] = {}
	var tools: Dictionary = tiles[key]
	if not tools.has(mat):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[mat] = s
	return tools[mat]

## Quad a-b-c-d around its edge. `n` is the outward normal; winding is chosen to match it.
func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col := Color.WHITE, uv := Rect2(0, 0, 1, 1)) -> void:
	var s := st(mat, a)
	var ua := uv.position
	var ub := uv.position + Vector2(uv.size.x, 0)
	var uc := uv.position + uv.size
	var ud := uv.position + Vector2(0, uv.size.y)
	var order := [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]
	if (c - a).cross(b - a).dot(n) < 0.0:
		order = [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]
	var t := (b - a).normalized()
	for v in order:
		s.set_normal(n)
		s.set_tangent(Plane(t, 1.0))
		s.set_color(col)
		s.set_uv(v[1])
		s.add_vertex(v[0])

## Box from a centre, size and orientation; UVs are in metres.
func box(mat: Material, at: Vector3, size: Vector3, col := Color.WHITE, basis := Basis.IDENTITY) -> void:
	var h := size * 0.5
	for f in [[0, 1, 2], [1, 0, 2], [2, 0, 1]]:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[f[0]] = sgn
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			if f[0] == 0:
				u[2] = h.z; v[1] = h.y
			elif f[0] == 1:
				u[0] = h.x; v[2] = h.z
			else:
				u[0] = h.x; v[1] = h.y
			var c := Vector3(n.x * h.x, n.y * h.y, n.z * h.z)
			quad(mat, at + basis * (c - u + v), at + basis * (c + u + v), at + basis * (c + u - v), at + basis * (c - u - v),
				basis * n, col, Rect2(0, 0, u.length() * 2.0, v.length() * 2.0))

func cylinder(mat: Material, a: Vector3, b: Vector3, r: float, col := Color.WHITE, sides := 10, caps := false) -> void:
	var axis := (b - a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	for i in sides:
		var p := TAU * i / sides
		var q := TAU * (i + 1) / sides
		var np := x * cos(p) + y * sin(p)
		var nq := x * cos(q) + y * sin(q)
		quad(mat, a + np * r, a + nq * r, b + nq * r, b + np * r, (np + nq).normalized(), col)
		if caps:
			quad(mat, b, b + np * r, b + nq * r, b, axis, col)
			quad(mat, a, a + np * r, a + nq * r, a, -axis, col)

## Horizontal polygon at height y, facing up or down.
func polygon(mat: Material, pts: PackedVector2Array, y: float, up := true, col := Color.WHITE) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		var a := pts[idx[i]]
		var b := pts[idx[i + 1]]
		var c := pts[idx[i + 2]]
		tri(mat, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3.UP if up else Vector3.DOWN, col, [a, b, c])

func tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, uvs := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	var s := st(mat, a)
	var order := [[a, uvs[0]], [b, uvs[1]], [c, uvs[2]]]
	if (c - a).cross(b - a).dot(n) < 0.0:
		order.reverse()
	for v in order:
		s.set_normal(n)
		s.set_tangent(Plane(Vector3.RIGHT, 1.0))
		s.set_color(col)
		s.set_uv(v[1])
		s.add_vertex(v[0])

## Side profile (z forward-negative, y up) swept across the width; `half` maps a height to a half-width.
func loft(mat: Material, profile: Array, half: Callable, col := Color.WHITE) -> void:
	var pts := PackedVector2Array(profile)
	var centre := Vector2.ZERO
	for p in pts:
		centre += p / pts.size()
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		var e := (q - p).normalized()
		var n2 := Vector2(e.y, -e.x)
		if n2.dot((p + q) * 0.5 - centre) < 0.0:
			n2 = -n2
		var hp: float = half.call(p.y)
		var hq: float = half.call(q.y)
		quad(mat, Vector3(-hp, p.y, p.x), Vector3(hp, p.y, p.x), Vector3(hq, q.y, q.x), Vector3(-hq, q.y, q.x), Vector3(0, n2.y, n2.x), col)
	var idx := Geometry2D.triangulate_polygon(pts)
	for sgn in [-1.0, 1.0]:
		for i in range(0, idx.size(), 3):
			var t := []
			for k in 3:
				var p := pts[idx[i + k]]
				t.append(Vector3(sgn * float(half.call(p.y)), p.y, p.x))
			var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
			if n.x * sgn < 0.0:
				n = -n
			tri(mat, t[0], t[1], t[2], n, col)

## Four corners with their own normals, for curved surfaces.
func patch(mat: Material, p: Array, n: Array, col: Color) -> void:
	var s := st(mat, p[0])
	var order := [0, 1, 2, 0, 2, 3]
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(n[0] + n[1] + n[2] + n[3]) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		s.set_normal(n[i])
		s.set_tangent(Plane(Vector3.RIGHT, 1.0))
		s.set_color(col)
		s.set_uv(Vector2.ZERO)
		s.add_vertex(p[i])

## Smooth bodywork: rounded sections joined along z. Each section is [z, half width, bottom, top, corner radius].
func hull(mat: Material, sections: Array, col: Color, lean := 0.0) -> void:
	var rings := []
	for q in sections:
		var ring := []
		var r: float = minf(q[4], minf(q[1], (q[3] - q[2]) * 0.5) * 0.98)
		for c in [[1, 1, 0.0], [-1, 1, PI * 0.5], [-1, -1, PI], [1, -1, PI * 1.5]]:
			for i in 6:
				var a: float = c[2] + PI * 0.5 * i / 5.0
				var y: float = (q[3] - r if c[1] > 0 else q[2] + r) + sin(a) * r
				var x: float = c[0] * (q[1] - r) + cos(a) * r
				ring.append(Vector3(x * (1.0 - lean * (y - q[2]) / (q[3] - q[2])), y, q[0]))
		rings.append(ring)
	var count: int = rings[0].size()
	var normals := []
	for i in rings.size():
		var row := []
		for j in count:
			var u: Vector3 = rings[mini(i + 1, rings.size() - 1)][j] - rings[maxi(i - 1, 0)][j]
			var v: Vector3 = rings[i][(j + 1) % count] - rings[i][(j - 1 + count) % count]
			var n := u.cross(v).normalized()
			var out: Vector3 = rings[i][j] - Vector3(0, (sections[i][2] + sections[i][3]) * 0.5, sections[i][0])
			row.append(n if n.dot(out) > 0.0 else -n)
		normals.append(row)
	for i in rings.size() - 1:
		for j in count:
			var m := (j + 1) % count
			patch(mat, [rings[i][j], rings[i][m], rings[i + 1][m], rings[i + 1][j]], [normals[i][j], normals[i][m], normals[i + 1][m], normals[i + 1][j]], col)
	for e in [0, rings.size() - 1]:
		var mid := Vector3(0, (sections[e][2] + sections[e][3]) * 0.5, sections[e][0])
		var n := Vector3.FORWARD if e == 0 else Vector3.BACK
		for j in count:
			tri(mat, mid, rings[e][j], rings[e][(j + 1) % count], n, col)

## Part of a ring standing in the y-z plane: tyres, wheel-arch lips.
func arc(mat: Material, c: Vector3, radius: float, thick: float, wide: float, from: float, to: float, col: Color, steps := 24) -> void:
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		for j in 8:
			var p := []
			var n := []
			for e in [[a, j], [b, j], [b, j + 1], [a, j + 1]]:
				var t: float = TAU * e[1] / 8.0
				var spoke := Vector3(0, sin(e[0]), cos(e[0]))
				p.append(c + spoke * (radius + cos(t) * thick) + Vector3(sin(t) * wide, 0, 0))
				n.append((spoke * cos(t) + Vector3(sin(t), 0, 0)).normalized())
			patch(mat, p, n, col)

func mesh(key := Vector2i.ZERO) -> ArrayMesh:
	var m := ArrayMesh.new()
	for mat in tiles.get(key, {}):
		tiles[key][mat].index()
		tiles[key][mat].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, mat)
	return m

## Adds one mesh per tile and returns them.
func place(parent: Node3D, shadows := true, reach := 0.0) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for key in tiles:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh(key)
		mi.visibility_range_end = reach
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		out.append(mi)
	return out
