class_name Vehicles
extends RefCounted
## Early-90s Bombay traffic, built from scratch: original designs in the style of the period, unbadged.
## Every model faces -Z with its wheels on y = 0.

static var made := {}
static var paints := {}

static func build(kind: String) -> Node3D:
	if not made.has(kind):
		var k := Kit.new()
		match kind:
			"taxi": _saloon(k, Color("14130f"), Color("dda012"), true)
			"saloon": _saloon(k, Color("d5ccb4"), Color("d5ccb4"), false)
			"auto": _auto(k)
			"bus": _bus(k)
		made[kind] = k.mesh()
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = made[kind]
	mi.visibility_range_end = 260.0
	root.add_child(mi)
	root.set_meta("kind", kind)
	return root

static func add_driver(v: Node3D) -> void:
	var kind: String = v.get_meta("kind")
	if not made.has("driver"):
		var k := Kit.new()
		var cloth := Mats.plain(0.9)
		var khaki := Color("8d7446")
		var skin := Color("7a5238")
		k.hull(cloth, [[-0.12, 0.13, 0.02, 0.50, 0.10], [-0.05, 0.20, 0.0, 0.56, 0.12], [0.07, 0.20, 0.0, 0.56, 0.12], [0.13, 0.14, 0.03, 0.50, 0.10]], khaki)
		k.cylinder(cloth, Vector3(0, 0.54, 0), Vector3(0, 0.64, -0.01), 0.055, skin, 10)
		Landmarks.ball(k, cloth, Vector3(0, 0.74, -0.02), 0.105, skin, 1.18)
		Landmarks.ball(k, cloth, Vector3(0, 0.775, 0.012), 0.112, Color("0e0b09"), 0.95)
		for s in [-1.0, 1.0]:
			k.cylinder(cloth, Vector3(s * 0.20, 0.48, 0), Vector3(s * 0.25, 0.24, -0.16), 0.055, khaki, 8, true)
			k.cylinder(cloth, Vector3(s * 0.25, 0.24, -0.16), Vector3(s * 0.17, 0.32, -0.44), 0.042, skin, 8, true)
			k.cylinder(cloth, Vector3(s * 0.10, 0.06, -0.02), Vector3(s * 0.12, 0.08, -0.42), 0.075, khaki.darkened(0.25), 8, true)
			k.cylinder(cloth, Vector3(s * 0.12, 0.08, -0.42), Vector3(s * 0.12, -0.30, -0.46), 0.055, khaki.darkened(0.25), 8, true)
		made["driver"] = k.mesh()
	var mi := MeshInstance3D.new()
	mi.name = "Driver"
	mi.mesh = made["driver"]
	mi.visibility_range_end = 70.0
	mi.position = {taxi = Vector3(0.33, 0.55, 0.0), saloon = Vector3(0.33, 0.55, 0.0), auto = Vector3(0, 0.70, -0.30), bus = Vector3(0.6, 1.25, -3.8)}[kind]
	v.add_child(mi)

static func remove_driver(v: Node3D) -> void:
	var d := v.get_node_or_null("Driver")
	if d:
		d.queue_free()

## Old cellulose paint under a wet film: soft colour, sharp highlights.
static func _paint() -> StandardMaterial3D:
	if not paints.has("paint"):
		var m: StandardMaterial3D = Mats.plain(0.42).duplicate()
		m.clearcoat_enabled = true
		m.clearcoat = 0.9
		m.clearcoat_roughness = 0.08
		paints["paint"] = m
	return paints["paint"]

static func _glass() -> StandardMaterial3D:
	if not paints.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.045, 0.045, 0.62)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.04
		m.metallic_specular = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		paints["glass"] = m
	return paints["glass"]

