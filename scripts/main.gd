extends Node3D
## Ginti: free roam, no missions yet. Walk, run, take any vehicle that has stopped.
## Screenshots: godot -- --shots=<folder>

const START := Vector3(4.0, 0.1, 6.0)

var world: World
var body: CharacterBody3D
var ginti: Person
var cam: Camera3D
var yaw := PI * 0.1
var pitch := -0.12
var car: Node3D            # what the player is driving
var speed := 0.0
var steer := 0.0
var traffic: Array[Dictionary] = []
var crowd: Array[Dictionary] = []
var lights: Array[OmniLight3D] = []
var rain: GPUParticles3D
var hint: Label
var place: Label
var rng := RandomNumberGenerator.new()
var shots := ""
var audio: Sounds
var story: MissionCutting
var frozen := false          # a scene is playing
var prompt := ""             # what E does right now, when the story needs it
var shot := []               # [camera position, target] while a scene is playing

func _ready() -> void:
	rng.seed = 29
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	for a in {fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], run = [KEY_SHIFT], use = [KEY_E, KEY_F], brake = [KEY_SPACE]}.keys():
		InputMap.add_action(a)
	var keys := {fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], run = [KEY_SHIFT], use = [KEY_E, KEY_F], brake = [KEY_SPACE]}
	for a in keys:
		for code in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(a, e)
	_sky()
	world = World.new()
	add_child(world)
	world.build()
	_player()
	_traffic()
	_crowd()
	_rain()
	_hud()
	audio = Sounds.new()
	add_child(audio)
	audio.setup(self)
	if "--quiet" in OS.get_cmdline_user_args():   # for measuring what sound costs
		audio.set_physics_process(false)
	for i in 12:
		var o := OmniLight3D.new()
		o.light_color = Color("ff9d45")
		o.light_energy = 5.0
		o.omni_range = 15.0
		o.omni_attenuation = 1.3
		add_child(o)
		lights.append(o)
	for c in ["talk", "nervous", "listen"]:
		ginti.add_clip(c, "res://characters/anim/m_%s.fbx" % c)
	story = MissionCutting.new()
	story.bot = "--mission" in OS.get_cmdline_user_args()
	add_child(story)
	if story.bot:
		Engine.time_scale = 4.0
		await story.start(self)
		get_tree().quit()
	elif shots != "":
		_take_shots()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		story.start(self)

