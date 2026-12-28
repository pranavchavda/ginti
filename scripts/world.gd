class_name World
extends Node3D
## Andheri station (west), Bombay, monsoon 1992. Street lines, tracks and footprints come from
## OpenStreetMap with post-1992 structures removed; heights, facades and shops are invented.

const WIDTH := {primary = 9.5, secondary = 9.0, tertiary = 8.0, residential = 6.0, service = 4.5, pedestrian = 4.5}
const PAINTS := ["c9b48a", "b9a58c", "8fa79a", "c2927a", "a8a596", "9fb0b8", "cdbb74", "b5a7a0", "7f9a8e", "c7a99a"]
const SHOPS := [["न्यू प्रकाश स्टोअर्स", "NEW PRAKASH STORES"], ["शर्मिली साडी सेंटर", "SHARMILI SAREE CENTRE"], ["हॉटेल सागर किनारा", "HOTEL SAGAR KINARA"],
	["दवा बाजार मेडिकल", "DAWA BAZAAR MEDICAL"], ["रूपकला फोटो स्टुडिओ", "ROOPKALA PHOTO STUDIO"], ["गोल्डन टेलर्स", "GOLDEN TAILORS"], ["STD ISD PCO", "एस टी डी"],
	["मिलन व्हिडिओ लायब्ररी", "MILAN VIDEO LIBRARY"], ["कॅफे नौरोज", "CAFE NAUROZ"], ["अपना वॉच हाऊस", "APNA WATCH HOUSE"], ["भारत इलेक्ट्रिकल्स", "BHARAT ELECTRICALS"], ["संगम पान शॉप", "SANGAM PAAN SHOP"]]
const SIGN_COLOURS := ["7c1712", "123a63", "14513a", "b98a12", "4b1c4f", "1d1d1d"]

var map: Dictionary
var rng := RandomNumberGenerator.new()
var roads: Array[Dictionary] = []      # {pts, half, kind, name}
var lamps: Array[Vector3] = []
var font: Font
var waiting := []                    # [position, facing] for people standing about
var found := {}                      # landmark shops already placed on a wall

func build() -> void:
	rng.seed = 1992
	font = load("res://fonts/NotoSansDevanagari-Bold.ttf")
	map = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	for r in map.roads:
		var pts := _pts(r.p)
		roads.append({pts = pts, half = WIDTH.get(r.kind, 5.0) * 0.5, kind = r.kind, name = r.name})
	_ground()
	_railway()
	_station()
	_infill()
	_buildings()
	_street_furniture()
	_train()
	_bazaar()
	Landmarks.food(self)
	Landmarks.stops(self)
	Landmarks.memories(self)
	for name in found:
		Landmarks.shop(self, name, found[name][0], found[name][1])
	for name in Landmarks.SHOPS:
		if not found.has(name):
			push_error("no wall for landmark shop: " + name)

func _pts(raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in raw:
		out.append(Vector2(p[0], p[1]))
	return out

func road_gap(p: Vector2, skip := -1) -> float:
	var best := INF
	for i in roads.size():
		if i == skip:
			continue
		var pts: PackedVector2Array = roads[i].pts
		for j in pts.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[j], pts[j + 1])) - float(roads[i].half))
	return best

func _solid(size: Vector3, at: Vector3, basis := Basis.IDENTITY) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.transform = Transform3D(basis, at)
	b.add_child(c)
	add_child(b)

func _collide(mi: MeshInstance3D) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = mi.mesh.create_trimesh_shape()
	b.add_child(c)
	mi.add_child(b)

func _ground() -> void:
	_solid(Vector3(1600, 2, 1600), Vector3(0, -1, 0))
	var k := Kit.city()
	var pave := Mats.scanned(Mats.WET, "concrete_pavement", {scale = 0.33, puddles = 0.55, tint = Color(0.72, 0.68, 0.62)})
	k.quad(pave, Vector3(-800, 0, -800), Vector3(800, 0, -800), Vector3(800, 0, 800), Vector3(-800, 0, 800), Vector3.UP)
	var tar := Mats.scanned(Mats.WET, "asphalt_02", {scale = 0.22, puddles = 1.0, tint = Color(0.55, 0.55, 0.57)})
	var kerb := Mats.plain(0.7)
	for i in roads.size():
		var pts: PackedVector2Array = roads[i].pts
		var h: float = roads[i].half
		var y := 0.02 + 0.0015 * i
		for j in pts.size() - 1:
			var d := (pts[j + 1] - pts[j]).normalized()
			var n0 := _mitre(pts, j) * h
			var n1 := _mitre(pts, j + 1) * h
			var a := pts[j]
			var b := pts[j + 1]
			k.quad(tar, Vector3(a.x - n0.x, y, a.y - n0.y), Vector3(a.x + n0.x, y, a.y + n0.y), Vector3(b.x + n1.x, y, b.y + n1.y), Vector3(b.x - n1.x, y, b.y - n1.y), Vector3.UP)
			# painted kerbstones, black and yellow, wherever no other road joins
			var side := Vector2(-d.y, d.x)
			var length := a.distance_to(b)
			for s in [-1.0, 1.0]:
				var t := 0.5
				while t < length:
					var p: Vector2 = a + d * t + side * s * (h + 0.12)
					if maxf(absf(p.x), absf(p.y)) < 260.0 and road_gap(p, i) > 0.3:
						k.box(kerb, Vector3(p.x, 0.08, p.y), Vector3(0.22, 0.18, 0.96), Color("b9962a") if int(t) % 2 == 0 else Color("22221f"), Basis(Vector3.UP, atan2(d.x, d.y)))
					t += 1.0
	k.place(self, false)

