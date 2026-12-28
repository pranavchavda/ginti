class_name Landmarks
extends RefCounted
## Places remembered from around the depot: food stalls, shops, bus stops and the subway.
## Names and order come from family memories.
## Shop positions are matched to walls in World._buildings(); shopfront designs are invented.

const WEST := Vector2(-0.95, -0.31)      # the station side of S.V. Road
const EAST := Vector2(0.95, 0.31)        # the far side
const SHOPS := {
	# the station and the lane north of the depot
	chivda = {kind = "farsan", face = Vector2(1, 0), spot = Vector2(2.0, 25.0), big = "अग्रवाल बेस्ट चिवडा", small = "AGARWAL BEST CHIVDA", ground = "d9a21c", ink = "7a1410", trim = "a8701c"},
	irani = {kind = "cafe", face = Vector2(1, 0.3), spot = Vector2(1.0, -54.0), big = "इराणी कॅफे व रेस्टॉरंट", small = "IRANI CAFE & RESTAURANT", ground = "1f4a3a", ink = "f0dfae", trim = "3a2a1c"},
	irani_bakery = {kind = "cake", face = Vector2(-0.3, 1), spot = Vector2(2.0, -91.0), big = "इराणी बेकरी", small = "IRANI BAKERY  ·  MAWA CAKE", ground = "e2d3a4", ink = "5a1c14", trim = "4a3020"},
	nutan = {kind = "salon", face = Vector2(-0.3, 0.95), spot = Vector2(-20.0, -93.0), big = "नूतन हेअर कटिंग सलून", small = "NUTAN HAIR CUTTING SALON", ground = "1c4f8a", ink = "f4ecd8", trim = "d8d8d0"},
	# S.V. Road, station side, going north
	merwans = {kind = "cake", face = WEST, spot = Vector2(-73.6, -20.0), spot_3d = Vector3(-73.6, 0, -20.0), big = "मेरवान्स केक शॉप", small = "MERWANS CAKE SHOP", ground = "cdb98a", ink = "7a1f1a", trim = "6b3a2a"},
	juice = {kind = "juice", face = WEST, spot = Vector2(-27.0, -154.0), big = "कानिफनाथ ज्यूस सेंटर", small = "KANIFNATH JUICE CENTRE", ground = "2c7a34", ink = "f6efc4", trim = "4f7a3a"},
	thakkar = {kind = "farsan", face = WEST, spot = Vector2(-21.0, -171.0), big = "ठक्कर मिठाई व फरसाण", small = "THAKKAR SWEETS & FARSAN", ground = "8a1d14", ink = "f3d88a", trim = "b08a3a"},
	post = {kind = "post", face = WEST, spot = Vector2(-17.0, -185.0), big = "अंधेरी डाकघर", small = "ANDHERI POST OFFICE", ground = "a81c14", ink = "f8e6a0", trim = "8a2018"},
	radio = {kind = "tandoor", face = WEST, spot = Vector2(-13.0, -198.0), big = "रेडिओ पंजाब", small = "RADIO PUNJAB RESTAURANT", ground = "15315c", ink = "f3c83a", trim = "2a2a48"},
	lucky = {kind = "cafe", face = WEST, spot = Vector2(-9.0, -211.0), big = "लकी रेस्टॉरंट", small = "LUCKY RESTAURANT", ground = "17583a", ink = "f4ecd0", trim = "2f4a34"},
	motimahal = {kind = "tandoor", face = WEST, spot = Vector2(-90.0, 25.0), big = "मोती महल", small = "MOTI MAHAL RESTAURANT", ground = "6a1a3a", ink = "f0dca0", trim = "4a1c2c"},
	# S.V. Road, far side, going north
	ahura = {kind = "cake", face = EAST, spot = Vector2(-99.0, -27.0), big = "अहुरा बेकरी", small = "AHURA BAKERY", ground = "d8c48c", ink = "1d3f6a", trim = "2c4a6a"},
	studio = {kind = "studio", face = EAST, spot = Vector2(-94.0, -40.0), big = "आर्ट स्टुडिओ", small = "ART STUDIO", ground = "1d1d1d", ink = "f2c23a", trim = "2a2a2a"},
	paaneri = {kind = "cloth", face = EAST, spot = Vector2(-40.9, -189.3), big = "पानेरी साडी", small = "PAANERI SAREES", ground = "8a1450", ink = "f8e2a8", trim = "8a6a2a"},
	kanti = {kind = "medical", face = EAST, spot = Vector2(-37.1, -200.7), big = "कांती मेडिकल स्टोअर", small = "KANTI MEDICAL STORE", ground = "eae6d8", ink = "b01c1c", trim = "d8d4c8"},
	ghee = {kind = "ghee", face = EAST, spot = Vector2(-33.0, -222.0), big = "शुद्ध तूप", small = "PURE GHEE", ground = "d8b23a", ink = "4a2408", trim = "8a6a24"},
	shringar = {kind = "cafe", face = Vector2(0.2, -1), spot = Vector2(-49.0, -230.0), big = "श्रृंगार कॅफे", small = "SHRINGAR CAFE  ·  VADA 3 PER PLATE", ground = "9a3a14", ink = "f8e8c0", trim = "6a3018"},
}
const FOOD := [["वडापाव", "VADA PAV"], ["चहा", "TEA"], ["भजी पाव", "BHAJI PAV"], ["भेळपुरी", "BHEL PURI"], ["वडापाव", "HOT VADA PAV"], ["पाव भाजी", "PAV BHAJI"], ["उसाचा रस", "SUGARCANE JUICE"], ["अंडा बुर्जी", "ANDA BURJI"]]

