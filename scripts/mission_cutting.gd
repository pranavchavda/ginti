class_name MissionCutting
extends Node
## Mission 1, "Cutting". Ginti is out after six years and finds a stranger collecting in his name.
## Tail the collector, keep count of what he takes, then tell him the total.

const SAVE := "user://ginti.json"
const TEA := Vector3(17.2, 0, -8.6)
const STALLS := [[3, "Bhel puri"], [4, "Vada pav"], [5, "Pav bhaji"], [7, "Anda burji"]]
const MEET := Vector3(-77.0, 0, -22.4)
const RUNAWAY := [Vector3(-84.0, 0, 0.0), Vector3(-96.8, 0, 37.0), Vector3(-102.8, 0, 60.0), Vector3(-110.0, 0, 84.0)]

var game: Node3D
var ui: StoryUI
var baban: Person
var guddu: Person
var marker: MeshInstance3D
var cash := 38
var sums := []
var total := 0
var bot := false             # automated play-through, for testing
var stage := ""

static func progress() -> Dictionary:
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			return d
	return {}

func start(main: Node3D) -> void:
	game = main
	ui = StoryUI.new(game.world.font)
	add_child(ui)
	var done := progress()
	baban = _person("Male_Adult_14", Color(0.95, 0.9, 0.82), TEA + Vector3(1.0, 0, -0.35), -PI * 0.5)
	marker = MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.13
	gem.height = 0.40
	gem.radial_segments = 4
	gem.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("ffc531")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	gem.material = m
	marker.mesh = gem
	marker.visible = false
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(marker)
	if done.get("cutting", false) and not bot:
		cash = int(done.get("cash", cash))
		_cash()
		return
	await _play()

func _cash() -> void:
	ui.cash.text = "₹%d" % cash

func _person(who: String, dye: Color, at: Vector3, facing: float) -> Person:
	var p := Person.new().setup(who, dye, 0.0, Color(0.58, 0.42, 0.32))
	for c in ["talk", "nervous", "listen"]:
		p.add_clip(c, "res://characters/anim/m_%s.fbx" % c)
	game.add_child(p)
	p.position = at
	p.rotation.y = facing
	p.play("idle")
	return p

func _process(_dt: float) -> void:
	if marker and marker.visible:
		marker.rotation.y += _dt * 2.0
	if game and game.frozen:
		_clear_view()

# --- small stage directions ---------------------------------------------------------------

func _here() -> Vector3:
	return game.car.position if game.car else game.body.position

func _goal(text: String, hint := "") -> void:
	ui.objective.text = text
	ui.note.text = hint

func _look(from: Vector3, to: Vector3) -> void:
	game.shot = [from, to]

## Passers-by step out of the way of the camera while a scene plays.
func _clear_view() -> void:
	if not game.shot:
		return
	var from: Vector3 = game.shot[0]
	var to: Vector3 = game.shot[1]
	for p in game.get_children():
		if p is Person and p != baban and p != guddu:
			var chest: Vector3 = p.position + Vector3(0, 1.3, 0)
			var near := chest.distance_to(Geometry3D.get_closest_point_to_segment(chest, from, to))
			if near < 1.1:
				p.set_meta("offstage", true)
				p.visible = false

func _face(p: Node3D, to: Vector3) -> void:
	p.rotation.y = atan2(to.x - p.global_position.x, to.z - p.global_position.z)

func _scene(on: bool) -> void:
	game.frozen = on
	ui.letterbox(on)
	if not on:
		game.shot = []
		ui.clear()
		for p in game.get_children():
			if p.has_meta("offstage"):
				p.remove_meta("offstage")

func _wait(s: float) -> void:
	await game.get_tree().create_timer(s, true, true).timeout

func _tap() -> void:
	await _wait(0.25)
	if bot:
		await _wait(0.5)
	else:
		await ui.tapped

func _say(who: String, text: String, original := "", speaking: Person = null, clip := "talk") -> void:
	ui.line(who, text, original)
	if speaking:
		speaking.play(clip)
		game.audio.at("chatter_%d" % (randi() % 2), speaking.global_position + Vector3(0, 1.6, 0), -9.0, 0.95 if speaking == game.ginti else 1.05, 20.0)
	await _tap()
	if speaking:
		speaking.play("idle")