func _mitre(pts: PackedVector2Array, i: int) -> Vector2:
	var a := (pts[i] - pts[maxi(i - 1, 0)]).normalized()
	var b := (pts[mini(i + 1, pts.size() - 1)] - pts[i]).normalized()
	var d := (a + b).normalized()
	return Vector2(-d.y, d.x)

func _railway() -> void:
	var k := Kit.city()
	var stones := Mats.textured("gravel_stones", 0.5)
	var steel := Mats.plain(0.25, 0.9)
	var rust := Mats.plain(0.8)
	var sleepers: Array[Transform3D] = []
	for r in map.rails:
		var pts := _pts(r)
		for j in pts.size() - 1:
			var a := pts[j]
			var b := pts[j + 1]
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x)
			var rot := Basis(Vector3.UP, atan2(d.x, d.y))
			var mid := (a + b) * 0.5
			var length := a.distance_to(b)
			var w := n * 2.6
			k.quad(stones, Vector3(a.x - w.x, 0.05, a.y - w.y), Vector3(a.x + w.x, 0.05, a.y + w.y), Vector3(b.x + w.x, 0.05, b.y + w.y), Vector3(b.x - w.x, 0.05, b.y - w.y), Vector3.UP, Color("6d5f52"), Rect2(0, 0, 5.2, length))
			for s in [-0.838, 0.838]:
				k.box(rust, Vector3(mid.x + n.x * s, 0.17, mid.y + n.y * s), Vector3(0.12, 0.14, length), Color("3b2418"), rot)
				k.box(steel, Vector3(mid.x + n.x * s, 0.25, mid.y + n.y * s), Vector3(0.07, 0.03, length), Color("9a9a98"), rot)
			k.box(rust, Vector3(mid.x, 5.6, mid.y), Vector3(0.025, 0.025, length), Color("0c0c0c"), rot)
			k.box(rust, Vector3(mid.x, 6.5, mid.y), Vector3(0.03, 0.03, length), Color("0c0c0c"), rot)
			var t := 0.0
			while t < length:
				var p := a + d * t
				if absf(p.y) < 260.0:
					sleepers.append(Transform3D(rot, Vector3(p.x, 0.08, p.y)))
				t += 0.68
	var bar := BoxMesh.new()
	bar.size = Vector3(2.6, 0.12, 0.24)
	bar.material = Mats.plain(0.9, 0.0, 0.0, Color("3a332d"))
	_multi(bar, sleepers, [], 120.0)
	k.place(self, false)