func _sky() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://textures/sky.hdr")
	pan.energy_multiplier = 0.55
	sky.sky_material = pan
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, 2.4, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.4
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_light_color = Color("8d7f80")
	env.fog_light_energy = 0.55
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffb27a")
	sun.light_energy = 0.9
	sun.rotation = Vector3(deg_to_rad(-17), deg_to_rad(-68), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

func _player() -> void:
	body = CharacterBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.28
	c.shape.height = 1.78
	c.position.y = 0.89
	body.add_child(c)
	body.position = START
	add_child(body)
	ginti = Person.new().setup("Male_Adult_11", Color("8a3020"), 1.0, Color(0.50, 0.36, 0.27))
	ginti.rotation.y = PI
	body.add_child(ginti)
	ginti.play("idle")
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.08
	cam.far = 900
	add_child(cam)
	cam.make_current()

## Joins one-way pieces of the same street into long lines that traffic can follow.
func _routes(kinds: Array) -> Array[PackedVector2Array]:
	var parts: Array[PackedVector2Array] = []
	for r in world.roads:
		if r.kind in kinds:
			parts.append(r.pts.duplicate())
	var joined := true
	while joined:
		joined = false
		for i in parts.size():
			for j in parts.size():
				if i != j and not joined and parts[i][-1].distance_to(parts[j][0]) < 1.0:
					var turn := (parts[i][-1] - parts[i][-2]).normalized().dot((parts[j][1] - parts[j][0]).normalized())
					if turn > 0.6:
						parts[i].append_array(parts[j].slice(1))
						parts.remove_at(j)
						joined = true
			if joined:
				break
	return parts

func _length(p: PackedVector2Array) -> float:
	var t := 0.0
	for i in p.size() - 1:
		t += p[i].distance_to(p[i + 1])
	return t

func _along(p: PackedVector2Array, dist: float) -> Array:
	for i in p.size() - 1:
		var l := p[i].distance_to(p[i + 1])
		if dist <= l or i == p.size() - 2:
			var d := (p[i + 1] - p[i]).normalized()
			return [p[i] + d * minf(dist, l), d]
		dist -= l
	return [p[0], Vector2.UP]

func _traffic() -> void:
	var mix := ["taxi", "auto", "auto", "saloon", "auto", "taxi", "bus", "auto"]
	var n := 0
	for route in _routes(["primary", "tertiary"]):
		var length := _length(route)
		if length < 90.0:
			continue
		var at := 10.0
		while at < length - 10.0 and n < 60:
			if _along(route, at)[0].length() > 300.0:
				at += 20.0
				continue
			var kind: String = mix[rng.randi() % mix.size()]
			var v := Vehicles.build(kind)
			_hull(v, kind)
			Vehicles.add_driver(v)
			add_child(v)
			traffic.append({node = v, route = route, length = length, at = at, speed = 0.0, top = rng.randf_range(5.0, 8.5), lane = rng.randf_range(-1.7, 1.7), size = 5.0 if kind == "bus" else 2.2, free = false})
			at += rng.randf_range(12.0, 26.0)
			n += 1
	# parked: taxis and autos waiting at the station, a bus in the bay
	for p in [["taxi", Vector3(3.8, 0, -8), 0.0], ["auto", Vector3(4.0, 0, -14.5), 0.05], ["auto", Vector3(3.9, 0, -18.5), -0.04], ["auto", Vector3(4.1, 0, -22.5), 0.03],
			["bus", Vector3(-9.0, 0, -12), 0.12], ["bus", Vector3(-14.0, 0, -10), 0.12], ["bus", Vector3(-21.0, 0, -14), 0.12], ["bus", Vector3(-26.0, 0, -13), 0.12], ["bus", Vector3(-33.0, 0, -18), 0.12], ["bus", Vector3(-38.0, 0, -15), 0.12], ["taxi", Vector3(3.6, 0, 19), 0.0], ["saloon", Vector3(3.9, 0, 33), 0.02],
			# the rickshaw stand opposite the Irani cafe on the corner
			["auto", Vector3(14.7, 0, -47.0), 0.0], ["auto", Vector3(14.8, 0, -50.6), 0.02], ["auto", Vector3(14.7, 0, -54.2), -0.02], ["auto", Vector3(14.7, 0, -57.8), 0.0], ["auto", Vector3(14.8, 0, -61.4), 0.03]]:
		var v := Vehicles.build(p[0])
		_hull(v, p[0])
		add_child(v)
		v.position = p[1]
		v.rotation.y = p[2]
		traffic.append({node = v, free = true, speed = 0.0, size = 2.2})
	_drive_traffic(0.0)

func _hull(v: Node3D, kind: String) -> void:
	var size: Vector3 = {taxi = Vector3(1.5, 1.4, 3.9), saloon = Vector3(1.5, 1.4, 3.9), auto = Vector3(1.3, 1.7, 2.6), bus = Vector3(2.4, 4.3, 9.2)}[kind]
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position.y = size.y * 0.5 + 0.15
	b.add_child(c)
	v.add_child(b)
	v.set_meta("hull", b)

func _drive_traffic(dt: float) -> void:
	var me := car.position if car else body.position
	var turn := 0
	for t in traffic:
		if t.free:
			continue
		var want: float = t.top
		turn += 1
		var look := dt == 0.0 or (turn + Engine.get_physics_frames()) % 4 == 0
		if not look:          # each driver checks the road ahead 15 times a second
			want = t.get("clear", want)
		for o in traffic if look else []:
			if o != t and o.node != null:
				var rel: Vector3 = o.node.position - t.node.position
				var ahead := -rel.dot(t.node.basis.z)
				if ahead > 0.0 and ahead < t.size + o.size + 3.5 + t.speed * 0.8 and absf(rel.dot(t.node.basis.x)) < 1.7:
					want = minf(want, maxf(0.0, (ahead - t.size - o.size - 1.2) * 0.8))
		t.clear = want
		var r: Vector3 = me - t.node.position
		var gap := -r.dot(t.node.basis.z)
		if gap > 0.0 and gap < t.size + 5.0 + t.speed and absf(r.dot(t.node.basis.x)) < 1.6:
			want = 0.0
		t.speed = move_toward(t.speed, want, (7.0 if want < t.speed else 2.2) * dt)
		t.at = fmod(t.at + t.speed * dt, t.length)
		var here := _along(t.route, t.at)
		var next := _along(t.route, minf(t.at + 3.0, t.length))
		var d: Vector2 = (next[0] - here[0]).normalized() if t.at < t.length - 1.0 else here[1]
		var p: Vector2 = here[0] + Vector2(-d.y, d.x) * t.lane
		t.node.position = Vector3(p.x, 0.03, p.y)
		t.node.rotation.y = lerp_angle(t.node.rotation.y, atan2(-d.x, -d.y), 1.0 if dt == 0.0 else minf(1.0, dt * 5.0))

const MEN := [["Male_Adult_14", Color(0.75, 0.6, 0.5)], ["Male_Adult_08", Color(0.95, 0.85, 0.6)], ["Male_Adult_14", Color(0.8, 0.8, 0.85)], ["Male_Adult_15", Color(0.92, 0.9, 0.85)],
	["Business_Male_06", Color(0.9, 0.9, 0.88)], ["Male_Adult_08", Color(0.7, 0.9, 0.75)], ["Business_Male_06", Color(0.85, 0.72, 0.6)]]

## A passer-by. Women mostly wear saris and Punjabi suits; a burqa is seen now and then.
func _anyone(as_who := "") -> Person:
	var skin := Color(0.62, 0.46, 0.36) * rng.randf_range(0.7, 1.15)
	var roll := rng.randf()
	if as_who == "burqa" or (as_who == "" and roll < 0.02):
		return Person.new().setup("Female_Adult_10", Color.WHITE, 0.0, skin)
	if as_who == "" and roll > 0.40:
		var l: Array = MEN[rng.randi() % MEN.size()]
		return Person.new().setup(l[0], l[1], 0.0, skin)
	var sari := as_who == "sari" or (as_who == "" and roll < 0.27)
	# only the second model has long sleeves, but a headscarf is part of its head: keep it to a few
	var scarf := as_who == "scarf" or (as_who == "" and not sari and rng.randf() < 0.2)
	var who := "Female_Adult_06" if scarf else "Female_Adult_08"
	var p := Person.new().setup(who, Color.WHITE, 0.0, skin)
	var hue := rng.randf()
	var cloth := Color.from_hsv(hue, rng.randf_range(0.40, 0.75), rng.randf_range(0.28, 0.58) * (0.72 if hue > 0.18 and hue < 0.45 else 1.0))
	var edge := Color("c59a3c") if rng.randf() < 0.5 else Color.from_hsv(fmod(hue + rng.randf_range(0.3, 0.6), 1.0), 0.75, 0.42)
	var second := Color.from_hsv(fmod(hue + rng.randf_range(0.35, 0.65), 1.0), 0.55, 0.45) if rng.randf() < 0.6 else (cloth.darkened(0.35) if sari else Color("d8d0c0"))
	Wardrobe.dress(p, who, "sari" if sari else "suit", cloth, edge, second, 0.8 if rng.randf() < 0.5 else 0.0)
	return p

func _crowd() -> void:
	for i in 44:
		var side_road: Dictionary = world.roads[rng.randi() % world.roads.size()]
		var tries := 0
		while tries < 60 and (side_road.pts[0].length() > 150.0 and side_road.pts[-1].length() > 150.0 or side_road.kind == "secondary"):
			side_road = world.roads[rng.randi() % world.roads.size()]
			tries += 1
		var p := _anyone()
		add_child(p)
		p.play("walk", rng.randf_range(0.85, 1.1))
		p.anim.seek(rng.randf(), true)
		p.scale = Vector3.ONE * rng.randf_range(0.92, 1.0)
		var length := _length(side_road.pts)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		crowd.append({node = p, route = side_road.pts, length = length, at = rng.randf() * length, way = 1.0 if rng.randf() < 0.5 else -1.0, off = side * (side_road.half + rng.randf_range(0.7, 1.7)), speed = rng.randf_range(1.05, 1.4)})
	# the crowd on foot outside the station
	for i in 26:
		var p := _anyone()
		add_child(p)
		p.play("walk", rng.randf_range(0.85, 1.1))
		p.anim.seek(rng.randf(), true)
		var x := rng.randf_range(1.2, 2.9) if i % 2 else rng.randf_range(14.6, 15.0)
		var start := 14.0 if i % 2 else 42.0       # the shop-houses begin south of here on that side
		var line := PackedVector2Array([Vector2(x, start), Vector2(x, -38)])
		crowd.append({node = p, route = line, length = start + 38.0, at = rng.randf() * (start + 38.0), way = 1.0 if i % 4 < 2 else -1.0, off = 0.0, speed = rng.randf_range(1.05, 1.4)})
	# queues, customers and stallholders
	for i in world.waiting.size():
		var p := _anyone()
		add_child(p)
		p.position = world.waiting[i][0]
		p.rotation.y = world.waiting[i][1]
		p.play("idle", rng.randf_range(0.8, 1.1))
		p.anim.seek(rng.randf() * 2.0, true)
	# people waiting under the station canopy
	for i in 9:
		var p := _anyone()
		add_child(p)
		p.position = Vector3(rng.randf_range(15.2, 18.5), 0, 5.0 + i * 3.4)
		p.rotation.y = rng.randf() * TAU
		p.play("idle", rng.randf_range(0.8, 1.1))
		p.anim.seek(rng.randf() * 2.0, true)

func _walk_crowd(dt: float) -> void:
	for c in crowd:
		c.at += c.way * c.speed * dt
		if c.at < 0.0 or c.at > c.length:
			c.way = -c.way
			c.at = clampf(c.at, 0.0, c.length)
		var here := _along(c.route, c.at)
		var d: Vector2 = here[1]
		var p: Vector2 = here[0] + Vector2(-d.y, d.x) * c.off
		c.node.position = Vector3(p.x, 0, p.y)
		c.node.rotation.y = lerp_angle(c.node.rotation.y, atan2(d.x * c.way, d.y * c.way), minf(1.0, dt * 5.0))

func _rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 6000
	rain.lifetime = 0.9
	rain.preprocess = 1.0
	rain.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(16, 1, 16)
	m.direction = Vector3(0.12, -1, 0.05)
	m.spread = 1.5
	m.initial_velocity_min = 14.0
	m.initial_velocity_max = 17.0
	m.gravity = Vector3.ZERO
	rain.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.42)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.85, 0.95, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.5
	mat.distance_fade_max_distance = 5.0
	q.material = mat
	rain.draw_pass_1 = q
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	place = Label.new()
	hint = Label.new()
	for l in [place, hint]:
		l.add_theme_font_override("font", world.font)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		layer.add_child(l)
	place.add_theme_font_size_override("font_size", 22)
	place.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	place.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	place.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.add_theme_font_size_override("font_size", 18)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0028
		pitch = clampf(pitch - e.relative.y * 0.0022, -1.1, 0.45)
	elif e is InputEventMouseButton and e.pressed and shots == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				get_tree().quit()
		elif e.physical_keycode == KEY_M:
			AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		elif e.physical_keycode == KEY_N and MissionCutting.progress().get("cutting", false):
			DirAccess.remove_absolute(MissionCutting.SAVE)
			get_tree().reload_current_scene()
		elif e.physical_keycode == KEY_H and car:
			audio.honk(car)
		elif e.physical_keycode == KEY_F11:
			var w := get_window()
			w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _nearest() -> Dictionary:
	var best := {}
	var reach := 3.2
	for t in traffic:
		if t.speed < 1.5:
			var d: float = t.node.position.distance_to(body.position) - (2.5 if t.node.get_meta("kind") == "bus" else 0.0)
			if d < reach:
				reach = d
				best = t
	return best