func _choose(options: Array, bot_pick := 0) -> int:
	ui.offer(options)
	var n := bot_pick
	if bot:
		await _snap("choice_%d" % bot_pick)
		await _wait(0.6)
	else:
		n = await ui.picked
	ui.clear()
	return n

func _use(prompt: String, at: Vector3, reach: float) -> void:
	marker.position = at + Vector3(0, 2.25, 0)
	marker.visible = true
	while true:
		var near: bool = not game.car and _here().distance_to(at) < reach
		game.prompt = prompt if near else ""
		if near and (bot or Input.is_action_just_pressed("use")):
			break
		await game.get_tree().physics_frame
	game.prompt = ""
	marker.visible = false

func _snap(name: String) -> void:
	if bot:
		await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png("%s/m_%s.png" % [game.shots, name])
		print("MISSION shot ", name)

# --- the mission --------------------------------------------------------------------------

func _play() -> void:
	_cash()
	ui.fade.color.a = 1.0
	_scene(true)
	game.body.position = Vector3(15.4, 0.1, 9.0)
	game.yaw = PI * 0.12
	_face(game.ginti, Vector3(5, 0, 4))
	_look(Vector3(12.4, 1.55, 6.2), Vector3(15.4, 1.62, 9.2))
	await _wait(0.4)
	ui.title("", "Bombay. July 1992.\n\nMap data © OpenStreetMap contributors")
	await _wait(1.8)
	ui.untitle()
	ui.dark(0.0, 1.8)
	await _wait(1.6)
	ui.title("GINTI", "Mission 1:  Cutting")
	await _wait(2.6)
	await _snap("title")
	ui.untitle()
	await _wait(0.8)
	await _say("Ginti", "Six years. Two months. Eleven days.", "Chhe saal. Do mahine. Gyaarah din.", game.ginti)
	await _say("Ginti", "First, tea.", "Pehle chai.", game.ginti)
	_scene(false)
	_goal("Get a cutting chai from the stall outside the station", "Walk to the marker")
	if bot:
		game.body.position = TEA + Vector3(-1.3, 0.1, 0.6)
	await _use("E   ask for a chai", TEA + Vector3(-1.0, 0, 0.4), 2.2)
	await _tea()
	var first := true
	while true:
		var ok: bool = await _tail(first)
		first = false
		if ok:
			break
	await _confront()
	await _finish()

func _tea() -> void:
	_scene(true)
	_goal("")
	game.body.position = TEA + Vector3(-1.15, 0.1, -0.3)
	_face(game.ginti, baban.position)
	_face(baban, game.body.position)
	var on_baban := func(): _look(TEA + Vector3(-2.05, 1.72, -1.25), TEA + Vector3(0.9, 1.45, -0.30))
	var on_ginti := func(): _look(TEA + Vector3(1.75, 1.72, -1.25), TEA + Vector3(-1.05, 1.47, -0.30))
	on_baban.call()
	await _say("Baban", "Come in out of the rain. A cutting?", "Aa ja, baarish mein bheeg jaayega. Cutting?", baban)
	on_ginti.call()
	await _say("Ginti", "One. Extra sugar.", "Ek. Cheeni zyada.", game.ginti)
	on_baban.call()
	await _say("Baban", "New here? Or back after a long time?", "Naye ho? Ya bahut din baad?", baban)
	await _snap("tea")
	on_ginti.call()
	await _say("Ginti", "Back. What do I owe you?", "Bahut din baad. Kitna hua?", game.ginti)
	on_baban.call()
	await _say("Baban", "Put it away. Ginti Bhai looks after the accounts here.", "Paisa rakh lo. Yahaan ka hisaab Ginti Bhai dekhta hai.", baban)
	on_ginti.call()
	ui.line("Ginti", "...")
	var pick: int = await _choose(["I'm Ginti.", "Who is Ginti Bhai?"], 1)
	if pick == 0:
		await _say("Ginti", "I'm Ginti.", "Ginti main hoon.", game.ginti)
		on_baban.call()
		await _say("Baban", "Sure. And I'm the Mayor of Bombay.", "Haan. Aur main Bombay ka mayor.", baban)
	else:
		await _say("Ginti", "Who is Ginti Bhai?", "Kaun Ginti Bhai?", game.ginti)
		on_baban.call()
		await _say("Baban", "Keep your voice down. Nobody has seen him. Everybody is afraid of him.", "Dheere bolo. Kisi ne dekha nahin. Sab darte hain.", baban, "nervous")
	await _say("Baban", "His boy comes every week and writes it all in a red book. Never a rupee out.", "Har hafte ladka aata hai. Laal kitaab mein likhta hai. Ek rupaya idhar-udhar nahin.", baban)
	_place_guddu()
	_look(TEA + Vector3(-3.6, 1.9, 1.6), guddu.position + Vector3(0, 1.2, 0))
	await _say("Baban", "There. That's him now.", "Woh dekho. Aa gaya.", baban, "nervous")
	await _snap("guddu")
	on_ginti.call()
	await _say("Ginti", "Good tea. I'll owe you for it.", "Chai achchhi hai. Udhaar raha.", game.ginti)
	_scene(false)