static func _wheel(k: Kit, x: float, z: float, r: float, w: float, hub := Color("b9b9b4")) -> void:
	var s := signf(x) if x != 0.0 else 1.0
	var tyre := r * 0.17
	k.arc(Mats.plain(0.92), Vector3(x, r, z), r - tyre, tyre, w * 0.5, 0, TAU, Color("0d0d0d"), 26)
	k.cylinder(Mats.plain(0.6, 0.4), Vector3(x - w * 0.34, r, z), Vector3(x + w * 0.34, r, z), r * 0.70, Color("3a3a38"), 22, true)
	for side in ([s] if x != 0.0 else [-1.0, 1.0]):    # domed hubcap
		for ring in [[0.62, 0.36], [0.50, 0.44], [0.24, 0.50]]:
			k.cylinder(Mats.plain(0.18, 0.95), Vector3(x, r, z), Vector3(x + side * w * ring[1], r, z), r * ring[0], hub, 20, true)

static func _arch(k: Kit, mat: Material, x: float, z: float, r: float, wheel: float, floor_y: float, col: Color) -> void:
	# the well is only as tall as the bodywork, so nothing dark hangs below the sill
	var side := x + signf(x) * 0.003
	var dip := asin(clampf((floor_y - wheel) / r, -1.0, 1.0))
	for i in 20:
		var a := lerpf(dip, PI - dip, i / 20.0)
		var b := lerpf(dip, PI - dip, (i + 1) / 20.0)
		k.tri(Mats.plain(0.98), Vector3(side, maxf(wheel, floor_y), z), Vector3(side, wheel + sin(a) * r, z + cos(a) * r), Vector3(side, wheel + sin(b) * r, z + cos(b) * r), Vector3(signf(x), 0, 0), Color("040404"))
	k.arc(mat, Vector3(x + signf(x) * 0.004, wheel, z), r, 0.020, 0.022, dip, PI - dip, col, 18)

static func _lamp(k: Kit, x: float, y: float, z: float, r: float) -> void:
	k.cylinder(Mats.plain(0.15, 0.95), Vector3(x, y, z + 0.06), Vector3(x, y, z - 0.025), r * 1.22, Color("c4c4bc"), 22, true)
	k.cylinder(Mats.plain(0.2, 0.0, 3.2, Color("ffdca8")), Vector3(x, y, z), Vector3(x, y, z - 0.035), r, Color.WHITE, 22, true)