## Many copies of one mesh, split into tiles so those out of view are skipped.
func _multi(mesh: Mesh, at: Array[Transform3D], colours: Array[Color] = [], reach := 0.0, shadows := false) -> void:
	var groups := {}
	for i in at.size():
		var key := Vector2i(floori(at[i].origin.x / Kit.TILE), floori(at[i].origin.z / Kit.TILE))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	for key in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not colours.is_empty()
		mm.mesh = mesh
		mm.instance_count = groups[key].size()
		var middle := Vector3((key.x + 0.5) * Kit.TILE, 0, (key.y + 0.5) * Kit.TILE)
		for n in groups[key].size():
			var tf: Transform3D = at[groups[key][n]]
			tf.origin -= middle
			mm.set_instance_transform(n, tf)
			if mm.use_colors:
				mm.set_instance_color(n, colours[groups[key][n]])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = middle
		mi.visibility_range_end = reach
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _station() -> void:
	var k := Kit.city()
	var top := Mats.scanned(Mats.WET, "concrete_pavement", {scale = 0.4, puddles = 0.35, tint = Color(0.8, 0.75, 0.68)})
	var wall := Mats.scanned(Mats.WALL, "grey_plaster_02")
	var tin := Mats.textured("corrugated_iron_02", 0.35)
	var iron := Mats.plain(0.55, 0.4)
	var green := Color("24483a")
	for raw in map.platforms:
		var pts := _pts(raw)
		var west := INF
		for p in pts:
			west = minf(west, p.x)
		if west > 150.0:
			continue
		k.polygon(top, pts, 0.95)
		var lo := INF
		var hi := -INF
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			lo = minf(lo, a.y)
			hi = maxf(hi, a.y)
			var n := Vector2((b - a).y, -(b - a).x).normalized()
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.1, pts):
				n = -n
			k.quad(wall, Vector3(a.x, 0.95, a.y), Vector3(b.x, 0.95, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3(n.x, 0, n.y), Color("a09a8c"), Rect2(0, 0, a.distance_to(b), 0.95))
		# canopy: a corrugated butterfly roof on green steel posts down the middle
		var z := maxf(lo + 12.0, -170.0)
		while z < minf(hi - 12.0, 130.0):
			var c0 := _slice(pts, z)
			var c1 := _slice(pts, z + 8.0)
			if c0 != Vector2.ZERO and c1 != Vector2.ZERO:
				var m0 := (c0.x + c0.y) * 0.5
				var m1 := (c1.x + c1.y) * 0.5
				var w := clampf((c0.y - c0.x) * 0.5 - 0.3, 1.5, 5.5)
				k.cylinder(iron, Vector3(m0, 0.95, z), Vector3(m0, 4.9, z), 0.10, green, 8)
				for s in [-1.0, 1.0]:
					k.cylinder(iron, Vector3(m0, 3.9, z), Vector3(m0 + s * w * 0.8, 5.05, z), 0.05, green, 6)
					for up in [true, false]:
						var nn := Vector3(-s * 0.1, 1, 0).normalized()
						k.quad(tin, Vector3(m0, 4.95, z), Vector3(m1, 4.95, z + 8), Vector3(m1 + s * w, 5.25, z + 8), Vector3(m0 + s * w, 5.25, z), nn if up else -nn, Color("8c8479"), Rect2(0, 0, 8, w))
				if int(z) % 3 == 0:
					k.box(Mats.plain(0.3, 0.0, 3.0, Color("cfe6d8")), Vector3(m0, 4.70, z + 4), Vector3(0.07, 0.07, 1.3))
					lamps.append(Vector3(m0, 4.4, z + 4))
			z += 8.0
	# west booking hall between the lane and platform 1
	var stone := Color("b7a27c")
	var hall := Vector3(20.0, 0, 20.0)
	k.box(wall, hall + Vector3(0, 5.4, 0), Vector3(6.5, 3.2, 34), stone)
	k.box(wall, hall + Vector3(2.9, 2.0, 0), Vector3(0.6, 4.0, 34), stone)
	k.box(wall, hall + Vector3(0, 7.2, 0), Vector3(7.3, 0.35, 34.8), Color("8d8371"))
	k.box(wall, hall + Vector3(-4.2, 3.85, 0), Vector3(2.4, 0.18, 30), Color("8d8371"))
	for i in 8:
		var z := -17.0 + i * 34.0 / 7.0
		k.box(wall, hall + Vector3(-2.95, 1.95, z), Vector3(0.6, 3.9, 0.6), stone)
		_solid(Vector3(0.6, 4, 0.6), hall + Vector3(-2.95, 2, z))
		if i < 7:
			var c := z + 17.0 / 7.0
			k.box(Mats.plain(0.2, 0.2), hall + Vector3(-3.27, 5.5, c), Vector3(0.04, 1.4, 1.7), Color("1b2224"))
			k.box(Mats.plain(0.7), hall + Vector3(-3.45, 6.35, c), Vector3(0.5, 0.08, 2.1), Color("7f7767"))
			k.box(Mats.plain(0.5), hall + Vector3(2.55, 1.9, c), Vector3(0.08, 1.5, 2.6), Color("3f2c1c"))
			k.box(Mats.plain(0.3, 0.0, 3.5, Color("ffe2b0")), hall + Vector3(-0.5, 3.7, c), Vector3(1.2, 0.05, 0.12))
			lamps.append(hall + Vector3(-1.2, 3.3, c))
	_solid(Vector3(0.6, 4, 34), hall + Vector3(2.9, 2, 0))
	k.place(self)
	_sign("अंधेरी", "ANDHERI", hall + Vector3(-4.0, 4.65, 0), Vector2(8.0, 1.25), Vector3.LEFT, Color("c99a18"), Color("14120c"))
	_sign("तिकीट घर", "BOOKING OFFICE", hall + Vector3(-3.5, 4.55, 12), Vector2(4.0, 0.8), Vector3.LEFT, Color("e8e2d0"), Color("7c1712"))
	_footbridge()

func _slice(pts: PackedVector2Array, z: float) -> Vector2:
	var xs := []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if (a.y <= z) != (b.y <= z):
			xs.append(lerpf(a.x, b.x, (z - a.y) / (b.y - a.y)))
	return Vector2(xs.min(), xs.max()) if xs.size() >= 2 else Vector2.ZERO

func _footbridge() -> void:
	var k := Kit.city()
	var iron := Mats.plain(0.6, 0.4)
	var green := Color("2c5444")
	var z := -72.0
	k.box(Mats.scanned(Mats.WALL, "grey_plaster_02"), Vector3(71, 7.2, z), Vector3(108, 0.3, 4.2), Color("8b8679"))
	k.box(Mats.textured("corrugated_iron_02", 0.35), Vector3(71, 10.2, z), Vector3(108, 0.08, 4.8), Color("7d766c"))
	for s in [-2.0, 2.0]:
		for y in [7.5, 8.6]:
			k.box(iron, Vector3(71, y, z + s), Vector3(108, 0.12, 0.1), green)
		for i in 54:
			var x := 17.0 + i * 2.0
			k.cylinder(iron, Vector3(x, 7.3, z + s), Vector3(x, 10.2, z + s), 0.05, green, 5)
			k.cylinder(iron, Vector3(x, 7.5, z + s), Vector3(x + 2, 8.6, z + s), 0.035, green, 4)
	for x in [18.0, 24.0, 47.0, 66.0, 86.0, 124.0]:
		for s in [-1.7, 1.7]:
			k.cylinder(iron, Vector3(x, 0, z + s), Vector3(x, 7.1, z + s), 0.16, green, 8)
	k.place(self)

func _sign(big: String, small: String, at: Vector3, size: Vector2, facing: Vector3, ground: Color, ink: Color) -> void:
	var root := Node3D.new()
	root.position = at
	root.basis = Basis(Vector3.UP, atan2(facing.x, facing.z))
	add_child(root)
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.12)
	bm.material = Mats.plain(0.5, 0.1, 0.0, ground)
	board.mesh = bm
	board.visibility_range_end = 160.0
	root.add_child(board)
	for row in [[big, 0.20, 0.50], [small, -0.27, 0.27]]:
		var l := Label3D.new()
		l.text = row[0]
		l.font = font
		l.font_size = 64
		l.outline_size = 0
		l.modulate = ink
		l.shaded = true
		l.double_sided = false
		var want: float = size.y * row[2]
		var natural := font.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		l.pixel_size = minf(want / 64.0, size.x * 0.92 / natural)
		l.position = Vector3(0, size.y * row[1], 0.075)
		l.visibility_range_end = 90.0
		root.add_child(l)

