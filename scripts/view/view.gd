extends Node3D
## Autoload "View": das Bild der Welt. Das Spiel rechnet in 2D-Knoten mit einer
## Tiefe (deep/deep.gd); hier bekommt jeder davon seinen Platz in 3D, und die
## Verfolgerkamera schaut zu. Ohne Fenster (Tests) bleibt alles aus.

const S := Sketch.S

## Gibt es ein Bild? (Tests laufen ohne.)
var on := false
## Tests ohne Bild: rechts heißt den Weg entlang, wie von der Seite gesehen.
var side_on := false
## Wer gerade zeichnet, siehe Paint._pen.
var drawing: Node
var nowhere := Sketch.new()
var cam: FollowCamera
var place: WorldLook
var player: Node2D
var main: Node

var _items: Array[Node2D] = []
var _veils: CanvasLayer
var _late: Callable


func _init() -> void:
	nowhere.begin()


func _ready() -> void:
	process_priority = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not on:
		on = DisplayServer.get_name() != "headless" and not Deep.flat
	cam = FollowCamera.new()
	add_child(cam)
	if on:
		place = WorldLook.new()
		add_child(place)
	if on:
		_mode_was = Settings.performance
		Settings.changed.connect(_chosen)
	if on and phone():
		# Handybildschirme sind feiner, als die Welt es braucht. Die Anzeige
		# (HUD, Texte) bleibt scharf.
		Engine.max_fps = 60
		_refit()
	if _late.is_valid():   # die erste Szene war schneller
		_late.call()
		_late = Callable()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(nowhere):
		nowhere.free()


## Eine Szene mit Welt geht auf (main.gd): welche Knoten Teil der Welt sind.
func open(scene: Node, layers: Array, who: Node2D) -> void:
	if cam == null:
		main = scene
		player = who
		_late = open.bind(scene, layers, who)
		return
	main = scene
	player = who
	for l: Node in layers:
		if l != who:
			l.set_meta("layer", true)
		if on and l is CanvasItem:
			l.visibility_layer = 2
	if on:
		scene.get_viewport().canvas_cull_mask = 0xffffffff & ~2
	cam.start(who)
	if on:
		Budget.fresh()
		_opened = Time.get_ticks_msec()
		_refit()
		Blast.warm.call_deferred()


func add(n: Node2D) -> void:
	if not on or n.sketch:
		return
	n.sketch = Sketch.new()
	n._stale = true
	var p := n.get_parent()
	if p and "sketch" in p and p.sketch:
		p.sketch.add_child(n.sketch)
	else:
		add_child(n.sketch)
	_items.append(n)
	n.tree_exiting.connect(_gone.bind(n))


func _gone(n: Node2D) -> void:
	if is_instance_valid(n.sketch):
		n.sketch.queue_free()
	n.sketch = null
	_items.erase(n)


var _slow_t := 0.0
var _saved := 0                 # Licht: so viel hat das Ruckeln gekostet
var _sharp := 1.0               # ... und so viel Schärfe
var _look_t := 0.0
var rigs: Array[Rig] = []
var _opened := 0


## Gerade erst losgegangen: Was jetzt kurz dauert, stört noch keinen Kampf.
func calm() -> bool:
	return Time.get_ticks_msec() - _opened < 5000


## Schärfe, Licht und Sichtweite nach der Stufe des Leistungsmodus.
func _refit() -> void:
	var lines := maxf(get_window().size.y, 1.0)
	if Settings.save_pixels:
		lines = minf(lines, Settings.SAVE_LINES)
	var k: float = Budget.PC_SCALE[Budget.level] if WorldLook.fine else clampf(Budget.LINES[Budget.level] / lines, 0.5, 1.0)
	k = maxf(k * _sharp, 0.5)
	if WorldLook.fine and k < 1.0:
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if WorldLook.rich() else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = k
	get_viewport().mesh_lod_threshold = Budget.COARSE[Budget.level]
	if WorldLook.fine:
		place.save(maxi(_saved, Budget.level - 1))
	else:
		place.save(1 + _saved)
	place.ruins.reach()
	GameFeel.light = Budget.level >= 2


var _mode_was := ""


