class_name Person
extends Node3D
## A Rocketbox body (MIT) with recoloured skin and clothes, driven by shared motion-capture clips.

static var libs := {}
var anim: AnimationPlayer
var model: Node3D
var playing := ""
var skeleton: Skeleton3D

static func clip(path: String, skel: Skeleton3D) -> Animation:
	if libs.has(path):
		return libs[path]
	var src: Node = load(path).instantiate()
	var player: AnimationPlayer = src.find_children("*", "AnimationPlayer")[0]
	var a: Animation = player.get_animation(player.get_animation_list()[0]).duplicate(true)
	src.free()
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if skel.find_bone(bone) < 0:
			a.remove_track(t)
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			if bone == "Bip01":     # keep the bob, drop travel: movement belongs to the game
				for i in a.track_get_key_count(t):
					var p: Vector3 = a.track_get_key_value(t, i)
					a.track_set_key_value(t, i, Vector3(0, p.y, 0))
			else:                   # limb lengths come from the body, not the clip
				a.remove_track(t)
	a.loop_mode = Animation.LOOP_LINEAR
	libs[path] = a
	return a

func setup(who: String, dye := Color.WHITE, dye_dark := 0.0, skin := Color(0.62, 0.46, 0.36)) -> Person:
	model = load("res://characters/%s/%s.fbx" % [who, who]).instantiate()
	add_child(model)
	var skel: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		for i in mi.mesh.get_surface_count():
			var part := mi.mesh.surface_get_material(i).resource_name
			mi.set_surface_override_material(i, _material(who, part, dye, dye_dark, skin))
	anim = model.find_children("*", "AnimationPlayer")[0]
	var lib := AnimationLibrary.new()
	var sex := "f" if who.begins_with("Female") else "m"
	lib.add_animation("walk", clip("res://characters/anim/%s_walk_neutral.fbx" % sex, skel))
	lib.add_animation("idle", clip("res://characters/anim/%s_idle.fbx" % sex, skel))
	if sex == "m":
		lib.add_animation("run", clip("res://characters/anim/m_run_neutral.fbx", skel))
	anim.add_animation_library("g", lib)
	skeleton = skel
	return self

func add_clip(name: String, path: String) -> void:
	anim.get_animation_library("g").add_animation(name, clip(path, skeleton))

static func _material(who: String, part: String, dye: Color, dye_dark: float, skin: Color) -> Material:
	var base := "res://characters/%s/%s" % [who, part]
	if part.ends_with("opacity"):
		var o := StandardMaterial3D.new()
		o.albedo_texture = load(base + "_color.png")
		o.albedo_color = Color(0.4, 0.4, 0.4)
		o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		o.alpha_scissor_threshold = 0.4
		o.cull_mode = BaseMaterial3D.CULL_DISABLED
		return o
	var m := ShaderMaterial.new()
	m.shader = Mats.shader(Mats.PERSON)
	m.set_shader_parameter("diff", load(base + "_color.png"))
	m.set_shader_parameter("nor", load(base + "_normal.png"))
	m.set_shader_parameter("skin", skin)
	m.set_shader_parameter("dye", dye)
	m.set_shader_parameter("dye_dark", dye_dark)
	m.set_shader_parameter("head", part.ends_with("head"))
	return m

func play(what: String, speed := 1.0) -> void:
	if not anim.has_animation("g/" + what):
		what = "walk"
	anim.speed_scale = speed
	if playing != what:
		playing = what
		anim.play("g/" + what, 0.2)