## The map only has some of the buildings; the real street wall is continuous. Fill the gaps with
## narrow shop-houses wherever a plot fits between roads, tracks and mapped footprints.
func _infill() -> void:
	# the depot yard, with its way out to S.V. Road, stays open
	var taken: Array[PackedVector2Array] = [PackedVector2Array([Vector2(-60, -60), Vector2(3, -41), Vector2(-9, 12), Vector2(-52, 9), Vector2(-47, -20), Vector2(-56, -40), Vector2(-74, -40), Vector2(-74, -50)])]
	for b in map.buildings:
		taken.append(_pts(b.p))
	for i in roads.size():
		var pts: PackedVector2Array = roads[i].pts
		if roads[i].kind == "service":
			continue
		for s in [-1.0, 1.0]:
			var run := 3.0
			for j in pts.size() - 1:
				var d := (pts[j + 1] - pts[j]).normalized()
				var n: Vector2 = Vector2(-d.y, d.x) * s
				var length := pts[j].distance_to(pts[j + 1])
				while run < length:
					var w := rng.randf_range(8.0, 15.0)
					var deep := rng.randf_range(8.0, 13.0)
					var near := float(roads[i].half) + 3.4
					var a: Vector2 = pts[j] + d * run + n * near
					var plot := PackedVector2Array([a, a + d * w, a + d * w + n * deep, a + n * deep])
					var mid: Vector2 = a + d * w * 0.5 + n * deep * 0.5
					var ok: bool = mid.length() < 300.0 and not (mid.x > 1.0 and mid.x < 122.0 and absf(mid.y) < 300.0) and not Rect2(-26, -46, 40, 60).has_point(mid)
					if ok:
						for q in [plot[0], plot[1], plot[2], plot[3], mid, (plot[0] + plot[1]) * 0.5, (plot[2] + plot[3]) * 0.5]:
							if road_gap(q) < 2.2:
								ok = false
								break
					if ok:
						for t in taken:
							if t[0].distance_to(mid) < 70.0 and not Geometry2D.intersect_polygons(t, plot).is_empty():
								ok = false
								break
					if ok:
						taken.append(plot)
						map.buildings.append({p = [[plot[0].x, plot[0].y], [plot[1].x, plot[1].y], [plot[2].x, plot[2].y], [plot[3].x, plot[3].y]]})
						run += w + (0.0 if rng.randf() < 0.75 else 2.0)
					else:
						run += 2.0
				run -= length

