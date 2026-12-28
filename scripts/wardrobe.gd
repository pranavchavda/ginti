class_name Wardrobe
extends RefCounted
## Saris and Punjabi suits. The free character models have neither, so the cloth is built here around
## the body's measurements and bound to the same skeleton. Skeleton space: metres, y up, facing +z.

const CLOTH := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 ground : source_color;
uniform vec3 edge : source_color;
uniform float motif = 0.0;
void fragment() {
	float border = 1.0 - smoothstep(0.055, 0.060, COLOR.r * 0.5);
	float line = smoothstep(0.070, 0.073, COLOR.r * 0.5) * (1.0 - smoothstep(0.080, 0.083, COLOR.r * 0.5));
	vec2 cell = UV / 0.055;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	float dots = 1.0 - smoothstep(0.13, 0.19, length(fract(cell) - 0.5));
	vec3 c = mix(ground, edge, max(max(border, line), dots * motif));
	ALBEDO = c * (0.94 + 0.06 * sin(UV.x * 900.0) * sin(UV.y * 900.0));
	ROUGHNESS = mix(0.72, 0.42, border);
	SPECULAR = 0.35;
}"""

# height, half width, front, back: the torso with room for cloth
const BODY := [[0.72, 0.195, 0.125, -0.150], [0.92, 0.195, 0.130, -0.178], [1.02, 0.172, 0.125, -0.158], [1.10, 0.155, 0.122, -0.135],
	[1.20, 0.155, 0.130, -0.140], [1.30, 0.165, 0.132, -0.162], [1.40, 0.150, 0.075, -0.150], [1.50, 0.110, 0.030, -0.120]]

static var meshes := {}
static var trimmed := {}

static func dress(p: Person, who: String, style: String, ground: Color, edge: Color, second: Color, motif: float) -> void:
	var skel := p.skeleton
	var key := who + style
	if not meshes.has(key):
		meshes[key] = _sari(skel) if style == "sari" else _suit(skel)
	for part in meshes[key]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		var m := ShaderMaterial.new()
		m.shader = Mats.shader(CLOTH)
		m.set_shader_parameter("ground", second if part[1] else ground)
		m.set_shader_parameter("edge", second if part[1] else edge)
		m.set_shader_parameter("motif", 0.0 if part[1] else motif)
		mi.material_override = m
		skel.add_child(mi)
		mi.skin = skel.create_skin_from_rest_transforms()
		mi.skeleton = NodePath("..")
	for mi: MeshInstance3D in p.model.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == skel and mi.material_override:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat and String(mi.mesh.surface_get_material(i).resource_name).ends_with("body"):
				var bare := who.ends_with("08")
				mat.set_shader_parameter("tailored", true)
				mat.set_shader_parameter("dye", second if style == "sari" else ground)
				mat.set_shader_parameter("dye_legs", second)
				mat.set_shader_parameter("skin_to", 0.56 if bare else 0.30)
				mat.set_shader_parameter("legs_from", 0.56 if bare else 0.615)
				mat.set_shader_parameter("lift", 1.0 if bare else 2.0)
		mi.mesh = _without_legs(who, mi.mesh)

## The legs are hidden by cloth; removing them means they can never poke through it.
static func _without_legs(who: String, from: Mesh) -> Mesh:
	var key := who + str(from.get_instance_id())
	if trimmed.has(key):
		return trimmed[key]
	var out := ArrayMesh.new()
	for i in from.get_surface_count():
		var arr := from.surface_get_arrays(i)
		if String(from.surface_get_material(i).resource_name).ends_with("body"):
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var keep := PackedInt32Array()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				var hidden := true
				for c in 3:
					var q := v[idx[t + c]]
					hidden = hidden and q.z > 0.13 and q.z < 0.95 and absf(q.x) < 0.24
				if not hidden:
					keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
			arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, from.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(i, from.surface_get_material(i))
	trimmed[key] = out
	return out

static func _girth(y: float) -> Array:
	for i in BODY.size() - 1:
		if y <= BODY[i + 1][0]:
			var t := clampf((y - BODY[i][0]) / (BODY[i + 1][0] - BODY[i][0]), 0.0, 1.0)
			return [lerpf(BODY[i][1], BODY[i + 1][1], t), lerpf(BODY[i][2], BODY[i + 1][2], t), lerpf(BODY[i][3], BODY[i + 1][3], t)]
	return [BODY[-1][1], BODY[-1][2], BODY[-1][3]]

# --- weights: which bones carry a point of cloth -------------------------------------------

static func _legs(p: Vector3, hang: float) -> Dictionary:
	var hip := smoothstep(hang, 1.0, p.y)
	var left := smoothstep(-0.11, 0.11, p.x)
	var shin := smoothstep(0.58, 0.30, p.y) * 0.75
	return {"Bip01 Pelvis": hip, "Bip01 L Thigh": (1.0 - hip) * left * (1.0 - shin), "Bip01 R Thigh": (1.0 - hip) * (1.0 - left) * (1.0 - shin),
		"Bip01 L Calf": (1.0 - hip) * left * shin, "Bip01 R Calf": (1.0 - hip) * (1.0 - left) * shin}

static func _trunk(p: Vector3) -> Dictionary:
	var stops := [[0.98, "Bip01 Pelvis"], [1.08, "Bip01 Spine"], [1.20, "Bip01 Spine1"], [1.32, "Bip01 Spine2"]]
	for i in stops.size() - 1:
		if p.y < stops[i + 1][0]:
			var t := smoothstep(stops[i][0], stops[i + 1][0], p.y)
			return {stops[i][1]: 1.0 - t, stops[i + 1][1]: t}
	var arm := smoothstep(1.34, 1.42, p.y) * smoothstep(0.03, 0.10, absf(p.x)) * 0.5
	return {"Bip01 Spine2": 1.0 - arm, ("Bip01 L Clavicle" if p.x > 0.0 else "Bip01 R Clavicle"): arm}

# --- building ------------------------------------------------------------------------------

## rows[i][j] = [position, distance to the nearest border, uv in metres]
static func _cloth(skel: Skeleton3D, rows: Array, wrap: bool, carry: Callable, centre := Vector3(0, 1, -0.02)) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	var wide: int = rows[0].size()
	for i in rows.size():
		for j in wide:
			var p: Vector3 = rows[i][j][0]
			var before := (j - 1 + wide - 1) % (wide - 1) if wrap else maxi(j - 1, 0)
			var after := (j + 1) % (wide - 1) if wrap else mini(j + 1, wide - 1)
			var a: Vector3 = rows[i][after][0] - rows[i][before][0]
			var b: Vector3 = rows[mini(i + 1, rows.size() - 1)][j][0] - rows[maxi(i - 1, 0)][j][0]
			var normal := a.cross(b).normalized()
			var out := Vector3(p.x - centre.x, maxf(0.0, p.y - 1.36) * 6.0, p.z - centre.z)
			v.append(p)
			n.append(normal if normal.dot(out) > 0.0 else -normal)
			col.append(Color(clampf(rows[i][j][1] / 0.5, 0.0, 1.0), 0, 0))
			uv.append(rows[i][j][2])
			var w: Dictionary = carry.call(p)
			var list := []
			for name in w:
				if w[name] > 0.001:
					list.append([w[name], skel.find_bone(name)])
			list.sort_custom(func(x, y): return x[0] > y[0])
			var sum := 0.0
			for e in list.slice(0, 4):
				sum += e[0]
			for e in 4:
				bones.append(list[e][1] if e < list.size() else 0)
				weights.append(list[e][0] / sum if e < list.size() else 0.0)
	for i in rows.size() - 1:
		for j in wide - 1:
			var q := [i * wide + j, i * wide + j + 1, (i + 1) * wide + j + 1, (i + 1) * wide + j]
			var face := (v[q[2]] - v[q[0]]).cross(v[q[1]] - v[q[0]])
			if face.dot(n[q[0]] + n[q[2]]) < 0.0:
				q = [q[0], q[3], q[2], q[1]]
			idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## A skirt from `levels` of [height, half width, front, back]; `pleats` gathers the front.
static func _skirt(skel: Skeleton3D, levels: Array, pleats: float, hang: float) -> ArrayMesh:
	var rows := []
	for i in range(0, 15):
		var t := i / 14.0 * (levels.size() - 1)
		var k := mini(int(t), levels.size() - 2)
		var l := []
		for c in 4:
			l.append(lerpf(levels[k][c], levels[k + 1][c], t - k))
		var row := []
		for j in 49:
			var a := TAU * j / 48.0
			var mid: float = (l[2] + l[3]) * 0.5
			var deep: float = (l[2] - l[3]) * 0.5
			var fall: float = clampf((levels[0][0] - l[0]) / 0.5, 0.15, 1.0)
			var ripple := sin(a * 24.0 + PI * 0.5) * 0.013 * pleats * smoothstep(0.72, 0.95, sin(a)) * fall + sin(a * 5.0 + 0.7) * 0.007 * fall
			row.append([Vector3(cos(a) * (l[1] + ripple), l[0], mid + sin(a) * (deep + ripple)), l[0] - levels[-1][0], Vector2(a * 0.2, l[0])])
		rows.append(row)
	return _cloth(skel, rows, true, func(p): return _legs(p, hang))

## A length of cloth along a path of [centre, half-width vector], kept outside the body.
static func _drape(skel: Skeleton3D, path: Array) -> ArrayMesh:
	var rows := []
	var run := 0.0
	var steps := (path.size() - 1) * 5
	var last := Vector3.ZERO
	var spine := []
	for i in steps + 1:
		var t := float(i) / steps * (path.size() - 1)
		var k := mini(int(t), path.size() - 2)
		var f := t - k
		var e := []
		for c in 2:
			e.append((path[k][c] as Vector3).cubic_interpolate(path[k + 1][c], path[maxi(k - 1, 0)][c], path[mini(k + 2, path.size() - 1)][c], f))
		if i > 0:
			run += last.distance_to(e[0])
		last = e[0]
		spine.append([e[0], e[1], run])
	for s in spine:
		var row := []
		for j in 11:
			var u := j / 5.0 - 1.0
			var p: Vector3 = s[0] + s[1] * u
			var push := 0.010 + 0.006 * sin(u * 8.0)
			if p.y < 1.43:
				var g := _girth(p.y)
				var mid: float = (g[1] + g[2]) * 0.5
				var deep: float = (g[1] - g[2]) * 0.5 + push
				var e := sqrt(pow(p.x / (g[0] + push), 2.0) + pow((p.z - mid) / deep, 2.0))
				if e < 1.0:
					var out := 1.0 / maxf(e, 0.35)
					p = Vector3(p.x * out, p.y, mid + (p.z - mid) * out)
			var half: float = s[1].length()
			row.append([p, minf(half * (1.0 - absf(u)) + 0.02, minf(run - s[2], 0.5)), Vector2(u * half, s[2])])
		rows.append(row)
	return _cloth(skel, rows, false, _trunk)

static func _sari(skel: Skeleton3D) -> Array:
	var skirt := _skirt(skel, [[1.045, 0.166, 0.122, -0.150], [0.92, 0.200, 0.135, -0.185], [0.70, 0.205, 0.140, -0.175], [0.40, 0.215, 0.160, -0.180], [0.035, 0.250, 0.215, -0.215]], 1.0, 0.72)
	# right hip, across the front, over the left shoulder, and down the back
	var pallu := _drape(skel, [[Vector3(-0.17, 1.00, -0.02), Vector3(0, 0.07, 0)], [Vector3(-0.12, 1.07, 0.11), Vector3(-0.03, 0.10, 0)], [Vector3(-0.02, 1.17, 0.15), Vector3(-0.07, 0.11, 0)],
		[Vector3(0.06, 1.29, 0.14), Vector3(-0.09, 0.07, 0)], [Vector3(0.10, 1.40, 0.055), Vector3(-0.065, 0.015, 0)], [Vector3(0.112, 1.445, -0.055), Vector3(-0.050, 0.012, 0)],
		[Vector3(0.10, 1.38, -0.155), Vector3(-0.070, 0, 0)], [Vector3(0.08, 1.20, -0.17), Vector3(-0.095, 0, 0)], [Vector3(0.07, 0.96, -0.20), Vector3(-0.110, 0, 0)], [Vector3(0.065, 0.66, -0.225), Vector3(-0.120, 0, 0)]])
	return [[skirt, false], [pallu, false]]

static func _suit(skel: Skeleton3D) -> Array:
	var tunic := _skirt(skel, [[1.10, 0.150, 0.118, -0.130], [0.92, 0.200, 0.135, -0.182], [0.72, 0.222, 0.165, -0.190], [0.46, 0.250, 0.205, -0.215]], 0.0, 0.72)
	var parts := [[tunic, false]]
	for s in [1.0, -1.0]:      # loose salwar, gathered at the ankle
		var rows := []
		for l in [[0.60, 0.078], [0.52, 0.086], [0.40, 0.096], [0.28, 0.098], [0.18, 0.092], [0.11, 0.062], [0.075, 0.066]]:
			var t: float = clampf((0.92 - l[0]) / 0.82, 0.0, 1.0)
			var c := Vector3(s * lerpf(0.088, 0.118, t), l[0], lerpf(0.0, -0.058, t) + 0.005)
			var row := []
			for j in 17:
				var a := TAU * j / 16.0
				var r: float = l[1] + sin(a * 6.0) * 0.004
				row.append([c + Vector3(cos(a) * r, 0, sin(a) * r), 0.5, Vector2(a * 0.1, l[0])])
			rows.append(row)
		var side := "L" if s > 0.0 else "R"
		parts.append([_cloth(skel, rows, true, func(p): return {"Bip01 %s Thigh" % side: smoothstep(0.42, 0.56, p.y), "Bip01 %s Calf" % side: 1.0 - smoothstep(0.42, 0.56, p.y)}, Vector3(s * 0.105, 0, -0.03)), true])
	# dupatta: across the chest, over both shoulders, ends down the back
	parts.append([_drape(skel, [[Vector3(-0.11, 0.84, -0.205), Vector3(0.06, 0, 0)], [Vector3(-0.115, 1.12, -0.17), Vector3(0.055, 0, 0)], [Vector3(-0.112, 1.36, -0.16), Vector3(0.050, 0, 0)], [Vector3(-0.108, 1.447, -0.055), Vector3(0.042, 0.010, 0)],
		[Vector3(-0.09, 1.37, 0.085), Vector3(0.045, 0.035, 0)], [Vector3(0.0, 1.27, 0.145), Vector3(0, 0.060, 0)], [Vector3(0.09, 1.37, 0.085), Vector3(-0.045, 0.035, 0)],
		[Vector3(0.108, 1.447, -0.055), Vector3(-0.042, 0.010, 0)], [Vector3(0.112, 1.36, -0.16), Vector3(-0.050, 0, 0)], [Vector3(0.115, 1.12, -0.17), Vector3(-0.055, 0, 0)], [Vector3(0.11, 0.84, -0.205), Vector3(-0.06, 0, 0)]]), true])
	return parts