static func ball(k: Kit, mat: Material, at: Vector3, r: float, col: Color, squash := 0.85) -> void:
	for i in 7:
		for j in 4:
			var p := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * c[0] / 7.0
				var b: float = PI * c[1] / 4.0
				p.append(Vector3(sin(b) * cos(a), cos(b) * squash, sin(b) * sin(a)))
			var n: Vector3 = (p[0] + p[1] + p[2] + p[3]).normalized()
			k.quad(mat, at + p[0] * r, at + p[1] * r, at + p[2] * r, at + p[3] * r, n, col)

static func heap(k: Kit, mat: Material, at: Vector3, r: float, h: float, col: Color) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		var p := at + Vector3(cos(a) * r, 0, sin(a) * r)
		var q := at + Vector3(cos(b) * r, 0, sin(b) * r)
		k.tri(mat, p, q, at + Vector3(0, h, 0), Vector3(cos(a), r / h, sin(a)).normalized(), col.darkened(0.06 * (i % 3)))

static func glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.88, 0.86, 0.13)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic_specular = 0.8
	return m

## `p` is the wall at pavement level; local z points out into the street, local x runs along the wall.
static func shop(w: World, which: String, p: Vector3, rot: Basis) -> void:
	var info: Dictionary = SHOPS[which]
	var kind: String = info.kind
	var trim := Color(info.trim)
	var counter: bool = kind in ["cake", "farsan", "medical", "ghee", "post", "juice", "cloth"]
	var k := Kit.new()
	var matte := Mats.plain(0.7)
	var metal := Mats.plain(0.3, 0.8)
	var rng := w.rng
	var wide := 6.4
	var at := func(x: float, y: float, z: float) -> Vector3: return p + rot * Vector3(x, y, z)
	k.box(Mats.plain(0.8, 0.0, 0.10, Color("d9b67c")), at.call(0, 1.35, 0.06), Vector3(wide, 2.7, 0.08), Color("e8d8b0"), rot)
	k.box(matte, at.call(0, 0.05, 0.8), Vector3(wide, 0.1, 1.5), Color("8a8272"), rot)
	for s in [-1.0, 1.0]:
		k.box(matte, at.call(s * (wide * 0.5 + 0.1), 1.5, 0.35), Vector3(0.28, 3.0, 0.7), trim, rot)
	k.box(matte, at.call(0, 2.72, 0.5), Vector3(wide + 0.4, 0.12, 1.1), Color("5b5348"), rot)
	for x in [-1.8, 0.0, 1.8]:
		k.box(Mats.plain(0.3, 0.0, 3.0, Color("fff3d6")), at.call(x, 2.62, 0.6), Vector3(1.2, 0.05, 0.06), Color.WHITE, rot)
	w.lamps.append(at.call(0, 2.3, 2.6))
	for shelf in (0 if kind in ["cafe", "tandoor", "salon", "studio"] else 3):
		k.box(matte, at.call(0, 1.25 + shelf * 0.45, 0.22), Vector3(wide - 0.4, 0.04, 0.3), Color("5a3b22"), rot)
	if counter:
		k.box(matte, at.call(0, 0.42, 1.05), Vector3(wide - 0.9, 0.64, 0.62), Color("6b2f22") if kind == "cake" else (Color("9a9a94") if kind == "farsan" else trim.lightened(0.15)), rot)
	w._solid(Vector3(wide - 0.9, 1.6, 0.8), at.call(0, 0.8, 1.05), rot)
	if kind == "cake":
		for i in 34:   # loaves and boxed cakes on the back shelves
			var loaf := i % 3 != 2
			k.box(matte, at.call(-2.8 + (i % 17) * 0.35, 1.36 + (i / 17) * 0.45, 0.24), Vector3(0.27, 0.17, 0.2), Color("b5763a") if loaf else Color("f1ead9"), rot)
		for row in 2:
			k.box(metal, at.call(0, 0.78 + row * 0.24, 1.05), Vector3(wide - 1.0, 0.02, 0.56), Color("c9c9c2"), rot)
			for i in 15:
				var c: Vector3 = at.call(-2.55 + i * 0.365, 0.80 + row * 0.24, 1.05)
				var icing: Color = [Color("f7efe0"), Color("5a2d1a"), Color("e9a3a8"), Color("f3d9a0")][rng.randi() % 4]
				if (i + row) % 2 == 0:
					k.cylinder(matte, c, c + Vector3(0, 0.10, 0), 0.125, icing, 16, true)
					for g in 6:
						ball(k, matte, c + Vector3(cos(g * TAU / 6) * 0.09, 0.115, sin(g * TAU / 6) * 0.09), 0.02, Color("a81c1c") if g % 2 else Color("fff8ea"))
				else:
					for g in 6:   # pastries: sponge, cream, sponge
						var o := rot * Vector3((g % 3 - 1) * 0.10, 0, (g / 3 - 0.5) * 0.2)
						k.box(matte, c + o + Vector3(0, 0.03, 0), Vector3(0.075, 0.05, 0.13), Color("c98d4a"), rot)
						k.box(matte, c + o + Vector3(0, 0.07, 0), Vector3(0.075, 0.03, 0.13), icing, rot)
	elif kind == "farsan":
		for i in 22:   # jars of farsan
			var c: Vector3 = at.call(-2.8 + (i % 11) * 0.56, 1.28 + (i / 11) * 0.45, 0.24)
			k.cylinder(matte, c, c + Vector3(0, 0.24, 0), 0.105, Color.from_hsv(rng.randf_range(0.07, 0.15), 0.75, rng.randf_range(0.6, 0.85)), 12, true)
			k.cylinder(metal, c + Vector3(0, 0.24, 0), c + Vector3(0, 0.29, 0), 0.10, Color("a32a1c"), 12, true)
		for i in 9:    # steel trays: laddoos, barfi and mounds of sev
			var c: Vector3 = at.call(-2.45 + i * 0.61, 0.78, 1.05)
			k.box(metal, c, Vector3(0.54, 0.03, 0.56), Color("d0d0ca"), rot)
			if i % 3 == 0:
				for layer in 3:
					for g in (4 - layer) * (4 - layer):
						var m := 4 - layer
						ball(k, matte, c + rot * Vector3((g % m - (m - 1) * 0.5) * 0.115, 0.07 + layer * 0.085, (g / m - (m - 1) * 0.5) * 0.115), 0.056, Color("e39a1e"), 1.0)
			elif i % 3 == 1:
				for g in 40:
					k.box(matte, c + rot * Vector3((g % 5 - 2) * 0.095, 0.05 + (g / 20) * 0.055, (g / 5 % 4 - 1.5) * 0.12), Vector3(0.08, 0.05, 0.10), Color("f2ead6") if i % 2 else Color("9cae5e"), rot)
			else:
				heap(k, matte, c + Vector3(0, 0.015, 0), 0.25, 0.26, Color("d9971f") if i % 2 else Color("c4661a"))
	else:
		_stock(w, k, kind, at, rot, wide)
	if kind in ["cake", "farsan"]:
		k.box(glass(), at.call(0, 1.02, 1.35), Vector3(wide - 0.9, 0.58, 0.02), Color.WHITE, rot)
		k.box(metal, at.call(0, 1.32, 1.08), Vector3(wide - 0.9, 0.03, 0.6), Color("b9b9b2"), rot)
	k.place(w)
	w._sign(info.big, info.small, at.call(0, 3.35, 0.95), Vector2(wide + 0.4, 1.15), rot.z, Color(info.ground), Color(info.ink))
	for i in (5 if which in ["merwans", "thakkar", "paaneri"] else 2):
		var spot: Vector3 = at.call(-2.2 + i * 1.05, 0, 2.05 + (i % 2) * 0.35)
		w.waiting.append([spot, atan2(-rot.z.x, -rot.z.z)])