## In den Optionen umgestellt: gleich zeigen, und neu messen, was geht.
func _chosen() -> void:
	if _mode_was == Settings.performance:
		return
	_mode_was = Settings.performance
	_sharp = 1.0
	_saved = 0
	Budget.fresh()
	Budget.level = Budget.goal_for(Budget.load_now)
	_refit()


## Zweimal je Sekunde: Wie viele Figuren sind es, was braucht jede?
func _count(delta: float) -> void:
	_look_t += delta
	if _look_t < 0.5:
		return
	var eye := cam.cam.global_position
	if Budget.measure(rigs, eye, _look_t):
		_refit()
	_look_t = 0.0
	Budget.sort_lamps(eye)
	for r in rigs:
		r.thrift(0.0 if is_instance_valid(player) and r == player.get("rig") else r.global_position.distance_to(eye))


## Sparsames Bild, auch im Browser: Dort rechnet alles in einem einzigen Strang.
## AUREM_LITE=1 zeigt es zum Prüfen auch am Rechner.
static func phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web") or OS.get_environment("AUREM_LITE") != ""


## Kommt das Gerät nicht mit: weniger Bildpunkte, weniger Licht.
func _spare(delta: float) -> void:
	if get_tree().paused or not is_instance_valid(main):
		return
	delta = minf(delta, 0.1)   # ein Ruck beim Laden zählt nicht
	_slow_t = _slow_t + delta if delta > 1.0 / 42.0 else maxf(0.0, _slow_t - delta * 2.0)
	if _slow_t < 2.5:
		return
	_slow_t = 0.0
	var before := Budget.goal_for(Budget.load_now)
	Budget.more()
	if VersusData.on() and Budget.mode() != Budget.OFF:
		Settings.save_pixels = true
	Budget.level = maxi(Budget.level, Budget.goal_for(Budget.load_now))
	if WorldLook.fine and _saved < 2:
		_saved += 1     # PC: Streulicht, dann Schattenfeinheit, dann Bildpunkte
	elif Budget.level == Budget.TOP and _saved == 0:
		_saved = 1      # Handy: auf der letzten Stufe auch die letzten Schatten
	elif WorldLook.fine or before == Budget.TOP or Budget.mode() == Budget.OFF or Budget.slow % 2 == 0:
		if _sharp > 0.6:
			_sharp = maxf(_sharp - 0.14, 0.58)
		else:
			_saved = mini(_saved + 1, 2)
	_refit()


func _process(delta: float) -> void:
	if not on:
		return
	_spare(delta)
	cam.follow(delta)
	_count(delta)
	_punching(delta)
	var cam_basis := cam.cam.global_basis
	var eye := cam.cam.global_position
	for n in _items:
		if not is_instance_valid(n) or n.sketch == null:
			continue
		var sk: Sketch = n.sketch
		var show := n.is_visible_in_tree()
		sk.visible = show
		if not show:
			continue
		var p := n.position
		var par := n.get_parent()
		var rot := n.rotation
		var sc := n.scale
		if par is Paint or par is PaintBody:
			var turn := Basis(Vector3.BACK, -rot)
			if n.lane != Vector2.RIGHT:   # quer gestellt
				turn = Basis(Vector3(n.lane.x, 0, n.lane.y), Vector3.UP, Vector3(-n.lane.y, 0, n.lane.x)) * turn
			elif n.face == Sketch.CAM:
				turn = cam_basis * turn
			sk.transform = Transform3D(turn.scaled_local(Vector3(sc.x, sc.y, 1.0)), Vector3(p.x * S, -p.y * S, n.depth * S))
		else:
			var g := n.global_position
			var lane: Vector2 = n.lane
			var b := Basis(Vector3(lane.x, 0, lane.y), Vector3.UP, Vector3(-lane.y, 0, lane.x))
			if n.face == Sketch.CAM:
				b = cam_basis
			elif n.face == Sketch.ROLL:
				b = b * Basis(Vector3.BACK, -rot) * Basis(Vector3.RIGHT, sk.roll)
				rot = 0.0
			if rot != 0.0:
				b = b * Basis(Vector3.BACK, -rot)
			if sc != Vector2.ONE:
				b = b.scaled_local(Vector3(sc.x, sc.y, maxf(absf(sc.x), absf(sc.y))))
			sk.transform = Transform3D(b, Vector3(g.x * S, -g.y * S, n.depth * S))
		var tint := _tint(n)
		if tint != sk.tint:
			sk.tint = tint
			n._stale = true
		if n.has_method("look"):
			var rig: Rig = n.get("rig")
			var step := delta
			if rig and n != player:
				var d := rig.global_position.distance_to(eye)
				step = rig.due(n, delta, Budget.pace(d, d > 6.0 and cam.cam.is_position_behind(rig.global_position)))
			if step >= 0.0:
				n.look(step)
		if sk.aim:
			var l: Vector2 = n.lane
			sk.aim.global_transform = Transform3D(Basis(Vector3(l.x, 0, l.y), Vector3.UP, Vector3(-l.y, 0, l.x)), Vector3(n.global_position.x * S, -n.global_position.y * S, n.depth * S))
		if n._stale:
			paint(n)


