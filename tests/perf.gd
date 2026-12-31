extends SceneTree
## Was ein Kampf mit vielen Figuren kostet: Rechenzeit der Skripte pro Bild und
## pro Schritt, Zeichenaufrufe, Dreiecke, Knoten, Speicher. Mit Bild (xvfb) auch
## alles, was view/ tut. Über die Grafikkarte sagt es nichts.
##
##   AUREM_LITE=1 BOTS=11 MAP=tree SECONDS=30 xvfb-run godot --rendering-driver opengl3 \
##     --resolution 320x180 --fixed-fps 60 --script res://tests/perf.gd
##
## AUREM_LITE=1  Handy und Browser.   PERF=auto|max|off  Leistungsmodus.
## STAGE=13      statt eines Matches diese Stage, BOTS Mitspieler, alle Gegner
##               der ersten GROUPS Gruppen wach um sie herum.
## WHAT=1        zählt die Zeichenaufrufe nach Shader.
## SHOT=/tmp/x.png speichert am Ende ein Bild.

class Edge extends Node:
	var bench: SceneTree
	var last := false
	var t0 := 0
	var other: Edge
	func _process(_d: float) -> void:
		if last: bench.proc.append(Time.get_ticks_usec() - other.t0)
		else: t0 = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void:
		if last: bench.phys.append(Time.get_ticks_usec() - other.t0)
		else: t0 = Time.get_ticks_usec()

var proc := []
var phys := []


func _initialize() -> void:
	_run.call_deferred()