## People too far away to make out stop animating and drawing.
func _cull_people() -> void:
	for p in get_children():
		if p is Person:
			var near: bool = not p.has_meta("offstage") and p.position.distance_squared_to(cam.position) < 75.0 * 75.0
			if p.visible != near:
				p.visible = near
				p.anim.active = near

func _physics_process(dt: float) -> void:
	if Engine.get_physics_frames() % 15 == 0:
		_cull_people()
	_drive_traffic(dt)
	_walk_crowd(dt)
	var use := Input.is_action_just_pressed("use")
	place.visible = not frozen
	if frozen:
		hint.text = ""
		if car:
			speed = move_toward(speed, 0.0, 12.0 * dt)
		else:
			body.velocity = Vector3.ZERO
	elif car:
		_drive(dt)
		if use and absf(speed) < 3.0:
			_get_out()
	else:
		_walk(dt)
		var near := _nearest()
		hint.text = "E   take the %s" % {taxi = "taxi", saloon = "car", auto = "auto", bus = "bus"}[near.node.get_meta("kind")] if near else "WASD  walk     Shift  run     Mouse  look     F11  fullscreen"
		if prompt != "":
			hint.text = prompt
		elif use and near:
			_get_in(near)

func _walk(dt: float) -> void:
	var i := Input.get_vector("left", "right", "fwd", "back")
	var dir := Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y)
	var top := 5.0 if Input.is_action_pressed("run") else 1.55
	var flat := Vector3(body.velocity.x, 0, body.velocity.z).move_toward(dir * top, dt * 14.0)
	body.velocity = Vector3(flat.x, body.velocity.y - 18.0 * dt, flat.z)
	body.move_and_slide()
	var v := flat.length()
	if v > 0.2:
		ginti.rotation.y = lerp_angle(ginti.rotation.y, atan2(flat.x, flat.z), minf(1.0, dt * 11.0))
	if v > 2.6:
		ginti.play("run", v / 4.6)
	elif v > 0.2:
		ginti.play("walk", v / 1.35)
	else:
		ginti.play("idle")