func _tint(n: CanvasItem) -> Color:
	var c := n.modulate * n.self_modulate
	var p := n.get_parent()
	while p is CanvasItem and not p.has_meta("layer"):
		c *= p.modulate
		p = p.get_parent()
	return c


func paint(n: Node2D) -> void:
	n._stale = false
	drawing = n
	n.sketch.begin()
	if n.has_method("_draw"):
		n._draw()
	n.draw.emit()
	n.sketch.finish()
	# Was in die Welt zeigt statt zur Kamera (Strahlen, Bahnen, Kreise am Boden).
	if n.has_method("_draw_aim"):
		var sk: Sketch = n.sketch
		if sk.aim == null:
			sk.aim = Sketch.new()
			sk.aim.top_level = true
			sk.aim.glowing = true
			sk.add_child(sk.aim)
		n.sketch = sk.aim
		sk.aim.begin()
		n._draw_aim()
		sk.aim.finish()
		n.sketch = sk
	drawing = null


## Eine Figur mit Gelenken für diesen Knoten. Sie steht für sich in der Welt
## und geht mit ihm.
func figure(n: Node2D, rig: Rig) -> Rig:
	add_child(rig)
	rig.setup(n)
	rigs.append(rig)
	rig.tree_exiting.connect(rigs.erase.bind(rig))
	n.tree_exiting.connect(rig.queue_free)
	return rig


## Ein ganzes Stück Landschaft aus dem MeshBrush.
func relief(n: Node2D, brush: MeshBrush) -> void:
	place.relief(n, brush)


## Schleier über dem ganzen Bild (Blitz, andere Welt); jeder hat seinen eigenen.
func veil(who: Node, c: Color) -> void:
	if not on:
		return
	if _veils == null:
		_veils = CanvasLayer.new()
		_veils.layer = 0
		add_child(_veils)
	var r: ColorRect = _veils.get_node_or_null(NodePath(str(who.get_instance_id())))
	if r == null:
		if c.a <= 0.0:
			return
		r = ColorRect.new()
		r.name = str(who.get_instance_id())
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		_veils.add_child(r)
		who.tree_exiting.connect(r.queue_free)
	r.color = c
	r.visible = c.a > 0.0


var _punch: ColorRect
var _punch_k := 0.0


## Ein Schlag durchs ganze Bild (nur PC): Zug zum Einschlag hin.
func punch(at: Vector3, k: float) -> void:
	if not on or not WorldLook.fine:
		return
	var eye := cam.cam
	var d := eye.global_position.distance_to(at)
	k *= clampf(1.4 - d / 26.0, 0.0, 1.0) * (0.3 if Settings.reduce_flashes else 1.0)
	if k < maxf(_punch_k, 0.06) or eye.is_position_behind(at):
		return
	if _punch == null:
		var layer := CanvasLayer.new()
		layer.layer = -1
		add_child(layer)
		_punch = ColorRect.new()
		_punch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_punch.set_anchors_preset(Control.PRESET_FULL_RECT)
		_punch.material = ShaderMaterial.new()
		_punch.material.shader = preload("res://assets/shaders/punch.gdshader")
		layer.add_child(_punch)
	_punch_k = k
	_punch.material.set_shader_parameter("at", eye.unproject_position(at) / get_viewport().get_visible_rect().size)


func _punching(delta: float) -> void:
	if _punch == null:
		return
	_punch_k = maxf(0.0, _punch_k - delta * (1.2 + _punch_k * 5.0))
	_punch.visible = _punch_k > 0.01
	if _punch.visible:
		_punch.material.set_shader_parameter("k", _punch_k)