func _stall(i: int) -> Vector3:
	return Vector3(15.75, 0, -4.5 - i * 4.1 + 0.2)

func _place_guddu() -> void:
	if guddu == null:
		guddu = _person("Business_Male_06", Color(0.86, 0.50, 0.10), Vector3.ZERO, 0.0)
		var hand := BoneAttachment3D.new()
		hand.bone_name = "Bip01 R Hand"
		guddu.model.find_children("*", "Skeleton3D")[0].add_child(hand)
		var book := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.21, 0.03, 0.15)
		b.material = Mats.plain(0.5, 0.0, 0.0, Color("b3120e"))
		book.mesh = b
		book.position = Vector3(0.10, 0.03, 0.0)
		hand.add_child(book)
	guddu.position = _stall(STALLS[0][0]) + Vector3(0, 0, 1.6)
	guddu.rotation.y = PI

## One leg of Guddu's round. Returns "" when he gets there, or why the tail failed.
func _leg(to: Vector3, watch: Dictionary) -> String:
	if bot:
		var q := PhysicsRayQueryParameters3D.create(guddu.position + Vector3(0, 0.9, 0), to + Vector3(0, 0.9, 0))
		q.exclude = [game.body.get_rid()]
		var wall: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
		if wall:
			print("MISSION route blocked at ", wall.position, " by ", wall.collider.get_parent().name, " on the way to ", to)
	while guddu.position.distance_to(to) > 0.15:
		var dt := game.get_physics_process_delta_time()
		guddu.play("walk", 1.08)
		var d := (to - guddu.position).normalized()
		guddu.position = guddu.position.move_toward(to, 1.45 * dt)
		guddu.rotation.y = lerp_angle(guddu.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 7.0))
		var bad := _watch(watch, dt, false)
		if bad != "":
			return bad
		await game.get_tree().physics_frame
	return ""

## Standing still for a while: collecting money, or checking behind him.
func _pause(seconds: float, watch: Dictionary, wary: bool, turn_to: float) -> String:
	guddu.play("listen" if not wary else "nervous")
	while seconds > 0.0:
		var dt := game.get_physics_process_delta_time()
		seconds -= dt
		guddu.rotation.y = lerp_angle(guddu.rotation.y, turn_to, minf(1.0, dt * 6.0))
		var bad := _watch(watch, dt, wary)
		if bad != "":
			return bad
		await game.get_tree().physics_frame
	return ""

func _watch(w: Dictionary, dt: float, wary: bool) -> String:
	marker.position = guddu.position + Vector3(0, 2.2, 0)
	if bot and w.get("follow", 0.0) > 0.0:       # the test player walks the same line, a little behind
		w.trail.append(guddu.position)
		while w.trail.size() > 2 and w.trail[1].distance_to(guddu.position) > w.follow:
			w.trail.pop_front()
		game.body.position = w.trail[0] + Vector3(0, 0.1, 0)
	var away := _here().distance_to(guddu.position)
	var pace: float = absf(game.speed) if game.car else Vector2(game.body.velocity.x, game.body.velocity.z).length()
	var heat := -0.22
	if away < 4.5:
		heat = 0.50
	elif away < 10.0 and pace > 2.6:
		heat = 0.45
	elif wary and away < 18.0 and pace > 0.4:
		heat = 0.80
	w.heat = clampf(w.heat + heat * dt, 0.0, 1.0)
	w.lost = w.lost + dt if away > 38.0 else 0.0
	ui.meter.value = w.heat
	ui.note.text = "He's looking back. Stand still." if wary else ("Too close" if away < 4.5 else ("You're losing him" if away > 26.0 else "Remember each amount he collects"))
	if w.heat >= 1.0:
		return "He spotted you."
	if w.lost > 5.0:
		return "You lost him."
	return ""