## Upright four-door saloon.
static func _saloon(k: Kit, body: Color, roof: Color, taxi: bool) -> void:
	var paint := _paint()
	var chrome := Mats.plain(0.16, 0.95)
	var dark := Mats.plain(0.9)
	var silver := Color("bdbdb6")
	k.hull(paint, [[-1.97, 0.60, 0.44, 0.72, 0.10], [-1.94, 0.69, 0.38, 0.79, 0.11], [-1.84, 0.735, 0.32, 0.845, 0.10], [-1.60, 0.755, 0.28, 0.875, 0.09], [-0.85, 0.775, 0.26, 0.945, 0.08], [-0.60, 0.78, 0.26, 0.955, 0.06],
		[1.00, 0.78, 0.26, 0.955, 0.06], [1.20, 0.775, 0.27, 0.935, 0.08], [1.70, 0.755, 0.30, 0.895, 0.09], [1.88, 0.735, 0.34, 0.85, 0.10], [1.95, 0.69, 0.40, 0.79, 0.11], [1.98, 0.60, 0.46, 0.72, 0.10]], body)
	# cabin: seats behind tinted glass, slim pillars, and a rounded roof with a drip rail
	k.box(dark, Vector3(0, 0.955, 0.15), Vector3(1.34, 0.02, 1.75), Color("15110d"))
	for z in [0.10, 0.88]:
		k.box(Mats.plain(0.7), Vector3(0, 1.10, z), Vector3(1.20, 0.34, 0.11), Color("5a2a1c"))
	var lower := [Vector3(0.70, 0.95, -0.83), Vector3(0.70, 0.95, 1.14)]
	var upper := [Vector3(0.585, 1.385, -0.42), Vector3(0.585, 1.385, 0.84)]
	var flip := Vector3(-1, 1, 1)
	var glass := _glass()
	k.quad(glass, lower[0] * flip, lower[0], upper[0], upper[0] * flip, Vector3(0, 0.68, -0.73))
	k.quad(glass, lower[1] * flip, lower[1], upper[1], upper[1] * flip, Vector3(0, 0.56, 0.82))
	for s in [-1.0, 1.0]:
		var m := Vector3(s, 1, 1)
		k.quad(glass, lower[0] * m, lower[1] * m, upper[1] * m, upper[0] * m, Vector3(s * 0.97, 0.25, 0))
		for pair in [[lower[0], upper[0], 0.030], [Vector3(0.70, 0.95, 0.16), Vector3(0.585, 1.385, 0.18), 0.026], [lower[1], upper[1], 0.044]]:
			k.cylinder(paint, pair[0] * m, pair[1] * m, pair[2], roof, 8)
		k.cylinder(chrome, lower[0] * m, lower[1] * m, 0.012, silver, 6)
		k.cylinder(chrome, upper[0] * m + Vector3(s * 0.02, 0.01, 0), upper[1] * m + Vector3(s * 0.02, 0.01, 0), 0.012, silver, 6)
		k.cylinder(chrome, Vector3(s * 0.785, 0.70, -1.78), Vector3(s * 0.785, 0.70, 1.78), 0.010, silver, 6)
		for z in [-0.72, 0.17, 1.02]:         # door shut lines
			k.box(dark, Vector3(s * 0.7815, 0.63, z), Vector3(0.004, 0.60, 0.010), body.darkened(0.7))
		for z in [0.02, 0.86]:
			k.cylinder(chrome, Vector3(s * 0.80, 0.80, z - 0.07), Vector3(s * 0.80, 0.80, z + 0.07), 0.012, silver, 6, true)
		k.cylinder(chrome, Vector3(s * 0.74, 0.96, -0.62), Vector3(s * 0.86, 1.04, -0.62), 0.009, silver, 5)
		k.cylinder(chrome, Vector3(s * 0.88, 1.06, -0.60), Vector3(s * 0.88, 1.06, -0.635), 0.055, silver, 14, true)
		for z in [-1.20, 1.16]:
			_arch(k, paint, s * 0.779, z, 0.345, 0.30, 0.28, body)
			_wheel(k, s * 0.715, z, 0.295, 0.155)
		k.cylinder(chrome, Vector3(s * 0.46, 0.47, -2.0), Vector3(s * 0.46, 0.47, -2.075), 0.03, silver, 8, true)
		k.box(Mats.plain(0.3, 0.0, 1.6, Color("e02010")), Vector3(s * 0.60, 0.68, 1.975), Vector3(0.10, 0.17, 0.035))
		k.box(Mats.plain(0.3, 0.0, 0.4, Color("ff9020")), Vector3(s * 0.60, 0.565, 1.975), Vector3(0.10, 0.05, 0.035))
		k.box(Mats.plain(0.3, 0.0, 0.4, Color("ff9020")), Vector3(s * 0.62, 0.50, -1.95), Vector3(0.11, 0.045, 0.04))
		k.cylinder(dark, Vector3(s * 0.30 - 0.12, 0.965, -0.82), Vector3(s * 0.30 + 0.10, 1.12, -0.69), 0.007, Color("080808"), 5)
	k.hull(paint, [[-0.47, 0.54, 1.375, 1.40, 0.02], [-0.40, 0.585, 1.365, 1.435, 0.03], [-0.15, 0.60, 1.365, 1.465, 0.045], [0.30, 0.60, 1.365, 1.475, 0.05], [0.68, 0.595, 1.365, 1.455, 0.045], [0.84, 0.58, 1.365, 1.425, 0.03], [0.89, 0.54, 1.375, 1.395, 0.02]], roof, 0.05)
	for e in [-1.0, 1.0]:                    # bumpers wrap the corners
		k.hull(chrome, [[e * 2.065 if e < 0 else 1.985, 0.70 if e < 0 else 0.79, 0.41, 0.50, 0.04], [e * 2.03, 0.78, 0.405, 0.505, 0.045], [-1.985 if e < 0 else 2.065, 0.79 if e < 0 else 0.70, 0.41, 0.50, 0.04]], silver)
	k.box(Mats.plain(0.6, 0.3), Vector3(0, 0.645, -1.965), Vector3(0.80, 0.19, 0.04), Color("0c0c0b"))
	for i in 7:
		k.cylinder(chrome, Vector3(-0.41, 0.56 + i * 0.028, -1.99), Vector3(0.41, 0.56 + i * 0.028, -1.99), 0.0065, silver, 5)
	for x in [-0.41, 0.41]:
		k.cylinder(chrome, Vector3(x, 0.545, -1.985), Vector3(x, 0.745, -1.985), 0.012, silver, 6)
	k.cylinder(chrome, Vector3(0, 0.885, -1.78), Vector3(0, 0.955, -0.84), 0.008, silver, 6)
	for x in [-0.545, 0.545]:
		_lamp(k, x, 0.655, -1.965, 0.088)
	k.box(Mats.plain(0.6), Vector3(0, 0.36, -2.0), Vector3(0.46, 0.10, 0.015), Color("0f0f0f") if not taxi else Color("d8a818"))
	k.box(Mats.plain(0.6), Vector3(0, 0.60, 1.99), Vector3(0.46, 0.11, 0.015), Color("0f0f0f") if not taxi else Color("d8a818"))
	if taxi:
		k.box(Mats.plain(0.4, 0.5), Vector3(-0.60, 1.03, -0.80), Vector3(0.13, 0.17, 0.11), Color("2c2c28"))
		k.box(Mats.plain(0.4, 0.0, 2.0, Color("ff5030")), Vector3(-0.60, 1.05, -0.857), Vector3(0.08, 0.035, 0.005))
		for s in [-1.0, 1.0]:                # luggage carrier
			k.cylinder(chrome, Vector3(s * 0.42, 1.54, -0.25), Vector3(s * 0.42, 1.54, 0.70), 0.013, Color("6a6a64"), 6)
			for z in [-0.2, 0.65]:
				k.cylinder(chrome, Vector3(s * 0.42, 1.45, z), Vector3(s * 0.42, 1.54, z), 0.012, Color("6a6a64"), 6)
		for i in 6:
			k.cylinder(chrome, Vector3(-0.42, 1.54, -0.25 + i * 0.19), Vector3(0.42, 1.54, -0.25 + i * 0.19), 0.009, Color("6a6a64"), 5)