## What the other shops sell or keep on show.
static func _stock(w: World, k: Kit, kind: String, at: Callable, rot: Basis, wide: float) -> void:
	var matte := Mats.plain(0.7)
	var metal := Mats.plain(0.25, 0.85)
	var gloss := Mats.plain(0.12)
	var rng := w.rng
	match kind:
		"cafe", "tandoor":       # marble-topped tables, bentwood chairs, mirrors along the wall
			for i in 3:
				var x := -2.0 + i * 2.0
				k.box(Mats.plain(0.03, 0.9), at.call(x, 1.75, 0.12), Vector3(1.3, 0.95, 0.03), Color("8f9a98"), rot)
				k.box(matte, at.call(x, 1.75, 0.105), Vector3(1.44, 1.09, 0.03), Color("3b2415"), rot)
				if kind == "tandoor" and i == 2:
					continue
				k.box(gloss, at.call(x, 0.84, 1.0), Vector3(0.85, 0.04, 0.62), Color("d9d5ca"), rot)
				k.cylinder(matte, at.call(x, 0.1, 1.0), at.call(x, 0.83, 1.0), 0.04, Color("1c1a18"), 8)
				for g in 3:
					k.cylinder(glass(), at.call(x - 0.2 + g * 0.17, 0.86, 1.0), at.call(x - 0.2 + g * 0.17, 0.97, 1.0), 0.032, Color.WHITE, 8, true)
				for s in [-1.0, 1.0]:
					var c: float = x + s * 0.68
					k.cylinder(matte, at.call(c, 0.53, 1.0), at.call(c, 0.56, 1.0), 0.19, Color("6a3a1c"), 14, true)
					for l in 4:
						k.cylinder(matte, at.call(c + (l % 2 - 0.5) * 0.26, 0.1, 1.0 + (l / 2 - 0.5) * 0.26), at.call(c + (l % 2 - 0.5) * 0.2, 0.54, 1.0 + (l / 2 - 0.5) * 0.2), 0.014, Color("3a1f10"), 5)
					for l in 3:
						k.cylinder(matte, at.call(c + s * 0.17, 0.55, 0.88 + l * 0.12), at.call(c + s * 0.21, 0.98 if l == 1 else 0.93, 0.88 + l * 0.12), 0.012, Color("3a1f10"), 5)
					k.cylinder(matte, at.call(c + s * 0.21, 0.95, 0.86), at.call(c + s * 0.21, 0.95, 1.14), 0.016, Color("3a1f10"), 6)
			if kind == "tandoor":
				var o: Vector3 = at.call(2.1, 0.1, 1.0)
				k.cylinder(Mats.plain(0.95), o, o + Vector3(0, 0.85, 0), 0.42, Color("7a4a30"), 18, true)
				k.cylinder(Mats.plain(0.6, 0.0, 5.0, Color("ff6a1c")), o + Vector3(0, 0.85, 0), o + Vector3(0, 0.86, 0), 0.24, Color.WHITE, 16, true)
				for g in 6:                      # skewers over the coals
					k.cylinder(metal, o + rot * Vector3(-0.2 + g * 0.08, 0.86, 0), o + rot * Vector3(-0.3 + g * 0.12, 1.75, -0.4), 0.007, Color("b8b8b0"), 5)
					for b in 4:
						ball(k, matte, (o + rot * Vector3(-0.2 + g * 0.08, 0.86, 0)).lerp(o + rot * Vector3(-0.3 + g * 0.12, 1.75, -0.4), 0.15 + b * 0.1), 0.045, Color("b5401a"))
				_steam(w, o + Vector3(0, 1.0, 0))
		"cloth":                 # folded saris by the hundred, and the best ones hung in front
			for i in 26:
				for shelf in 3:
					for f in 4:
						k.box(Mats.plain(0.5), at.call(-2.85 + i * 0.228, 1.30 + shelf * 0.45 + f * 0.075, 0.24), Vector3(0.21, 0.068, 0.24), Color.from_hsv(rng.randf(), rng.randf_range(0.55, 0.9), rng.randf_range(0.35, 0.8)), rot)
			for i in 7:
				if i == 3:
					continue
				var c := Color.from_hsv(fmod(0.93 + i * 0.17, 1.0), 0.8, 0.55)
				for f in 5:
					k.box(Mats.plain(0.45), at.call(-2.7 + i * 0.9 + f * 0.085, 1.85, 1.28 + (f % 2) * 0.03), Vector3(0.087, 1.45, 0.02), c.lightened(0.08 * (f % 2)), rot)
					k.box(Mats.plain(0.25, 0.6), at.call(-2.7 + i * 0.9 + f * 0.085, 1.16, 1.292 + (f % 2) * 0.03), Vector3(0.087, 0.10, 0.02), Color("c99a34"), rot)
			for i in 5:
				k.box(Mats.plain(0.5), at.call(-1.8 + i * 0.85, 0.77 + 0.02 * (i % 3), 1.05), Vector3(0.6, 0.05, 0.4), Color.from_hsv(rng.randf(), 0.8, 0.6), rot)
		"medical":
			for i in 40:
				for shelf in 3:
					var h := rng.randf_range(0.12, 0.30)
					k.box(matte, at.call(-2.85 + i * 0.146, 1.275 + shelf * 0.45 + h * 0.5, 0.24), Vector3(0.12, h, 0.12), Color("e8e4da") if rng.randf() < 0.4 else Color.from_hsv(rng.randf(), 0.6, 0.7), rot)
			k.box(glass(), at.call(0, 0.98, 1.34), Vector3(wide - 0.9, 0.45, 0.02), Color.WHITE, rot)
		"ghee":
			for i in 12:
				for shelf in 3:
					k.box(metal, at.call(-2.7 + i * 0.49, 1.27 + shelf * 0.45 + 0.16, 0.24), Vector3(0.24, 0.32, 0.24), Color("d8b040") if (i + shelf) % 3 else Color("b8b8b0"), rot)
			for i in 4:                          # open vats, a ladle and litre measures
				var o: Vector3 = at.call(-2.0 + i * 1.25, 0.74, 1.05)
				k.cylinder(metal, o, o + Vector3(0, 0.36, 0), 0.24, Color("c8c8c0"), 20)
				k.cylinder(Mats.plain(0.1), o + Vector3(0, 0.28, 0), o + Vector3(0, 0.30, 0), 0.23, Color("d99a1c"), 20, true)
				k.cylinder(metal, o + rot * Vector3(0.42, 0, 0.05), o + rot * Vector3(0.42, 0.2, 0.05), 0.06, Color("d0d0c8"), 12)
				k.cylinder(metal, o + rot * Vector3(0.1, 0.28, 0), o + rot * Vector3(0.24, 0.62, 0), 0.01, Color("d0d0c8"), 6)
		"salon":
			for i in 3:
				var x := -2.0 + i * 2.0
				k.box(Mats.plain(0.02, 0.95), at.call(x, 1.6, 0.13), Vector3(1.2, 1.1, 0.03), Color("a8b4b4"), rot)
				k.box(matte, at.call(x, 0.98, 0.28), Vector3(1.5, 0.05, 0.36), Color("e8e4d8"), rot)
				for g in 7:
					k.cylinder(gloss, at.call(x - 0.6 + g * 0.2, 1.0, 0.3), at.call(x - 0.6 + g * 0.2, 1.0 + rng.randf_range(0.1, 0.22), 0.3), 0.028, Color.from_hsv(rng.randf(), 0.6, 0.7), 8, true)
				k.cylinder(metal, at.call(x, 0.1, 1.0), at.call(x, 0.5, 1.0), 0.07, Color("b8b8b0"), 12, true)
				k.box(Mats.plain(0.4), at.call(x, 0.56, 1.0), Vector3(0.5, 0.13, 0.5), Color("7a1c18"), rot)
				k.box(Mats.plain(0.4), at.call(x, 0.95, 1.24), Vector3(0.48, 0.66, 0.11), Color("7a1c18"), rot)
				for s in [-1.0, 1.0]:
					k.box(metal, at.call(x + s * 0.28, 0.78, 1.0), Vector3(0.05, 0.04, 0.44), Color("c8c8c0"), rot)
		"studio":                # portraits left as plain mounts: nobody real is pictured
			for i in 21:
				var c: Vector3 = at.call(-2.6 + (i % 7) * 0.86, 0.72 + (i / 7) * 0.66, 0.14)
				k.box(matte, c, Vector3(0.62, 0.54, 0.04), Color("c9a24a") if i % 3 else Color("2a1a10"), rot)
				k.box(matte, c + rot * Vector3(0, 0, 0.022), Vector3(0.50, 0.42, 0.01), Color.from_hsv(rng.randf_range(0.05, 0.62), 0.3, rng.randf_range(0.35, 0.7)), rot)
				k.box(matte, c + rot * Vector3(0, -0.12, 0.03), Vector3(0.26, 0.16, 0.005), Color("3a2c24"), rot)
				k.cylinder(matte, c + rot * Vector3(0, 0.05, 0.028), c + rot * Vector3(0, 0.05, 0.034), 0.075, Color("8a6046"), 14, true)
		"post":
			for i in 14:
				k.cylinder(metal, at.call(-2.6 + i * 0.4, 0.74, 1.2), at.call(-2.6 + i * 0.4, 1.9, 1.2), 0.012, Color("5a5a54"), 6)
			for i in 30:
				k.box(matte, at.call(-2.8 + (i % 15) * 0.4, 1.33 + (i / 15) * 0.45, 0.24), Vector3(0.3, 0.12, 0.2), Color("cdbb90"), rot)
			var box: Vector3 = at.call(2.75, 0, 2.0)   # pillar box
			k.cylinder(Mats.plain(0.4), box, box + Vector3(0, 1.25, 0), 0.24, Color("b01c14"), 22, true)
			k.cylinder(Mats.plain(0.4), box + Vector3(0, 1.25, 0), box + Vector3(0, 1.33, 0), 0.29, Color("8a140e"), 22, true)
			k.box(matte, box + rot * Vector3(0, 1.08, 0.235), Vector3(0.24, 0.035, 0.03), Color("0a0a0a"), rot)
			w._solid(Vector3(0.5, 1.3, 0.5), box + Vector3(0, 0.65, 0))
		"juice":
			for i in 46:                         # cane stacked against the wall
				var x := -2.8 + (i % 23) * 0.075
				k.cylinder(matte, at.call(x, 0.1, 0.5 + (i / 23) * 0.09), at.call(x + 0.1, 2.35, 0.16 + (i / 23) * 0.06), 0.022, Color.from_hsv(rng.randf_range(0.16, 0.24), 0.5, rng.randf_range(0.35, 0.6)), 6)
			var o: Vector3 = at.call(1.0, 0.74, 1.05)      # hand-turned crusher with its big wheel
			k.box(Mats.plain(0.4, 0.4), o + Vector3(0, 0.32, 0), Vector3(0.7, 0.64, 0.42), Color("1f6a34"), rot)
			for r in 3:
				k.cylinder(metal, o + rot * Vector3(-0.2 + r * 0.2, 0.42 + (r % 2) * 0.14, 0.2), o + rot * Vector3(-0.2 + r * 0.2, 0.42 + (r % 2) * 0.14, 0.27), 0.09, Color("c8c8c0"), 16, true)
			for r in 16:
				var a := TAU * r / 16.0
				var b := TAU * (r + 1) / 16.0
				var hub := o + rot * Vector3(0.62, 0.4, 0)
				k.cylinder(metal, hub + rot * Vector3(0, sin(a) * 0.5, cos(a) * 0.5), hub + rot * Vector3(0, sin(b) * 0.5, cos(b) * 0.5), 0.025, Color("a82a1c"), 6)
				if r % 4 == 0:
					k.cylinder(metal, hub, hub + rot * Vector3(0, sin(a) * 0.5, cos(a) * 0.5), 0.016, Color("a82a1c"), 6)
			for g in 8:
				var c: Vector3 = at.call(-1.6 + g * 0.17, 0.74, 1.15)
				k.cylinder(glass(), c, c + Vector3(0, 0.17, 0), 0.042, Color.WHITE, 10)
				k.cylinder(Mats.plain(0.2), c, c + Vector3(0, 0.13, 0), 0.038, Color("b5b04a"), 10, true)