## A suburban electric train standing at the platform. Its colours are a placeholder until sourced.
func _train() -> void:
	var k := Kit.city()
	var line := PackedVector2Array()
	var best := INF
	for r in map.rails:
		var pts := _pts(r)
		var c := _slice_line(pts, 0.0)
		if c < best and c > 45.0 and _slice_line(pts, -150.0) < INF and _slice_line(pts, 60.0) < INF:
			best = c
			line = pts
	if line.is_empty():
		return
	var maroon := Color("5a2a22")
	var cream := Color("c8b48a")
	var paint := Mats.plain(0.5, 0.1)
	for car in 9:
		var z0 := 60.0 - car * 21.0
		var p := Vector2(_slice_line(line, z0), z0)
		var q := Vector2(_slice_line(line, z0 - 20.2), z0 - 20.2)
		var d := (q - p).normalized()
		var rot := Basis(Vector3.UP, atan2(d.x, d.y))
		var at := Vector3((p.x + q.x) * 0.5, 0, (p.y + q.y) * 0.5)
		k.box(paint, at + Vector3(0, 1.75, 0), Vector3(3.2, 1.3, 20.2), maroon, rot)
		k.box(paint, at + Vector3(0, 3.55, 0), Vector3(3.2, 0.65, 20.2), cream, rot)
		k.box(paint, at + Vector3(0, 3.98, 0), Vector3(2.7, 0.3, 20.2), Color("6b675f"), rot)
		k.box(Mats.plain(0.9), at + Vector3(0, 0.75, 0), Vector3(2.5, 0.7, 18.0), Color("121110"), rot)
		k.box(Mats.plain(0.6, 0.0, 0.9, Color("e6d9a8")), at + Vector3(0, 2.8, 0), Vector3(2.7, 0.9, 19.6), Color("8c7a50"), rot)
		for s in [-1.0, 1.0]:
			for w in 27:
				var z := -9.8 + w * 0.755
				k.box(paint, at + rot * Vector3(s * 1.56, 2.82, z), Vector3(0.08, 0.95, 0.10 if w % 3 else 0.34), maroon, rot)
			for h in 3:
				k.box(paint, at + rot * Vector3(s * 1.59, 2.65 + h * 0.17, 0), Vector3(0.03, 0.03, 20.0), Color("3a3a38"), rot)
			for door in [-6.6, 0.0, 6.6]:
				k.box(Mats.plain(0.7, 0.0, 0.35, Color("d8c890")), at + rot * Vector3(s * 1.605, 2.2, door), Vector3(0.03, 2.1, 1.7), Color("3a3020"), rot)
				k.cylinder(Mats.plain(0.3, 0.8), at + rot * Vector3(s * 1.64, 1.2, door), at + rot * Vector3(s * 1.64, 3.2, door), 0.025, Color("b0b0aa"), 6)
	for mi in k.place(self):
		_collide(mi)

func _slice_line(pts: PackedVector2Array, z: float) -> float:
	for i in pts.size() - 1:
		if (pts[i].y <= z) != (pts[i + 1].y <= z):
			return lerpf(pts[i].x, pts[i + 1].x, (z - pts[i].y) / (pts[i + 1].y - pts[i].y))
	return INF

## Hawkers under tarpaulins: fruit, cloth, cassettes, vada pav, all lit by bare bulbs.
func _bazaar() -> void:
	var k := Kit.city()
	var wood := Mats.plain(0.85)
	var tarp := Mats.plain(0.45).duplicate()
	tarp.cull_mode = BaseMaterial3D.CULL_DISABLED
	var spots := []
	for i in 9:
		spots.append([Vector3(-1.2 + rng.randf_range(-0.3, 0.3), 0, 12.0 + i * 3.3), 0.0])
	for i in 6:
		spots.append([Vector3(-4.0 - i * 3.5, 0, 9.5), PI * 0.5])
	for sp in spots:
		var at: Vector3 = sp[0]
		if road_gap(Vector2(at.x, at.z)) < 0.9:
			continue
		var rot := Basis(Vector3.UP, float(sp[1]) + rng.randf_range(-0.06, 0.06))
		var cloth: Color = [Color("1f4f8f"), Color("1f4f8f"), Color("b98a1c"), Color("7c2a1c"), Color("2f6a4a")][rng.randi() % 5]
		k.box(wood, at + Vector3(0, 0.78, 0), Vector3(1.1, 0.08, 2.4), Color("5a4128"), rot)
		k.box(wood, at + Vector3(0, 0.45, 0), Vector3(1.0, 0.6, 2.3), Color("3d2c1c"), rot)
		_solid(Vector3(1.1, 1.6, 2.4), at + Vector3(0, 0.8, 0), rot)
		var post := []
		for c in [Vector3(-0.75, 2.15, -1.3), Vector3(0.75, 2.5, -1.3), Vector3(0.75, 2.5, 1.3), Vector3(-0.75, 2.15, 1.3)]:
			var top: Vector3 = at + rot * (c + Vector3(0, rng.randf_range(-0.12, 0.12), 0))
			post.append(top)
			k.cylinder(wood, Vector3(top.x, 0, top.z), top, 0.028, Color("6d5535"), 5)
		var sag: Vector3 = (post[0] + post[1] + post[2] + post[3]) * 0.25 - Vector3(0, 0.22, 0)
		for e in 4:
			var a: Vector3 = post[e]
			var b: Vector3 = post[(e + 1) % 4]
			var n := (b - sag).cross(a - sag).normalized()
			k.tri(tarp, a, b, sag, n if n.y > 0 else -n, cloth)
		k.cylinder(Mats.plain(0.3, 0.0, 9.0, Color("ffc070")), sag - Vector3(0, 0.12, 0), sag - Vector3(0, 0.24, 0), 0.045, Color.WHITE, 8, true)
		lamps.append(sag - Vector3(0, 0.35, 0))
		var what := rng.randi() % 3
		var hue := rng.randf_range(0.02, 0.33)
		for g in 46:
			var o := Vector3(rng.randf_range(-0.45, 0.45), 0.86, rng.randf_range(-1.1, 1.1))
			var heap := 0.18 * (1.0 - absf(o.x) / 0.5)
			if what == 0:
				k.cylinder(wood, at + rot * (o + Vector3(0, heap - 0.05, 0)), at + rot * (o + Vector3(0, heap + 0.05, 0)), 0.055, Color.from_hsv(hue if o.z < 0.0 else fmod(hue + 0.1, 0.33), 0.8, 0.75), 7, true)
			elif what == 1:
				k.box(wood, at + rot * (o + Vector3(0, heap * 0.6, 0)), Vector3(0.3, 0.05, 0.36), Color.from_hsv(rng.randf(), 0.65, 0.7), rot * Basis(Vector3.UP, rng.randf()))
			else:
				k.box(wood, at + rot * (o + Vector3(0, 0.02, 0)), Vector3(0.11, 0.05 + heap * 0.5, 0.07), Color.from_hsv(rng.randf(), 0.4, 0.75), rot)
	# low compound wall between the lane and the tracks, plastered with film-poster colour
	k.place(self)