## Wo ein Punkt der Karte auf dem Bildschirm liegt. Hinter der Kamera: außerhalb.
func screen(at: Vector2, d := 0.0) -> Vector2:
	if cam == null:
		return get_viewport().get_canvas_transform() * at
	var q := Vector3(at.x, -at.y, d) * Sketch.S
	var s: Vector2 = cam.cam.unproject_position(q)
	if cam.cam.is_position_behind(q):
		var size := get_viewport().get_visible_rect().size
		return size * 0.5 + (size * 0.5 - s).normalized() * size.length() * 2.0
	return s


## Ist die Stelle nah genug, um sie zu zeichnen? (Tiefe: die der Kamera.)
func sees(at: Vector2, reach: float) -> bool:
	return cam == null or absf(at.x - cam.focus_x()) < 2600.0 + reach


## Wie weit ein Ort (px) von dem entfernt ist, worauf die Kamera schaut.
func away(at: Vector3) -> float:
	if not on:   # ohne Bild folgt keine Kamera
		return player.spot().distance_to(at) if is_instance_valid(player) else 0.0
	return 0.0 if cam == null else cam.spot().distance_to(at)


# ---------------------------------------------------------------------------
# Laufen und Zielen
# ---------------------------------------------------------------------------

## Laufrichtung in der Welt (x, Tiefe), Länge 0 bis 1.
func walk_dir() -> Vector2:
	return cam.stick() if side_on else cam.walk_dir()


## Anvisierter Gegner, wenn es den noch gibt.
func lock_on(_who: Node2D) -> Node2D:
	return cam.lock_target()


func foes(who: Node2D) -> Array:
	return who.foes().filter(func(e: Node) -> bool:
		return is_instance_valid(e) and e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD and not (e.has_method("is_buried") and e.is_buried()))


## Der nächste Gegner; wohin man läuft oder schaut, zählt mit.
func nearest_foe(who: Node2D, reach: float) -> Node2D:
	var way := walk_dir()
	if way == Vector2.ZERO:
		way = Deep.heading(who)
	var best: Node2D
	var best_s := INF
	for e: Node2D in foes(who):
		var d := Vector2(e.global_position.x - who.global_position.x, Deep.z(e) - who.depth)
		var l := d.length()
		if l > reach + 20.0 or absf(e.global_position.y - who.global_position.y) > 170.0:
			continue
		var s := l * (1.5 - 0.5 * d.normalized().dot(way.normalized()))
		if s < best_s:
			best_s = s
			best = e
	return best


## Worauf Skills gehen: anvisiert, sonst was die Kamera in der Mitte hat.
func aim_target(who: Node2D) -> Node2D:
	var t := lock_on(who)
	if t:
		return t
	var way := Deep.heading(who) if side_on else cam.forward()
	var best: Node2D
	var best_s := INF
	for e: Node2D in foes(who):
		var d := Vector2(e.global_position.x - who.global_position.x, Deep.z(e) - who.depth)
		var l := d.length()
		if l > 1100.0 or l < 1.0:
			continue
		var off := absf(way.angle_to(d))
		if off > 0.55 and not (l < 160.0 and off < 1.4):
			continue
		var s := l * (1.0 + off * 3.0)
		if s < best_s:
			best_s = s
			best = e
	return best


func aim_dir(who: Node2D) -> Vector2:
	var t := aim_target(who)
	if t:
		var d := Vector2(t.global_position.x - who.global_position.x, Deep.z(t) - who.depth)
		if d.length_squared() > 1.0:
			return d.normalized()
	return Deep.heading(who) if side_on else cam.forward()


## Höhenwinkel eines gezielten Schusses.
func aim_height(who: Node2D) -> float:
	var t := aim_target(who)
	if t:
		var far := maxf(Vector2(t.global_position.x - who.global_position.x, Deep.z(t) - who.depth).length(), 30.0)
		var goal := clampf(who.global_position.y - 48.0, t.global_position.y - float(t.data.size.y) * 0.85, t.global_position.y - float(t.data.size.y) * 0.25)
		return atan2(who.global_position.y - 48.0 - goal, far)
	return cam.aim_up(who)