func _tail(first: bool) -> bool:
	_place_guddu()
	if not first:
		game.leave_car()
		game.body.position = TEA + Vector3(-1.2, 0.1, 1.4)
	sums = []
	total = 0
	for s in STALLS:
		sums.append([s[1], [25, 30, 35, 40, 45, 55, 60, 70][randi() % 8]])
	sums[1][1] = 75                  # there is always a seven in the book
	for s in sums:
		total += s[1]
	marker.visible = true
	ui.meter.visible = true
	_goal("Follow the collector without being noticed")
	var w := {heat = 0.0, lost = 0.0, trail = [game.body.position], follow = (2.0 if first else 9.0) if bot else 0.0}
	var bad := ""
	for i in STALLS.size():
		if bad == "":
			bad = await _leg(_stall(STALLS[i][0]), w)
		if bad == "":
			ui.line("%s stall" % sums[i][0], "₹%d" % sums[i][1])
			game.audio.at("chatter_%d" % (i % 3), guddu.position + Vector3(0, 1.5, 0), -8.0)
			if i == 1:
				await _snap("sum")
			bad = await _pause(3.2, w, false, PI * 0.5)
			ui.clear()
	for step in [[Vector3(13.8, 0, -36.0), false], [Vector3(3.0, 0, -36.6), true], [Vector3(-26.0, 0, -36.0), false], [Vector3(-47.0, 0, -44.5), true], [Vector3(-63.5, 0, -45.0), false], [Vector3(-70.0, 0, -40.5), false], [MEET, false]]:
		if bad == "":
			bad = await _leg(step[0], w)
		if bad == "" and step[1]:
			bad = await _pause(2.6, w, true, guddu.rotation.y + PI)
			if step[0].x < 0.0:
				await _snap("tail")
	ui.meter.visible = false
	marker.visible = false
	if bad != "":
		print("MISSION tail failed: ", bad, " at ", guddu.position)
		if bot and not first:
			game.get_tree().quit()
		guddu.play("idle")
		ui.clear()
		_goal("")
		game.frozen = true
		ui.title("", bad)
		await _snap("failed")
		await _wait(1.6)
		await ui.dark(1.0)
		ui.untitle()
		_place_guddu()
		game.body.position = TEA + Vector3(-1.2, 0.1, 1.4)
		game.frozen = false
		ui.dark(0.0)
		return false
	guddu.play("idle")
	_face(guddu, Landmarks.SHOPS.merwans.spot_3d)
	return true