func _get_in(t: Dictionary) -> void:
	car = t.node
	Vehicles.remove_driver(car)
	traffic.erase(t)
	speed = 0.0
	steer = 0.0
	audio.at("door", car.position, -3.0)
	audio.at("starter", car.position, -4.0)
	yaw = car.rotation.y
	body.visible = false
	body.process_mode = Node.PROCESS_MODE_DISABLED

func leave_car() -> void:
	if car:
		speed = 0.0
		_get_out()

func _get_out() -> void:
	body.position = car.position - car.basis.x * (2.2 if car.get_meta("kind") == "bus" else 1.5) + Vector3(0, 0.1, 0)
	body.velocity = Vector3.ZERO
	body.visible = true
	body.process_mode = Node.PROCESS_MODE_INHERIT
	audio.stop_engine(car)
	audio.at("door", car.position, -3.0)
	traffic.append({node = car, free = true, speed = 0.0, size = 2.2})
	car = null

func _drive(dt: float) -> void:
	var kind: String = car.get_meta("kind")
	var top: float = {taxi = 23.0, saloon = 24.0, auto = 13.5, bus = 15.0}[kind]
	var gas := Input.get_axis("back", "fwd")
	if Input.is_action_just_pressed("brake") and absf(speed) > 7.0:
		audio.at("skid", car.position, -6.0)
	if Input.is_action_pressed("brake"):
		speed = move_toward(speed, 0.0, 13.0 * dt)
	elif gas != 0.0:
		var pull := 4.6 * (1.0 - absf(speed) / top) if signf(gas) == signf(speed) or speed == 0.0 else 9.0
		speed = clampf(speed + gas * pull * dt, -5.0, top)
	else:
		speed = move_toward(speed, 0.0, 1.6 * dt)
	steer = move_toward(steer, Input.get_axis("right", "left"), dt * 3.2)
	var base := 5.0 if kind == "bus" else 2.4
	car.rotation.y += steer * speed / base * tan(lerpf(0.60, 0.13, clampf(absf(speed) / 20.0, 0.0, 1.0))) * dt
	var hull: AnimatableBody3D = car.get_meta("hull")
	var hit := hull.move_and_collide(-car.basis.z * speed * dt, true)
	if hit and absf(hit.get_normal().y) < 0.5:
		if absf(speed) > 1.5:
			audio.at("crash", car.position, clampf(absf(speed) - 12.0, -10.0, 2.0), randf_range(0.9, 1.1))
		car.position += hit.get_normal() * 0.03
		speed *= -0.15
	else:
		car.position += -car.basis.z * speed * dt
	car.get_child(0).rotation.z = lerpf(car.get_child(0).rotation.z, -steer * speed * 0.0028, dt * 6.0)
	hint.text = "%d km/h     Space  brake     H  horn     %s" % [roundi(absf(speed) * 3.6), "E  get out" if absf(speed) < 3.0 else ""]

