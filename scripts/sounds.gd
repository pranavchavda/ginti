class_name Sounds
extends Node3D
## Everything you hear. A file in sounds/recorded/ with the same name replaces a generated effect.

const LOOPS := ["engine_car", "engine_auto", "engine_bus", "rain", "rain_roof", "city", "frying", "crowd"]
const ENGINE := {taxi = "engine_car", saloon = "engine_car", auto = "engine_auto", bus = "engine_bus"}
const HORN := {taxi = "horn_car", saloon = "horn_car", auto = "horn_auto", bus = "horn_bus"}

var game: Node3D
var cache := {}
var engines := {}          # vehicle -> player
var voices: Array[AudioStreamPlayer3D] = []
var beds := {}
var stride := 0.0
var last_feet := Vector3.ZERO
var foot := 0
var next := {thunder = 14.0, crow = 5.0, train = 22.0, bell = 9.0, talk = 3.0}
var horns := 0.0
var roof := 0.0
var played := {}

func setup(main: Node3D) -> void:
	game = main
	if AudioServer.bus_count > 1:          # the scene was reloaded
		AudioServer.remove_bus(1)
		AudioServer.remove_bus_effect(0, 0)
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "Street")
	AudioServer.set_bus_send(1, "Master")
	var verb := AudioEffectReverb.new()
	verb.room_size = 0.45
	verb.damping = 0.7
	verb.wet = 0.10
	verb.dry = 1.0
	AudioServer.add_bus_effect(1, verb)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for b in [["rain", -13.0], ["rain_roof", -60.0], ["city", -14.0]]:
		var p := AudioStreamPlayer.new()
		p.stream = stream(b[0])
		p.volume_db = b[1]
		add_child(p)
		p.play()
		beds[b[0]] = p
	for i in 20:
		var v := AudioStreamPlayer3D.new()
		v.bus = "Street"
		add_child(v)
		voices.append(v)
	for at in [Vector3(17, 1.6, 20), Vector3(17, 1.6, 6), Vector3(-1, 1.6, 24), Vector3(16, 1.6, -20), Vector3(-28, 1.6, -84), Vector3(-77, 1.6, -20)]:
		_bed("crowd", at, -5.0, 30.0)
	for at in [Vector3(-1.2, 1.0, 15.3), Vector3(17.2, 1.0, -3.8), Vector3(17.2, 1.0, -20.2)]:
		_bed("frying", at, -12.0, 13.0)
	last_feet = game.body.position

func stream(name: String) -> AudioStream:
	if cache.has(name):
		return cache[name]
	var path := "res://sounds/%s.wav" % name
	for ext in ["wav", "ogg", "mp3"]:
		if ResourceLoader.exists("res://sounds/recorded/%s.%s" % [name, ext]):
			path = "res://sounds/recorded/%s.%s" % [name, ext]
	var s: AudioStream = load(path)
	if name in LOOPS:
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		else:
			s.loop = true
	cache[name] = s
	return s