func _confront() -> void:
	_goal("Talk to him", "He has stopped outside Merwans")
	if bot:
		game.body.position = guddu.position + Vector3(0.6, 0.1, -1.6)
	await _use("E   confront him", guddu.position, 2.6)
	_scene(true)
	_goal("")
	game.body.position = MEET + Vector3(0.45, 0.1, -1.35)
	_face(game.ginti, guddu.position)
	_face(guddu, game.body.position)
	var on_guddu := func(): _look(MEET + Vector3(-0.75, 1.66, -2.75), MEET + Vector3(0.0, 1.45, 0.1))
	var on_ginti := func(): _look(MEET + Vector3(-0.95, 1.66, 1.30), MEET + Vector3(0.35, 1.46, -1.4))
	on_ginti.call()
	await _say("Ginti", "Four stalls. You haven't added it up yet.", "Chaar dukaan. Abhi tak joda nahin tune.", game.ginti)
	on_guddu.call()
	await _say("Guddu", "Who's asking?", "Tu kaun?", guddu)
	on_ginti.call()
	ui.line("Ginti", "What's in your pocket is exactly...")
	var options := [total, total + 10, total - 15]
	options.shuffle()
	var right := options.find(total)
	var pick: int = await _choose(options.map(func(n): return "₹%d" % n), (right + 1) % 3)
	if pick == right:
		await _say("Ginti", "₹%d. Not a rupee more." % total, "", game.ginti)
		on_guddu.call()
		await _say("Guddu", "How do you know that? I haven't even written it down.", "Tujhe kaise pata? Maine abhi likha bhi nahin.", guddu, "nervous")
	else:
		await _say("Ginti", "₹%d." % options[pick], "", game.ginti)
		on_guddu.call()
		await _say("Guddu", "Wrong. Get lost.", "Galat. Chal, nikal.", guddu)
		_scene(false)
		await _chase()
		_scene(true)
		game.body.position = guddu.position + Vector3(0.45, 0.1, -1.35)
		_face(game.ginti, guddu.position)
		_face(guddu, game.body.position)
		var g := guddu.position
		on_guddu = func(): _look(g + Vector3(-0.75, 1.66, -2.75), g + Vector3(0.0, 1.45, 0.1))
		on_ginti = func(): _look(g + Vector3(-0.95, 1.66, 1.30), g + Vector3(0.35, 1.46, -1.4))
		on_ginti.call()
		await _say("Ginti", "₹%d. I'm out of practice. It won't happen twice." % total, "Aadat chhoot gayi thi. Dobara nahin hoga.", game.ginti)
	on_guddu.call()
	await _say("Guddu", "Only one man counts like that.", "Aise toh ek hi aadmi ginta hai.", guddu, "nervous")
	on_ginti.call()
	await _say("Ginti", "So who have you been working for?", "Toh tu kiske liye kaam karta hai?", game.ginti)
	await _snap("confront")
	on_guddu.call()
	await _say("Guddu", "I swear, Bhai, I've never seen a face! The phone rings at the PCO. A woman. She only says numbers.", "Kasam se, Bhai, chehra kabhi nahin dekha! PCO pe phone aata hai. Ek aurat. Sirf number bolti hai.", guddu, "nervous")
	on_ginti.call()
	await _say("Ginti", "The book.", "Kitaab.", game.ginti)
	ui.page.rows = sums
	ui.page.visible = true
	ui.page.queue_redraw()
	await _say("", "Neat columns. No crossings-out. And a bar through every seven.")
	await _snap("book")
	await _say("Ginti", "I only ever taught one person to write a seven like that.", "Aisa saat likhna maine ek hi insaan ko sikhaya tha.")
	ui.page.visible = false
	await _say("Ginti", "Meher.", "", game.ginti)

func _chase() -> void:
	_goal("Catch him!", "Hold Shift to run")
	marker.visible = true
	var i := 0
	var lead := 1.6            # he shoves past and is away before Ginti can grab him
	while true:
		var dt := game.get_physics_process_delta_time()
		lead -= dt
		var to: Vector3 = RUNAWAY[i]
		var d := (to - guddu.position).normalized()
		guddu.play("run", 0.95)
		guddu.position = guddu.position.move_toward(to, 4.2 * dt)
		guddu.rotation.y = lerp_angle(guddu.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 9.0))
		marker.position = guddu.position + Vector3(0, 2.2, 0)
		if guddu.position.distance_to(to) < 0.3:
			i = mini(i + 1, RUNAWAY.size() - 1)     # out of breath at the end of the road
		if bot and lead < 0.0:
			game.body.position = game.body.position.move_toward(guddu.position + Vector3(0, 0.1, 0), 5.0 * dt)
		if lead < 0.0 and _here().distance_to(guddu.position) < (3.0 if game.car else 1.5):
			break
		await game.get_tree().physics_frame
	game.leave_car()
	game.audio.at("step_0", guddu.position, 0.0)
	marker.visible = false
	guddu.play("nervous")
	_goal("")
	print("MISSION caught him at ", guddu.position)

func _finish() -> void:
	ui.line("", "₹%d, taken in your name." % total)
	var pick: int = await _choose(["Keep it. It was collected for Ginti.", "Send him back to return every rupee."], 1)
	var how := "kept"
	if pick == 0:
		cash += total
		await _say("Ginti", "Tell her Ginti Bhai collected his own money today.", "Usko bolna, aaj Ginti Bhai ne apna paisa khud liya.", game.ginti)
	else:
		how = "returned"
		await _say("Ginti", "Give it back. Every stall. I'll be counting.", "Wapas de. Har dukaan ko. Main gin raha hoon.", game.ginti)
	_cash()
	if not bot:
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_string(JSON.stringify({cutting = true, cash = cash, money = how}))
	_scene(false)
	guddu.play("idle")
	ui.title("CUTTING", "Mission complete.   The money was %s." % how)
	game.audio.at("cycle_bell", _here() + Vector3(0, 1, 0), -4.0)
	await _wait(1.5)
	await _snap("complete")
	await _wait(3.0)
	ui.untitle()
	_goal("Free roam", "Press N to play the mission again")
	await _wait(6.0)
	_goal("")
	print("MISSION finished, cash ", cash)