func _process(dt: float) -> void:
	if shot:
		cam.look_at_from_position(shot[0], shot[1])
		cam.fov = 42.0
	elif shots == "" or story.bot:
		cam.fov = 62.0
		_camera(dt)
	rain.position = cam.position + Vector3(0, 8, 0) - cam.basis.z * 6.0
	# the nearest lamps get real lights; the rest only glow
	var focus := cam.position - cam.basis.z * 10.0
	var order := world.lamps.duplicate()
	order.sort_custom(func(a, b): return a.distance_squared_to(focus) < b.distance_squared_to(focus))
	for i in lights.size():
		lights[i].position = order[i]
	var here := car.position if car else body.position
	var best := INF
	for r in world.roads:
		for j in r.pts.size() - 1:
			var p := Vector2(here.x, here.z)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, r.pts[j], r.pts[j + 1]))
			if d < best and r.name != "":
				best = d
				place.text = r.name + "\nAndheri, Bombay  1992"

func _camera(dt: float) -> void:
	var target := (car.position + Vector3(0, 1.7, 0)) if car else body.position + Vector3(0, 1.55, 0)
	if car and absf(speed) > 2.0:
		yaw = lerp_angle(yaw, car.rotation.y, dt * 1.6)
	var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var dist := 5.6 if car else 2.7
	if car and car.get_meta("kind") == "bus":
		dist = 12.0
		target.y += 2.0
	var shoulder := Vector3.ZERO if car else rot.x * 0.42
	var want := target + shoulder + rot.z * dist
	var q := PhysicsRayQueryParameters3D.create(target, want)
	q.exclude = [body.get_rid(), car.get_meta("hull").get_rid()] if car else [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	cam.position = (hit.position + (target - want).normalized() * 0.2) if hit else want
	cam.basis = rot

func _take_shots() -> void:
	if "--profile" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.0).timeout
		await Profile.run(self)
		get_tree().quit()
		return
	hint.visible = false
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--views="):
			only = a.trim_prefix("--views=")
	var views := {
		women = [Vector3(5.9, 1.35, 11.2), Vector3(5.9, 0.95, 8.2)],
		faces = [Vector3(5.4, 1.5, 9.7), Vector3(5.5, 1.42, 8.2)],
		back = [Vector3(5.9, 1.35, 5.2), Vector3(5.9, 0.95, 8.2)],
				taxi = [Vector3(1.0, 1.35, -11.4), Vector3(3.8, 0.7, -8.0)],
		auto = [Vector3(1.6, 1.4, -17.6), Vector3(4.0, 0.85, -14.6)],
		bus = [Vector3(-3.2, 2.0, -19.5), Vector3(-9.0, 1.9, -12.0)],
		rear = [Vector3(1.2, 1.5, -3.8), Vector3(3.8, 0.7, -8.0)],
		food = [Vector3(13.2, 1.9, -1.0), Vector3(17.0, 1.2, -9.0)],
		stall = [Vector3(15.2, 1.65, -3.2), Vector3(17.2, 1.0, -4.6)],
		merwans = [Vector3(-80.0, 1.8, -25.5), Vector3(-73.9, 1.6, -20.0)],
		stop84 = [Vector3(-84.5, 1.8, -9.0), Vector3(-76.0, 1.6, -17.5)],
		subway = [Vector3(-51.5, 1.7, -66.0), Vector3(-54.4, 1.5, -74.0)],
		rank = [Vector3(8.0, 1.8, -43.5), Vector3(14.5, 1.0, -53.0)],
		stops = [Vector3(2.0, 2.4, -84.0), Vector3(-28.0, 1.5, -83.0)],
		depot = [Vector3(5.0, 3.4, 5.5), Vector3(-26, 1.5, -20)],
		start = [Vector3(3.9, 1.95, 9.4), Vector3(4.6, 1.5, 0)],
		platform = [Vector3(45.5, 2.7, 8), Vector3(49, 2.6, -40)],
		station = [Vector3(1.0, 1.7, 2.0), Vector3(18, 3.4, 22)],
		forecourt = [Vector3(9.0, 3.0, 2.0), Vector3(-9, 1.8, -14)],
		svroad = [Vector3(-89, 2.2, 10), Vector3(-72, 2.4, -45)],
		face = [Vector3(3.4, 1.6, 4.3), Vector3(4.0, 1.35, 6.0)],
		above = [Vector3(-40, 42, 75), Vector3(25, 0, -30)],
	}
	if only != "":
		for v in views.keys():
			if v not in only.split(","):
				views.erase(v)
	await get_tree().create_timer(4.0).timeout
	if views.has("women") or views.has("faces"):         # a line-up, to check how the clothes sit and move
		for i in 6:
			var p := _anyone(["sari", "suit", "sari", "suit", "suit", "scarf"][i])
			add_child(p)
			p.position = Vector3(4.0 + i * 0.75, 0, 8.2)
			p.play("walk" if i in [0, 1, 3] else "idle")
			p.anim.seek(i * 0.27, true)
			p.set_meta("lineup", true)
	for name in Landmarks.SHOPS:   # every shop can be looked at by name
		if not views.has(name) and (only == "" or name in only.split(",")):
			var f: Array = world.found[name]
			views[name] = [f[0] + f[1] * Vector3(2.6, 1.8, 8.2), f[0] + f[1] * Vector3(0, 1.75, 0.5)]
	for v in views:
		cam.look_at_from_position(views[v][0], views[v][1])
		_cull_people()
		for i in 24:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 30000.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, v])
		print("COST script %.1f ms, physics %.1f ms, steps/s %d" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Engine.physics_ticks_per_second])
		print("SHOT %s  %.1f ms/frame  %d draws  %d MB video memory" % [v, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	if "--brief" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	await _drive_test()
	await get_tree().create_timer(9.0).timeout
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(OS.get_cmdline_user_args()[0].trim_prefix("--shots=") + "/mix.wav")
	print("TEST heard: ", audio.played, "  engines: ", audio.engines.size())
	get_tree().quit()

## Plays the real controls: walk, run, take the taxi, drive it, get out.
func _drive_test() -> void:
	var moving := traffic.filter(func(t): return not t.free and t.speed > 0.5).size()
	print("TEST traffic: %d vehicles on the road, %d moving" % [traffic.filter(func(t): return not t.free).size(), moving])
	var from := body.position
	yaw = 0.0
	Input.action_press("fwd")
	await get_tree().create_timer(1.5).timeout
	print("TEST walked %.1f m, clip %s" % [body.position.distance_to(from), ginti.playing])
	Input.action_press("run")
	await get_tree().create_timer(1.0).timeout
	print("TEST running at %.1f m/s, clip %s" % [body.velocity.length(), ginti.playing])
	Input.action_release("fwd")
	Input.action_release("run")
	for t in traffic:
		if t.free and t.node.get_meta("kind") == "taxi" and t.node.position.z > 0.0:
			body.position = t.node.position + Vector3(-1.6, 0.1, 0)
			break
	await get_tree().create_timer(0.3).timeout
	Input.action_press("use")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("use")
	print("TEST in vehicle: ", car != null)
	if car:
		var begin := car.position
		Input.action_press("fwd")
		Input.action_press("right")
		await get_tree().create_timer(0.5).timeout
		Input.action_release("right")
		await get_tree().create_timer(1.8).timeout
		shots = ""
		_camera(0.016)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].trim_prefix("--shots=") + "/driving.png")
		print("TEST drove %.1f m, %d km/h" % [car.position.distance_to(begin), roundi(speed * 3.6)])
		Input.action_release("fwd")
		Input.action_press("brake")
		await get_tree().create_timer(1.6).timeout
		Input.action_release("brake")
		Input.action_press("use")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("use")
		print("TEST out again: ", car == null, " visible ", body.visible)