func _env(k: String, other: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else other


func _match() -> Node:
	var vs := root.get_node("Versus")
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await process_frame
	vs.enter()
	vs.room = {"mode": _env("MODE", "all"), "map": _env("MAP", "tree"), "powers": load("res://data/versus_data.gd").full_powers(), "bots": int(_env("BOTS", "11")), "bot_level": 1}
	var began := Time.get_ticks_msec()
	vs.start()
	for i in 10: await physics_frame
	var m: Node = vs.match_node
	m.autoplay()
	while m.phase != "fight": await physics_frame
	print("PERF bis zum Kampf %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	return m


var _mates := []


func _story() -> void:
	var gs := root.get_node("GameState")
	gs.reset()
	gs.show_title = false
	gs.level = 60
	gs.stage = int(_env("STAGE", "13"))
	change_scene_to_file("res://scenes/main.tscn")
	for i in 60: await physics_frame
	var main := current_scene
	var p: Node = main.player
	for i in int(_env("BOTS", "11")):
		var e: Node = load("res://scenes/player.tscn").instantiate()
		e.puppet = true
		e.net_owner = i + 2
		e.position = p.global_position
		main.add_child(e)
		_mates.append(e)
	physics_frame.connect(_play)
	for k in int(_env("GROUPS", "3")):
		for e: Node in main.director.groups._members[k]:
			e.global_position = p.global_position + Vector2(randf_range(-500, 500), -10)
			e.depth = p.depth + randf_range(-500, 500)
			e.wake()


## Die Mitspieler laufen, schlagen und verwandeln sich wie über das Netz.
func _play() -> void:
	var f := Engine.get_physics_frames()
	var p: Node = current_scene.player
	p.hp = p.stats.max_hp
	for i in _mates.size():
		if (f + i) % 5 != 0: continue
		var w := f * 0.012 + i * 0.9
		var r := 180.0 + 40.0 * (i % 6)
		_mates[i].net_apply({"x": p.global_position.x + cos(w) * r, "y": p.global_position.y, "z": p.depth + sin(w) * r, "ux": -sin(w), "uz": cos(w), "vx": r * 0.72, "f": 1.0,
			"s": 2 if (f / 40 + i) % 3 == 0 else 0, "ci": (f / 40) % 3, "at": fmod(f / 60.0, 0.3), "og": true, "hp": 80, "mhp": 100, "sd": 1, "ss": 1,
			"m": ["bankai"] if (f / 400 + i) % 2 else []})


func _run() -> void:
	seed(5)
	# Gezeichnet werden nur einzelne Bilder: Ohne Grafikkarte dauert jedes Sekunden.
	RenderingServer.render_loop_enabled = false
	root.disable_3d = RenderingServer.get_current_rendering_method() == "forward_plus"   # Vulkan zeichnet trotzdem
	root.get_node("Sfx").muted = true
	var m: Node = null
	if _env("STAGE", "") != "":
		await _story()
	else:
		m = await _match()
	for i in int(_env("WARM", "300")): await physics_frame
	root.disable_3d = false
	var a := Edge.new()
	var b := Edge.new()
	a.bench = self
	b.bench = self
	b.last = true
	b.other = a
	a.process_priority = -1000000
	b.process_priority = 1000000
	a.process_physics_priority = -1000000
	b.process_physics_priority = 1000000
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(a)
	root.add_child(b)
	var mons := {"Zeichenaufrufe": Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME, "Objekte im Bild": Performance.RENDER_TOTAL_OBJECTS_IN_FRAME, "Dreiecke": Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME, "Knoten": Performance.OBJECT_NODE_COUNT}
	var sums := {}
	var tops := {}
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var rcpu := []
	root.get_node("Settings").performance = _env("PERF", "auto")
	var frames := int(float(_env("SECONDS", "20")) * 60.0)
	var t := Time.get_ticks_msec()
	var drawn := 0
	for f in frames:
		var draw: bool = _env("DRAW", "1") != "0" and DisplayServer.get_name() != "headless" and f % (frames / 4) == frames / 4 - 1
		RenderingServer.render_loop_enabled = draw
		await process_frame
		if not draw:
			continue
		await RenderingServer.frame_post_draw
		drawn += 1
		RenderingServer.render_loop_enabled = false
		rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
		for k: String in mons:
			var v := Performance.get_monitor(mons[k])
			sums[k] = sums.get(k, 0.0) + v
			tops[k] = maxf(tops.get(k, 0.0), v)
	print("PERF %s, %d Figuren und %d Klone, %d Bilder in %.1f s" % [_env("MAP", "tree") if m else "Stage %s mit %d Gegnern" % [_env("STAGE", ""), get_nodes_in_group("enemies").size()], m.figures.size() if m else _mates.size() + 1, get_nodes_in_group("clones").size(), frames, (Time.get_ticks_msec() - t) / 1000.0])
	_say("Skripte je Bild (_process)", proc, 1000.0)
	_say("Skripte je Schritt (_physics)", phys, 1000.0)
	_say("Zeichnen vorbereiten (CPU)", rcpu, 1.0)
	for k: String in mons:
		print("PERF %-30s Mittel %d  höchstens %d" % [k, sums.get(k, 0) / maxi(drawn, 1), tops.get(k, 0)])
	print("PERF Texturen %d MB, Netze %d MB, Skripte %d MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	if _env("WHAT", "") != "":
		_what()
	if _env("SHOT", "") != "":
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_env("SHOT", ""))
	quit()


## WHAT=1: woraus die Zeichenaufrufe bestehen, nach Shader gezählt.
func _what() -> void:
	var info := {}
	for t: Array in [["Bild", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["Schatten", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW], ["2D", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]]:
		info[t[0]] = [RenderingServer.viewport_get_render_info(root.get_viewport_rid(), t[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(root.get_viewport_rid(), t[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
	print("PERF [Aufrufe, Dreiecke] ", info)
	var cam: Camera3D = root.get_node("View").cam.cam
	var eye := cam.global_position
	var fru := cam.get_frustum()
	var sums := {}
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree(): continue
		var box: AABB = g.global_transform * g.get_aabb()
		if fru.any(func(p: Plane) -> bool: return p.distance_to(box.get_support(-p.normal)) > 0.0): continue
		var far := g.visibility_range_end
		if far > 0.0 and box.get_center().distance_to(eye) > far: continue
		var m: Material = g.material_override
		var k: String = g.get_class() + " " + (m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else str(m))
		var tris := 0
		if g is MeshInstance3D and g.mesh:
			for i in g.mesh.get_surface_count():
				if g.mesh is ArrayMesh: tris += (g.mesh.surface_get_array_index_len(i) if g.mesh.surface_get_array_index_len(i) > 0 else g.mesh.surface_get_array_len(i)) / 3
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			tris = g.multimesh.mesh.get_faces().size() / 3 * (g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count)
		if not sums.has(k): sums[k] = [0, 0, 0]
		sums[k][0] += 1
		sums[k][1] += tris
		sums[k][2] += int(g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var keys := sums.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
	for k: String in keys: print("PERF   %4d Stück %7d Dreiecke, %4d mit Schatten  %s" % [sums[k][0], sums[k][1], sums[k][2], k])
	print("PERF Stufe ", load("res://scripts/view/budget.gd").level)
	print("PERF Lichter ", root.find_children("*", "OmniLight3D", true, false).filter(func(l: Node3D) -> bool: return l.is_visible_in_tree()).size())


func _say(what: String, list: Array, div: float) -> void:
	list.sort()
	if list.is_empty(): return
	var sum := 0.0
	for v in list: sum += v
	print("PERF %-30s Mittel %.2f ms  Median %.2f  schlechtestes Zwanzigstel %.2f  höchstens %.2f" % [what, sum / list.size() / div, list[list.size() / 2] / div, list[int(list.size() * 0.95)] / div, list[-1] / div])
