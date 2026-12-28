class_name Profile
extends RefCounted
## godot -- --shots=<folder> --profile   Turns features off one at a time and prints what each costs.

static func sample(g: Node3D, label: String) -> void:
	var vp := g.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 20:
		await g.get_tree().process_frame
	var gpu := 0.0
	var cpu := 0.0
	var t0 := Time.get_ticks_usec()
	for i in 45:
		await g.get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 45.0
		cpu += (RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()) / 45.0
	print("PROFILE %-22s frame %5.1f  gpu %5.1f  render-cpu %5.1f  script %5.1f  physics %4.1f  draws %d  tris %dk" % [label, (Time.get_ticks_usec() - t0) / 45000.0, gpu, cpu,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

static func run(g: Node3D) -> void:
	var env: Environment = g.find_children("*", "WorldEnvironment", true, false)[0].environment
	var sun: DirectionalLight3D = g.find_children("*", "DirectionalLight3D", true, false)[0]
	g.cam.look_at_from_position(Vector3(13.2, 1.9, -1.0), Vector3(17.0, 1.2, -9.0))
	g._cull_people()
	await sample(g, "everything on")
	env.ssr_enabled = false
	await sample(g, "no reflections (SSR)")
	env.ssr_enabled = true
	env.ssao_enabled = false
	await sample(g, "no contact shade (SSAO)")
	env.ssao_enabled = true
	env.glow_enabled = false
	await sample(g, "no glow")
	env.glow_enabled = true
	sun.shadow_enabled = false
	await sample(g, "no sun shadow")
	sun.shadow_enabled = true
	g.get_viewport().use_taa = false
	await sample(g, "no TAA")
	g.get_viewport().use_taa = true
	for l in g.lights:
		l.visible = false
	await sample(g, "no lamp lights")
	for l in g.lights:
		l.visible = true
	g.rain.visible = false
	await sample(g, "no rain")
	g.rain.visible = true
	var people := g.find_children("*", "Node3D", false, false).filter(func(n): return n is Person)
	for p in people:
		p.visible = false
		p.anim.active = false
	g.set_physics_process(false)
	await sample(g, "no people or traffic AI")
	for t in g.traffic:
		t.node.visible = false
	await sample(g, "  and no vehicles")
	g.world.visible = false
	await sample(g, "  and no city")