func _buildings() -> void:
	var k := Kit.city()
	var walls := []
	for t in ["painted_plaster_wall", "blue_plaster_weathered", "grey_plaster_02", "damaged_plaster"]:
		walls.append(Mats.scanned(Mats.WALL, t))
	var trim := Mats.plain(0.8)
	var shutter := Mats.textured("painted_metal_shutter", 0.4)
	var tin := Mats.textured("corrugated_iron_02", 0.35)
	var glass: Array[Transform3D] = []
	var glow: Array[Color] = []
	var frames: Array[Transform3D] = []
	var shades: Array[Transform3D] = []
	var signs := []
	for b in map.buildings:
		var pts := _pts(b.p)
		if pts.size() > 1 and pts[0].distance_to(pts[-1]) < 0.05:
			pts.remove_at(pts.size() - 1)
		if pts.size() < 3:
			continue
		var mid := Vector2.ZERO
		for p in pts:
			mid += p / pts.size()
		if mid.length() > 380.0 or (mid.x > 14.0 and mid.x < 112.0 and absf(mid.y) < 300.0):
			continue
		var mat: Material = walls[rng.randi() % walls.size()]
		var paint := Color(PAINTS[rng.randi() % PAINTS.size()])
		var floors := rng.randi_range(2, 5)
		var fh := 3.25
		var top := floors * fh + 0.9
		var accent := paint.darkened(0.35)
		k.polygon(Mats.plain(0.9), pts, floors * fh, true, Color("4c4a45"))
		if rng.randf() < 0.6:
			k.cylinder(Mats.plain(0.6), Vector3(mid.x, floors * fh, mid.y), Vector3(mid.x, floors * fh + 1.6, mid.y), 0.75, Color("17181a"), 14, true)
		for i in pts.size():
			var a := pts[i]
			var c := pts[(i + 1) % pts.size()]
			var length := a.distance_to(c)
			if length < 0.3:
				continue
			var d := (c - a) / length
			var n := Vector2(d.y, -d.x)
			if Geometry2D.is_point_in_polygon((a + c) * 0.5 + n * 0.15, pts):
				n = -n
			var n3 := Vector3(n.x, 0, n.y)
			var rot := Basis(Vector3.UP, atan2(n.x, n.y))
			k.quad(mat, Vector3(a.x, top, a.y), Vector3(c.x, top, c.y), Vector3(c.x, 0, c.y), Vector3(a.x, 0, a.y), n3, paint, Rect2(rng.randf() * 9.0, 0, length, top))
			var m := (a + c) * 0.5
			for f in range(1, floors + 1):
				k.box(trim, Vector3(m.x, f * fh, m.y) + n3 * 0.06, Vector3(length + 0.1, 0.16, 0.18), accent, rot)
			var bays := int(length / 3.0)
			if bays == 0:
				continue
			var bay := length / bays
			var street := road_gap(m + n * 2.0) < 11.0
			var mine: Array[Vector2] = []
			for name in Landmarks.SHOPS:
				var want: Vector2 = Landmarks.SHOPS[name].spot
				var on := Geometry2D.get_closest_point_to_segment(want, a + d * minf(3.6, length * 0.5), c - d * minf(3.6, length * 0.5))
				if not found.has(name) and length > 8.0 and n.dot(Landmarks.SHOPS[name].face) > 0.8 and on.distance_to(want) < 2.5:
					found[name] = [Vector3(on.x, 0, on.y), rot]
					mine.append(on)
			for j in bays:
				var at2 := a + d * (j + 0.5) * bay
				var at := Vector3(at2.x, 0, at2.y)
				var near := INF
				for q in mine:
					near = minf(near, at2.distance_to(q))
				if street and near < 3.4 + bay * 0.5:
					pass            # a landmark shop goes here
				elif street:    # shops at street level
					var open := rng.randf() < 0.72
					k.box(Mats.plain(0.8, 0.0, 0.22, Color("c98a4a")) if open else shutter, at + n3 * 0.03 + Vector3(0, 1.25, 0), Vector3(bay - 0.5, 2.5, 0.06), Color("7a4a26") if open else Color("6f7f86"), rot)
					if open:    # goods on shelves, a counter, and light spilling out
						for shelf in 4:
							k.box(trim, at + n3 * 0.13 + Vector3(0, 0.1 + shelf * 0.55, 0), Vector3(bay - 0.7, 0.04, 0.2), Color("3a2614"), rot)
						k.box(Mats.plain(0.3, 0.0, 5.0, Color("fff0cc")), at + n3 * 0.3 + Vector3(0, 2.42, 0), Vector3(1.0, 0.05, 0.05), Color.WHITE, rot)
						for g in 44:
							var off := rot * Vector3(rng.randf_range(-0.5, 0.5) * (bay - 0.9), 0.3 + (g % 4) * 0.55, 0.14)
							k.box(trim, at + off, Vector3(rng.randf_range(0.08, 0.26), rng.randf_range(0.14, 0.40), 0.16), Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.7), rng.randf_range(0.2, 0.6)), rot)
						k.box(trim, at + n3 * 0.45 + Vector3(0, 0.45, 0), Vector3(bay * 0.55, 0.9, 0.5), Color("4a3524"), rot)
					if rng.randf() < 0.6:   # tin or canvas awning, sagging toward the street
						var e := Vector3(d.x, 0, d.y) * (bay * 0.48)
						var hi := at + n3 * 0.1 + Vector3(0, 2.75, 0)
						var lo := at + n3 * 1.5 + Vector3(0, 2.3, 0)
						var col := Color("6a7078") if rng.randf() < 0.5 else Color(SIGN_COLOURS[rng.randi() % 5]).lightened(0.12)
						for s in [1.0, -1.0]:
							k.quad(tin, hi - e, hi + e, lo + e, lo - e, (n3 * 0.3 + Vector3.UP).normalized() * s, col, Rect2(0, 0, bay, 1.5))
					signs.append([at + n3 * 0.22 + Vector3(0, 3.12, 0), bay * 0.92, n3])
				for f in range(1, floors) if street else range(0, floors):
					var y: float = f * fh + 1.75
					var win := Vector3(at.x, y, at.z) + n3 * 0.02
					glass.append(Transform3D(rot, win))
					var lit := rng.randf()
					glow.append(Color(1.0, 0.68, 0.34) * rng.randf_range(0.5, 1.3) if lit < 0.30 else (Color(0.62, 0.85, 0.80) * 0.7 if lit < 0.42 else Color(0.015, 0.02, 0.025)))
					frames.append(Transform3D(rot, win + n3 * 0.05))
					shades.append(Transform3D(rot, win + n3 * 0.33 + Vector3(0, 0.86, 0)))
					if street and rng.randf() < 0.30 and not (f == 1 and near < 5.5):   # balcony with washing out, monsoon or not
						k.box(trim, win + n3 * 0.55 + Vector3(0, -1.2, 0), Vector3(bay * 0.85, 0.14, 1.1), accent, rot)
						for g in 9:
							k.box(trim, win + n3 * 1.05 + rot * Vector3((g / 8.0 - 0.5) * bay * 0.82, -0.72, 0), Vector3(0.035, 0.85, 0.035), Color("23201c"), rot)
						k.box(trim, win + n3 * 1.05 + Vector3(0, -0.28, 0), Vector3(bay * 0.85, 0.06, 0.06), Color("23201c"), rot)
						for g in rng.randi_range(0, 4):
							k.box(trim, win + n3 * 1.1 + rot * Vector3((g / 4.0 - 0.4) * bay * 0.7, -0.62, 0.03), Vector3(0.42, 0.7, 0.02), Color.from_hsv(rng.randf(), 0.55, 0.65), rot)
			if street and rng.randf() < 0.7:     # drainpipe
				var pp := a + d * 0.35
				k.cylinder(trim, Vector3(pp.x, 0, pp.y) + n3 * 0.12, Vector3(pp.x, top, pp.y) + n3 * 0.12, 0.06, Color("3c3a35"), 6)
	for mi in k.place(self):
		_collide(mi)
	# windows, frames with grilles, and the concrete rain shades above them
	var pane := QuadMesh.new()
	pane.size = Vector2(1.35, 1.45)
	var pm := ShaderMaterial.new()
	pm.shader = Shader.new()
	pm.shader.code = """shader_type spatial;
void fragment() {
	float curtain = 0.75 + 0.25 * sin(UV.x * 38.0) ;
	ALBEDO = COLOR.rgb * 0.15; EMISSION = COLOR.rgb * COLOR.rgb * curtain * smoothstep(1.25, 0.2, UV.y) * 1.3;
	ROUGHNESS = 0.08; SPECULAR = 0.7;
}"""
	pane.material = pm
	_multi(pane, glass, glow)
	var fk := Kit.new()
	var wood := Mats.plain(0.7)
	for x in [-0.7, 0.0, 0.7]:
		fk.box(wood, Vector3(x, 0, 0), Vector3(0.07, 1.5, 0.07), Color("4d3b2a"))
	for y in [-0.75, 0.3, 0.75]:
		fk.box(wood, Vector3(0, y, 0), Vector3(1.45, 0.07, 0.07), Color("4d3b2a"))
	for g in 8:
		fk.box(wood, Vector3(-0.6 + g * 0.17, 0, 0.10), Vector3(0.018, 1.45, 0.018), Color("1c1b19"))
	_multi(fk.mesh(), frames, [], 85.0)
	var sh := BoxMesh.new()
	sh.size = Vector3(1.8, 0.08, 0.62)
	sh.material = Mats.plain(0.9, 0.0, 0.0, Color("77736a"))
	_multi(sh, shades, [], 0.0, true)
	signs.sort_custom(func(p, q): return p[0].length() < q[0].length())
	for s in signs.slice(0, 190):
		var name: Array = SHOPS[rng.randi() % SHOPS.size()]
		var ground := Color(SIGN_COLOURS[rng.randi() % SIGN_COLOURS.size()])
		_sign(name[0], name[1], s[0], Vector2(s[1], 0.92), s[2], ground, Color("f2e2b0") if ground.get_luminance() < 0.25 else Color("1a120a"))