## Three-wheeler: rounded nose, open sides, canvas hood on a tube frame.
static func _auto(k: Kit) -> void:
	var paint := _paint()
	var hood := Mats.plain(0.75)
	var chrome := Mats.plain(0.2, 0.9)
	var dark := Color("12130f")
	var yellow := Color("d79d10")
	k.hull(paint, [[-1.20, 0.14, 0.56, 0.86, 0.12], [-1.17, 0.26, 0.48, 0.96, 0.17], [-1.08, 0.36, 0.42, 1.03, 0.17], [-0.95, 0.44, 0.37, 1.07, 0.15], [-0.84, 0.49, 0.34, 1.06, 0.12]], dark)
	k.hull(paint, [[-1.36, 0.05, 0.36, 0.44, 0.04], [-1.28, 0.085, 0.36, 0.49, 0.05], [-1.10, 0.095, 0.38, 0.52, 0.05], [-0.92, 0.085, 0.34, 0.48, 0.05]], yellow)
	k.box(Mats.plain(0.8), Vector3(0, 0.345, -0.15), Vector3(1.24, 0.06, 1.75), Color("22221e"))
	k.hull(paint, [[0.24, 0.63, 0.34, 0.80, 0.05], [0.30, 0.665, 0.30, 0.84, 0.07], [0.80, 0.67, 0.29, 0.87, 0.08], [1.15, 0.665, 0.31, 0.87, 0.10], [1.29, 0.63, 0.36, 0.82, 0.12], [1.34, 0.54, 0.44, 0.74, 0.12]], dark)
	for s in [-1.0, 1.0]:
		k.box(paint, Vector3(s * 0.668, 0.72, 0.76), Vector3(0.012, 0.10, 0.82), yellow)
		_arch(k, paint, s * 0.668, 0.86, 0.26, 0.215, 0.30, dark)
		_wheel(k, s * 0.635, 0.86, 0.215, 0.115, Color("c8a020"))
		k.cylinder(chrome, Vector3(s * 0.47, 1.05, -0.92), Vector3(s * 0.585, 1.55, -0.80), 0.016, dark, 8)
		k.cylinder(chrome, Vector3(s * 0.64, 0.80, 0.30), Vector3(s * 0.60, 1.56, 0.24), 0.016, dark, 8)
		k.cylinder(chrome, Vector3(s * 0.62, 0.37, -0.72), Vector3(s * 0.62, 0.80, 0.26), 0.014, Color("8a8a84"), 8)
		k.box(hood, Vector3(s * 0.625, 1.22, 0.93), Vector3(0.025, 0.72, 0.56), dark)
		k.cylinder(chrome, Vector3(s * 0.50, 1.10, -0.90), Vector3(s * 0.68, 1.18, -0.93), 0.008, Color("9a9a94"), 5)
		k.cylinder(chrome, Vector3(s * 0.71, 1.19, -0.92), Vector3(s * 0.71, 1.19, -0.945), 0.055, Color("9a9a94"), 14, true)
		k.box(Mats.plain(0.3, 0.0, 1.6, Color("e02010")), Vector3(s * 0.50, 0.62, 1.335), Vector3(0.09, 0.10, 0.03))
		k.box(Mats.plain(0.3, 0.0, 0.5, Color("ff9020")), Vector3(s * 0.33, 0.86, -1.08), Vector3(0.06, 0.05, 0.05))
	k.hull(hood, [[-0.96, 0.50, 1.53, 1.58, 0.02], [-0.88, 0.60, 1.52, 1.64, 0.05], [-0.60, 0.655, 1.50, 1.71, 0.09], [0.20, 0.665, 1.49, 1.75, 0.11], [0.80, 0.66, 1.49, 1.73, 0.11], [1.12, 0.65, 1.47, 1.66, 0.09], [1.23, 0.62, 1.46, 1.56, 0.04]], yellow)
	for z in [-0.35, 0.25, 0.85]:
		k.box(hood, Vector3(0, 1.735 if z != -0.35 else 1.725, z), Vector3(1.08, 0.012, 0.03), yellow.darkened(0.25))
	k.box(hood, Vector3(0, 1.16, 1.21), Vector3(1.25, 0.66, 0.03), dark)
	k.box(Mats.plain(0.06, 0.2), Vector3(0, 1.26, 1.228), Vector3(0.60, 0.22, 0.01), Color("1a2022"))
	k.box(hood, Vector3(0, 0.98, 1.228), Vector3(0.80, 0.09, 0.01), yellow)
	k.quad(_glass(), Vector3(-0.46, 1.06, -0.93), Vector3(0.46, 1.06, -0.93), Vector3(0.58, 1.53, -0.81), Vector3(-0.58, 1.53, -0.81), Vector3(0, 0.25, -0.97))
	k.cylinder(chrome, Vector3(-0.46, 1.06, -0.93), Vector3(0.46, 1.06, -0.93), 0.014, dark, 6)
	k.cylinder(hood, Vector3(-0.10, 1.08, -0.95), Vector3(0.16, 1.36, -0.88), 0.006, Color("060606"), 5)
	_wheel(k, 0.0, -1.12, 0.215, 0.105, Color("c8a020"))
	var seat := Mats.plain(0.5)
	k.hull(seat, [[-0.50, 0.24, 0.60, 0.70, 0.04], [-0.44, 0.30, 0.58, 0.72, 0.05], [-0.14, 0.30, 0.58, 0.72, 0.05], [-0.08, 0.24, 0.60, 0.70, 0.04]], Color("5b1d17"))
	k.hull(seat, [[0.34, 0.58, 0.80, 0.92, 0.05], [0.42, 0.60, 0.80, 0.95, 0.06], [0.88, 0.60, 0.80, 0.95, 0.06]], Color("5b1d17"))
	k.hull(seat, [[0.88, 0.58, 0.92, 1.36, 0.06], [0.98, 0.58, 0.92, 1.38, 0.06]], Color("5b1d17"))
	k.cylinder(chrome, Vector3(-0.32, 1.03, -0.72), Vector3(0.32, 1.03, -0.72), 0.014, Color("9a9a94"), 8)
	for s in [-1.0, 1.0]:
		k.cylinder(hood, Vector3(s * 0.23, 1.03, -0.72), Vector3(s * 0.35, 1.03, -0.71), 0.020, Color("0a0a0a"), 8, true)
	k.box(Mats.plain(0.4, 0.5), Vector3(-0.42, 1.16, -0.80), Vector3(0.12, 0.15, 0.10), Color("2c2c28"))
	k.box(Mats.plain(0.4, 0.0, 2.0, Color("ff5030")), Vector3(-0.42, 1.18, -0.748), Vector3(0.07, 0.03, 0.005))
	_lamp(k, 0.0, 0.80, -1.205, 0.085)
	k.box(Mats.plain(0.6), Vector3(0, 0.62, 1.348), Vector3(0.36, 0.10, 0.01), Color("d8a818"))