## Things that are not shops: the 84 stop outside Merwans and the subway nobody wanted to use.
static func memories(w: World) -> void:
	var k := Kit.city()
	var iron := Mats.plain(0.5, 0.4)
	var stop := Vector3(-78.9, 0, -13.2)
	k.cylinder(iron, stop, stop + Vector3(0, 3.1, 0), 0.04, Color("d8d2c0"), 8)
	w._sign("८४", "84  BUS STOP", stop + Vector3(0, 2.75, 0), Vector2(1.0, 0.8), Vector3(-0.31, 0, 0.95), Color("9c1b12"), Color("f4ead0"))
	w._sign("८४", "84  BUS STOP", stop + Vector3(0, 2.75, -0.14), Vector2(1.0, 0.8), Vector3(0.31, 0, -0.95), Color("9c1b12"), Color("f4ead0"))
	for i in 4:
		w.waiting.append([stop + Vector3(1.3 + i * 0.1, 0, 0.3 + i * 0.85), -PI * 0.5 + w.rng.randf_range(-0.6, 0.6)])
	# the entrance only, for now; where exactly it stood is not known
	var rot := Basis(Vector3.UP, atan2(0.32, 0.95))
	var o := Vector3(-54.4, 0, -74.0)
	var wall := Mats.plain(0.9)
	var at := func(x: float, y: float, z: float) -> Vector3: return o + rot * Vector3(x, y, z)
	for s in [-1.0, 1.0]:
		k.box(wall, at.call(s * 1.3, 1.25, 0), Vector3(0.2, 2.5, 4.4), Color("a89a80"), rot)
		k.box(wall, at.call(s * 1.3, 0.5, 0.0), Vector3(0.22, 1.0, 4.42), Color("6a2a20"), rot)
		w._solid(Vector3(0.2, 2.5, 4.4), at.call(s * 1.3, 1.25, 0), rot)
	k.box(wall, at.call(0, 1.25, -2.1), Vector3(2.6, 2.5, 0.2), Color("4a4438"), rot)
	k.box(wall, at.call(0, 2.58, 0), Vector3(3.1, 0.16, 4.9), Color("8a8070"), rot)
	k.box(Mats.plain(0.3, 0.0, 1.6, Color("d8f0d0")), at.call(0, 2.46, -0.9), Vector3(0.9, 0.05, 0.06), Color.WHITE, rot)
	for i in 9:                                  # steps fading into the dark
		k.box(wall, at.call(0, 0.012 + i * 0.001, 1.9 - i * 0.44), Vector3(2.4, 0.02, 0.43), Color("7a7264").darkened(minf(0.97, i * 0.14)), rot)
		k.box(wall, at.call(0, 0.024 + i * 0.001, 2.09 - i * 0.44), Vector3(2.4, 0.012, 0.05), Color("c9a24a").darkened(minf(0.97, i * 0.14)), rot)
	w._solid(Vector3(2.4, 2.5, 0.2), at.call(0, 1.25, 0.6), rot)
	k.cylinder(iron, at.call(0, 0, 2.0), at.call(0, 1.0, 2.0), 0.025, Color("5a5a54"), 8)
	w._sign("सबवे वापरा · रक्षक आत आहे", "USE SUBWAY. GUARD IS INSIDE", at.call(0, 2.95, 2.4), Vector2(3.0, 0.62), rot.z, Color("e6dcbc"), Color("8a1610"))
	w.lamps.append(at.call(0, 2.2, 2.6))
	k.place(w)