func _street_furniture() -> void:
	var k := Kit.city()
	var iron := Mats.plain(0.6, 0.3)
	var leaf := Kit.city()
	var leafmat := Mats.plain(0.7)
	leafmat = leafmat.duplicate()
	leafmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in roads.size():
		var pts: PackedVector2Array = roads[i].pts
		var last := Vector3.INF
		var run := 12.0
		for j in pts.size() - 1:
			var d := (pts[j + 1] - pts[j]).normalized()
			var side := Vector2(d.y, -d.x)
			var length := pts[j].distance_to(pts[j + 1])
			while run < length:
				var p := pts[j] + d * run + side * (float(roads[i].half) + 0.7)
				run += 27.0
				var blocks := false     # keep poles out of the landmark shop windows
				for name in Landmarks.SHOPS:
					blocks = blocks or p.distance_to(Landmarks.SHOPS[name].spot) < 6.5
				if blocks or maxf(absf(p.x), absf(p.y)) > 230.0 or road_gap(p, i) < 0.6 or (p.x > 15.0 and p.x < 110.0):
					last = Vector3.INF
					continue
				var foot := Vector3(p.x, 0, p.y)
				var arm := Vector3(-side.x, 0, -side.y)
				k.cylinder(iron, foot, foot + Vector3(0, 7.6, 0), 0.09, Color("5d5f5c"), 8)
				k.cylinder(iron, foot + Vector3(0, 7.5, 0), foot + Vector3(0, 7.9, 0) + arm * 1.8, 0.05, Color("5d5f5c"), 6)
				k.box(Mats.plain(0.3, 0.0, 9.0, Color("ff9a38")), foot + Vector3(0, 7.82, 0) + arm * 1.9, Vector3(0.5, 0.10, 0.3))
				lamps.append(foot + Vector3(0, 7.4, 0) + arm * 1.9)
				_solid(Vector3(0.2, 6, 0.2), foot + Vector3(0, 3, 0))
				var head := foot + Vector3(0, 7.2, 0)
				if last != Vector3.INF:    # overhead wires, sagging pole to pole
					for w in 4:
						var prev := last + Vector3(0, -w * 0.22, 0)
						for q in range(1, 9):
							var t := q / 8.0
							var pt := last.lerp(head, t) + Vector3(0, -w * 0.22 - sin(t * PI) * (0.7 + w * 0.2), 0)
							k.cylinder(iron, prev, pt, 0.013, Color("0a0a0a"), 3)
							prev = pt
				last = head
				if rng.randf() < 0.45:
					_tree(k, leaf, leafmat, foot + Vector3(d.x, 0, d.y) * 9.0)
			run -= length
	k.place(self)
	leaf.place(self, true, 170.0)