static func _bus(k: Kit) -> void:
	var paint := _paint()
	var red := Color("96150d")
	var cream := Color("d6c69c")
	var rubber := Mats.plain(0.7)
	k.hull(paint, [[-4.66, 0.98, 0.62, 4.05, 0.22], [-4.60, 1.13, 0.50, 4.24, 0.26], [-4.42, 1.21, 0.45, 4.35, 0.28], [-3.9, 1.225, 0.44, 4.39, 0.28], [4.1, 1.225, 0.44, 4.39, 0.28], [4.45, 1.21, 0.46, 4.35, 0.28], [4.60, 1.12, 0.52, 4.22, 0.26], [4.64, 1.0, 0.62, 4.05, 0.22]], red)
	k.hull(Mats.plain(0.8), [[-4.1, 1.10, 4.36, 4.42, 0.03], [4.2, 1.10, 4.36, 4.42, 0.03]], Color("a8a494"))
	for s in [-1.0, 1.0]:
		k.box(paint, Vector3(s * 1.228, 2.50, 0), Vector3(0.016, 0.13, 8.2), cream)
		k.box(paint, Vector3(s * 1.228, 1.22, 0.3), Vector3(0.012, 0.04, 7.6), cream)
		for deck in [1.76, 3.38]:
			for i in 7:
				var z := -3.50 + i * 1.12
				if deck < 2.0 and i == 6:
					if s < 0.0:                      # open rear platform, on the kerb side
						k.box(Mats.plain(0.9), Vector3(s * 1.222, 1.50, z + 0.12), Vector3(0.02, 1.86, 1.05), Color("0d0908"))
						k.cylinder(Mats.plain(0.3, 0.8), Vector3(s * 1.25, 0.75, z + 0.12), Vector3(s * 1.25, 2.38, z + 0.12), 0.022, Color("c8c8c0"), 8)
						k.box(Mats.plain(0.6, 0.3), Vector3(s * 1.24, 0.50, z + 0.12), Vector3(0.08, 0.05, 1.05), Color("777770"))
						continue
				k.box(rubber, Vector3(s * 1.224, deck, z), Vector3(0.016, 0.82, 1.04), Color("17100e"))
				k.box(Mats.plain(0.10, 0.1, 0.35, Color("c99a5a")), Vector3(s * 1.231, deck, z), Vector3(0.014, 0.72, 0.94), Color("8a7458"))
				k.box(paint, Vector3(s * 1.240, deck + 0.06, z), Vector3(0.012, 0.035, 0.94), Color("1c1512"))
				for bar in 2:
					k.cylinder(Mats.plain(0.3, 0.8), Vector3(s * 1.25, deck - 0.24 + bar * 0.11, z - 0.47), Vector3(s * 1.25, deck - 0.24 + bar * 0.11, z + 0.47), 0.009, Color("a8a8a0"), 5)
		for z in [-2.85, 2.45]:
			_arch(k, paint, s * 1.226, z, 0.60, 0.50, 0.45, red)
			_wheel(k, s * 1.125, z, 0.50, 0.27, Color("8d2a20"))
		k.cylinder(rubber, Vector3(s * 1.15, 2.05, -4.45), Vector3(s * 1.42, 2.10, -4.72), 0.016, Color("0a0a0a"), 6)
		k.box(rubber, Vector3(s * 1.43, 1.92, -4.73), Vector3(0.17, 0.32, 0.05), Color("0a0a0a"))
		_lamp(k, s * 0.80, 0.98, -4.66, 0.12)
		k.box(Mats.plain(0.3, 0.0, 0.5, Color("ff9020")), Vector3(s * 0.80, 1.22, -4.665), Vector3(0.12, 0.07, 0.03))
		k.box(Mats.plain(0.3, 0.0, 1.6, Color("e02010")), Vector3(s * 0.85, 0.95, 4.645), Vector3(0.13, 0.20, 0.03))
		k.quad(_glass(), Vector3(s * 0.04, 1.42, -4.685), Vector3(s * 1.02, 1.42, -4.685), Vector3(s * 1.02, 2.28, -4.685), Vector3(s * 0.04, 2.28, -4.685), Vector3.FORWARD)
		k.box(rubber, Vector3(s * 0.53, 1.85, -4.672), Vector3(1.04, 0.92, 0.012), Color("14100e"))
		k.box(rubber, Vector3(s * 0.53, 3.38, -4.672), Vector3(0.98, 0.74, 0.012), Color("14100e"))
		k.box(Mats.plain(0.08, 0.1, 0.25, Color("c99a5a")), Vector3(s * 0.53, 3.38, -4.682), Vector3(0.88, 0.64, 0.01), Color("6a5a48"))
		k.box(rubber, Vector3(s * 0.5, 3.38, 4.648), Vector3(0.90, 0.66, 0.012), Color("171a1b"))
	k.box(rubber, Vector3(0, 2.62, -4.68), Vector3(1.75, 0.38, 0.05), Color("080808"))
	k.box(Mats.plain(0.5, 0.0, 0.9, Color("e9dfc0")), Vector3(0, 2.62, -4.71), Vector3(1.60, 0.27, 0.01))
	k.box(Mats.plain(0.6, 0.4), Vector3(0, 1.02, -4.672), Vector3(1.05, 0.42, 0.02), Color("1a1512"))
	for i in 6:
		k.box(Mats.plain(0.3, 0.8), Vector3(0, 0.86 + i * 0.065, -4.688), Vector3(1.03, 0.014, 0.012), Color("8d8d86"))
	k.hull(Mats.plain(0.5, 0.5), [[-4.80, 1.08, 0.50, 0.68, 0.06], [-4.72, 1.19, 0.49, 0.69, 0.07], [-4.58, 1.21, 0.50, 0.68, 0.06]], Color("38352f"))
	k.box(Mats.plain(0.6), Vector3(0.45, 0.82, 4.655), Vector3(0.5, 0.14, 0.01), Color("d8a818"))