## The station side of the lane, facing the depot.
static func food(w: World) -> void:
	var k := Kit.city()
	var wood := Mats.plain(0.85)
	var steel := Mats.plain(0.3, 0.8)
	var iron := Mats.plain(0.6, 0.5)
	var tarp: StandardMaterial3D = Mats.plain(0.45).duplicate()
	tarp.cull_mode = BaseMaterial3D.CULL_DISABLED
	var west := Vector3.LEFT
	for i in FOOD.size():
		var o := Vector3(17.2, 0, -4.5 - i * 4.1)
		var paint: Color = [Color("23558c"), Color("a5301f"), Color("c08a1c"), Color("2f6a4a")][i % 4]
		k.box(wood, o + Vector3(0, 0.45, 0), Vector3(0.95, 0.9, 2.6), paint)
		k.box(steel, o + Vector3(0, 0.92, 0), Vector3(1.05, 0.04, 2.7), Color("b9b9b2"))
		w._solid(Vector3(1.0, 1.7, 2.7), o + Vector3(0, 0.85, 0))
		for s in [-1.0, 1.0]:
			for x in [-0.6, 0.75]:
				k.cylinder(wood, o + Vector3(x, 0, s * 1.4), o + Vector3(x, 2.55, s * 1.4), 0.03, Color("6d5535"), 6)
		var cloth := paint.darkened(0.2) if i % 2 else Color("1f4f8f")
		var tip := [o + Vector3(-1.25, 2.3, -1.6), o + Vector3(-1.25, 2.3, 1.6), o + Vector3(0.95, 2.65, 1.6), o + Vector3(0.95, 2.65, -1.6)]
		var mid := o + Vector3(-0.1, 2.36, 0)
		for e in 4:
			var n: Vector3 = (tip[(e + 1) % 4] - mid).cross(tip[e] - mid).normalized()
			k.tri(tarp, tip[e], tip[(e + 1) % 4], mid, n if n.y > 0.0 else -n, cloth)
		k.cylinder(Mats.plain(0.3, 0.0, 9.0, Color("ffc070")), o + Vector3(-0.2, 2.18, 0), o + Vector3(-0.2, 2.06, 0), 0.045, Color.WHITE, 8, true)
		if i % 2 == 0:
			w.lamps.append(o + Vector3(-1.0, 2.25, -2.05))
		# stove, blue flame, and a wide kadhai of hot oil or a kettle
		var pan := o + Vector3(0, 0.94, 0.75)
		k.cylinder(iron, pan, pan + Vector3(0, 0.12, 0), 0.20, Color("1a1a1a"), 12, true)
		k.cylinder(Mats.plain(0.5, 0.0, 6.0, Color("4a8cff")), pan + Vector3(0, 0.12, 0), pan + Vector3(0, 0.15, 0), 0.13, Color.WHITE, 12, true)
		if FOOD[i][1] == "TEA":
			k.cylinder(steel, pan + Vector3(0, 0.15, 0), pan + Vector3(0, 0.42, 0), 0.17, Color("b8b4a8"), 14, true)
			for g in 12:
				var cup := o + Vector3(-0.3 + (g % 3) * 0.12, 0.94, -0.9 + (g / 3) * 0.13)
				k.cylinder(wood, cup, cup + Vector3(0, 0.09, 0), 0.033, Color("a8683a"), 8, true)
		else:
			k.cylinder(iron, pan + Vector3(0, 0.15, 0), pan + Vector3(0, 0.28, 0), 0.36, Color("17120e"), 18)
			k.cylinder(Mats.plain(0.08), pan + Vector3(0, 0.24, 0), pan + Vector3(0, 0.25, 0), 0.34, Color("7a4a12"), 18, true)
			for g in 9:
				ball(k, wood, pan + Vector3(cos(g * 0.7) * 0.09 * (g % 4), 0.26, sin(g * 0.7) * 0.09 * (g % 4)), 0.05, Color("d08a1e"))
			var tray := o + Vector3(-0.05, 0.95, -0.15)
			k.cylinder(steel, tray, tray + Vector3(0, 0.03, 0), 0.34, Color("cfcfc8"), 18, true)
			for layer in 4:
				var count := [13, 9, 5, 1][layer] as int
				for g in count:
					var r := 0.0 if count == 1 else 0.27 - layer * 0.075
					ball(k, wood, tray + Vector3(cos(g * TAU / count) * r, 0.07 + layer * 0.075, sin(g * TAU / count) * r), 0.055, Color("c98420").lightened(w.rng.randf() * 0.12))
			for g in 24:   # ladi pav, torn off in slabs
				k.box(wood, o + Vector3(-0.25 + (g % 4) * 0.115, 0.985 + (g / 12) * 0.075, -0.95 + (g / 4 % 3) * 0.115), Vector3(0.108, 0.07, 0.108), Color("cf9350").lightened(w.rng.randf() * 0.15))
		_steam(w, pan + Vector3(0, 0.35, 0))
		w._sign(FOOD[i][0], FOOD[i][1], o + Vector3(-0.56, 0.48, 0), Vector2(2.4, 0.66), west, Color("c9ab62"), Color("6b140d"))
		if i != 1:          # the tea stall belongs to Baban, who is part of the story
			w.waiting.append([o + Vector3(1.0, 0, 0.5), -PI * 0.5])
		if i != 1:
			w.waiting.append([o + Vector3(-1.25, 0, -0.5), PI * 0.5 + w.rng.randf_range(-0.4, 0.4)])
		if i % 2 == 0:
			w.waiting.append([o + Vector3(-1.35, 0, 0.6), PI * 0.5 + w.rng.randf_range(-0.7, 0.7)])
	k.place(w)