func _tree(k: Kit, leaf: Kit, leafmat: Material, at: Vector3) -> void:
	if road_gap(Vector2(at.x, at.z)) < 0.4:
		return
	for name in Landmarks.SHOPS:
		if Vector2(at.x, at.z).distance_to(Landmarks.SHOPS[name].spot) < 7.5:
			return
	var bark := Mats.plain(0.95)
	var crown := at + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(4.2, 5.6), rng.randf_range(-0.5, 0.5))
	k.cylinder(bark, at, crown, 0.17, Color("3a2d22"), 8)
	_solid(Vector3(0.4, 4, 0.4), at + Vector3(0, 2, 0))
	for b in 7:
		var tip := crown + Vector3(rng.randf_range(-2.3, 2.3), rng.randf_range(0.4, 2.4), rng.randf_range(-2.3, 2.3))
		k.cylinder(bark, crown - Vector3(0, 0.8, 0), tip, 0.05, Color("3a2d22"), 5)
		for l in 210:
			var o := Vector3(rng.randfn(), rng.randfn() * 0.6, rng.randfn()) * 0.75
			var n := (o + Vector3(0, 0.6, 0)).normalized()
			var u := n.cross(Vector3(rng.randf(), rng.randf(), rng.randf())).normalized()
			var v := n.cross(u)
			var c := tip + o
			leaf.quad(leafmat, c - u * 0.25, c + v * 0.14, c + u * 0.25, c - v * 0.14, n, Color.from_hsv(rng.randf_range(0.24, 0.33), 0.62, rng.randf_range(0.16, 0.36)))