func _bed(name: String, at: Vector3, db: float, reach: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(name)
	p.volume_db = db
	p.unit_size = 5.0
	p.max_distance = reach
	p.bus = "Street"
	p.position = at
	add_child(p)
	p.play(randf() * p.stream.get_length())

## One-shot at a point in the world.
func at(name: String, where: Vector3, db := 0.0, pitch := 1.0, reach := 60.0) -> void:
	for v in voices:
		if not v.playing:
			v.stream = stream(name)
			v.position = where
			v.volume_db = db
			v.pitch_scale = pitch
			v.unit_size = 6.0
			v.max_distance = reach
			v.play()
			played[name] = played.get(name, 0) + 1
			return

func honk(vehicle: Node3D) -> void:
	at(HORN[vehicle.get_meta("kind")], vehicle.position + Vector3(0, 1, 0), 0.0, randf_range(0.93, 1.08), 80.0)

func _engine(vehicle: Node3D, speed: float, load_db: float) -> void:
	if not engines.has(vehicle):
		var p := AudioStreamPlayer3D.new()
		p.stream = stream(ENGINE[vehicle.get_meta("kind")])
		p.unit_size = 5.0
		p.max_distance = 48.0
		p.bus = "Street"
		p.position.y = 0.7
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		vehicle.add_child(p)
		p.play(randf() * 2.0)
		p.set_meta("tune", randf_range(0.93, 1.07))
		engines[vehicle] = p
	var e: AudioStreamPlayer3D = engines[vehicle]
	# revs climb through each gear, then drop at the change
	var gear := fmod(speed, 6.5) / 6.5 if speed < 19.5 else 0.8
	var revs := 0.85 + minf(speed / 3.0, 1.0) * 0.35 + gear * 0.6
	e.pitch_scale = lerpf(e.pitch_scale, revs * float(e.get_meta("tune")), 0.12)
	e.volume_db = lerpf(e.volume_db, load_db + minf(speed, 10.0) * 0.45, 0.12)

func stop_engine(vehicle: Node3D) -> void:
	if engines.has(vehicle):
		engines[vehicle].queue_free()
		engines.erase(vehicle)

func _physics_process(dt: float) -> void:
	var ear: Vector3 = game.cam.position
	for t in game.traffic:
		if not t.free:
			_engine(t.node, t.speed, -9.0)
	if game.car:
		_engine(game.car, absf(game.speed), -5.0 if Input.is_action_pressed("fwd") else -9.0)
	_feet()
	_weather(ear, dt)
	horns -= dt
	if horns <= 0.0:       # impatience: whoever is stuck nearby leans on the horn
		horns = randf_range(0.5, 2.6)
		var near: Array = game.traffic.filter(func(t): return not t.free and t.node.position.distance_to(ear) < 70.0)
		var stuck := near.filter(func(t): return t.speed < 1.5)
		var pool: Array = stuck if stuck else near
		if pool:
			honk(pool.pick_random().node)
	for k in next:
		next[k] -= dt
		if next[k] <= 0.0:
			_happen(k, ear)

func _feet() -> void:
	var here: Vector3 = game.body.position
	if game.car or not game.body.is_on_floor():
		last_feet = here
		return
	stride += minf(here.distance_to(last_feet), 0.5)
	last_feet = here
	var pace := Vector3(game.body.velocity.x, 0, game.body.velocity.z).length()
	if stride > (1.25 if pace > 2.6 else 0.72):
		stride = 0.0
		foot = (foot + 1 + randi() % 2) % 4
		at("step_%d" % foot, here, -7.0 if pace > 2.6 else -13.0, randf_range(0.92, 1.08), 20.0)

func _weather(ear: Vector3, dt: float) -> void:
	# under a roof the open rain dulls and drumming takes over
	var q := PhysicsRayQueryParameters3D.create(ear, ear + Vector3(0, 14, 0))
	var covered := game.car != null or (ear.x > 14.8 and ear.x < 23.5 and ear.z > 2.0 and ear.z < 38.0) or not game.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	roof = move_toward(roof, 1.0 if covered else 0.0, dt * 2.5)
	beds.rain.volume_db = lerpf(-13.0, -22.0, roof)
	beds.rain_roof.volume_db = lerpf(-50.0, -17.0, roof)

func _happen(what: String, ear: Vector3) -> void:
	var around := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	match what:
		"thunder":
			at("thunder", ear + around * 60.0 + Vector3(0, 40, 0), 14.0, randf_range(0.8, 1.05), 400.0)
			next[what] = randf_range(35.0, 80.0)
		"crow":
			for i in randi_range(1, 4):
				get_tree().create_timer(i * randf_range(0.45, 0.6)).timeout.connect(at.bind("crow_%d" % (randi() % 2), ear + around * 22.0 + Vector3(0, 9, 0), -4.0, randf_range(0.92, 1.08)))
			next[what] = randf_range(7.0, 20.0)
		"train":
			at("horn_train", Vector3(60, 3, ear.z - 90.0), 8.0, 1.0, 400.0)
			next[what] = randf_range(40.0, 90.0)
		"bell":
			at("cycle_bell", ear + around * 11.0, -8.0, randf_range(0.95, 1.05))
			next[what] = randf_range(10.0, 28.0)
		"talk":
			var close: Array = game.crowd.filter(func(c): return c.node.position.distance_to(ear) < 13.0)
			if close:
				at("chatter_%d" % (randi() % 3), close.pick_random().node.position + Vector3(0, 1.6, 0), -10.0, randf_range(0.92, 1.1), 18.0)
			next[what] = randf_range(1.8, 5.0)