static func _steam(w: World, at: Vector3) -> void:
	var g := GPUParticles3D.new()
	g.amount = 12
	g.lifetime = 2.2
	g.preprocess = 2.0
	g.position = at
	g.visibility_range_end = 45.0
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.15
	m.direction = Vector3(0.2, 1, 0.1)
	m.spread = 12.0
	m.initial_velocity_min = 0.35
	m.initial_velocity_max = 0.6
	m.gravity = Vector3(0.12, 0.1, 0)
	m.scale_min = 0.5
	m.scale_max = 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.95, 0.88, 0.0))
	ramp.set_color(1, Color(1, 0.95, 0.88, 0.0))
	ramp.add_point(0.25, Color(1, 0.95, 0.88, 0.07))
	m.color_ramp = GradientTexture1D.new()
	m.color_ramp.gradient = ramp
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	puff.gradient = Gradient.new()
	puff.gradient.set_color(0, Color.WHITE)
	puff.gradient.set_color(1, Color(1, 1, 1, 0))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = puff
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.8
	mat.distance_fade_max_distance = 3.0
	q.material = mat
	g.draw_pass_1 = q
	w.add_child(g)

## The long run of stops on the lane north of the depot, on the left of the one-way traffic, plus
## two shelters inside the depot where today's map marks platforms.
static func stops(w: World) -> void:
	var k := Kit.city()
	var a := Vector2(-3.5, -78.8)
	var b := Vector2(-53.0, -97.3)
	var d := (b - a).normalized()
	var left := Vector2(d.y, -d.x)
	if left.y < 0.0:
		left = -left
	var routes := ["221 · 251", "252 · 259", "254 · 266", "242 · 249", "203 · 225"]
	for i in 5:
		var c := a + d * (4.5 + i * 10.4) + left * 5.75
		_shelter(w, k, Vector3(c.x, 0, c.y), Basis(Vector3.UP, atan2(-left.x, -left.y)), routes[i])
	for c in [[Vector2(-3.0, -41.0), "ring"], [Vector2(-16.0, -45.2), "ring"]]:
		_shelter(w, k, Vector3(c[0].x, 0, c[0].y), Basis(Vector3.UP, atan2(-0.31, 0.95)), "अंधेरी स्थानक (प.)")
	k.place(w)
	w._sign("बेस्ट बस स्थानक", "ANDHERI STATION (WEST)", Vector3(-24, 4.3, 8.0), Vector2(9.0, 1.3), Vector3.FORWARD, Color("9c1b12"), Color("f4ead0"))
	var posts := Kit.new()
	for x in [-28.0, -20.0]:
		posts.cylinder(Mats.plain(0.5, 0.4), Vector3(x, 0, 8.1), Vector3(x, 5.0, 8.1), 0.08, Color("5a5a55"), 8)
	posts.place(w)

## Local z faces the road.
static func _shelter(w: World, k: Kit, c: Vector3, rot: Basis, routes: String) -> void:
	var iron := Mats.plain(0.5, 0.4)
	var tin := Mats.textured("corrugated_iron_02", 0.35)
	var red := Color("9c1b12")
	for x in [-3.1, 0.0, 3.1]:
		k.cylinder(iron, c + rot * Vector3(x, 0, -0.75), c + rot * Vector3(x, 2.75, -0.75), 0.055, red, 8)
		k.cylinder(iron, c + rot * Vector3(x, 2.7, -0.75), c + rot * Vector3(x, 2.95, 0.85), 0.04, red, 6)
	w._solid(Vector3(6.4, 1.2, 0.2), c + rot * Vector3(0, 0.6, -0.75), rot)
	var r0 := c + rot * Vector3(-3.5, 2.78, -0.95)
	var r1 := c + rot * Vector3(3.5, 2.78, -0.95)
	var r2 := c + rot * Vector3(3.5, 3.0, 1.0)
	var r3 := c + rot * Vector3(-3.5, 3.0, 1.0)
	for s in [1.0, -1.0]:
		k.quad(tin, r0, r1, r2, r3, Vector3.UP * s, Color("8f8a80"), Rect2(0, 0, 7, 2))
	k.box(iron, c + rot * Vector3(0, 0.48, -0.55), Vector3(5.6, 0.05, 0.34), Color("6b6b66"), rot)
	k.box(Mats.plain(0.6), c + rot * Vector3(0, 1.55, -0.78), Vector3(6.1, 1.0, 0.04), Color("7d7358"), rot)
	k.box(Mats.plain(0.3, 0.0, 4.0, Color("dff0e4")), c + rot * Vector3(0, 2.78, 0.1), Vector3(1.2, 0.05, 0.06), Color.WHITE, rot)
	w.lamps.append(c + rot * Vector3(0, 2.5, 0.3))
	var flag := c + rot * Vector3(3.9, 0, 0.75)
	k.cylinder(iron, flag, flag + Vector3(0, 3.1, 0), 0.04, Color("d8d2c0"), 8)
	w._sign("बस थांबा", routes, flag + Vector3(0, 2.75, 0), Vector2(1.0, 0.72), rot.z, red, Color("f4ead0"))
	w._sign(routes, "BUS STOP", c + rot * Vector3(0, 3.2, 0.98), Vector2(4.2, 0.42), rot.z, Color("c9b98f"), red)
	for i in w.rng.randi_range(2, 4):
		w.waiting.append([c + rot * Vector3(-2.4 + i * 1.3, 0, w.rng.randf_range(0.0, 0.6)), atan2(rot.z.x, rot.z.z) + w.rng.randf_range(-0.9, 0.9)])
