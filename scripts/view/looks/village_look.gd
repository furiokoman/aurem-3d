class_name VillageLook
extends FoeLook
## Was im Dorf steht: Feuerstelle, Glutmühle, Schmelzofen, Echostein, Amboss,
## Kräuter und das Tor. Wird neu gebaut, wenn etwas dazukommt.

const SIDE := -4.4         # z der Maschinen, am linken Rand des Wegs
const FIRE_Z := -2.2
const STONE := Color(0.50, 0.47, 0.52)
const TIMBER := Color(0.42, 0.29, 0.20)

var _built := ""
var _lights: Array = []


func setup(n: Node2D) -> void:
	foe = n
	var v := Economy.state()
	_built = _now()
	jo("still")
	jo("flames", "", Vector3(VillageData.FIRE * Sketch.S, 0, FIRE_Z))
	jo("wheel", "", Vector3(n.PLACES.mill * Sketch.S + 0.6, 1.3, SIDE + 1.45))
	jo("crystal", "", Vector3(n.PLACES.echo * Sketch.S, 1.75, SIDE))
	jo("ring", "crystal")
	if fresh("village/" + _built):
		_fire_place()
		_mill(v.mill)
		if Economy.machine_open("forge"):
			_forge(v.forge)
		if Economy.machine_open("echo"):
			_echo(v.echo)
		if GameState.best_stage >= 4:
			_anvil(1960.0 * Sketch.S)
		_gate()
		_herbs()
	wear()
	_lamp(Vector3(VillageData.FIRE * Sketch.S, 1.2, FIRE_Z), Color(1.0, 0.55, 0.22), 2.6, 9.0)
	_lamp(Vector3(VillageData.GATE * Sketch.S - 1.0, 2.6, 0), Color(1.0, 0.6, 0.3), 1.8, 8.0)
	if v.mill > 0:
		_lamp(Vector3(n.PLACES.mill * Sketch.S - 0.6, 1.0, SIDE + 2.0), EconomyData.EMBER, 1.4, 6.0)
	if v.forge > 0 and Economy.machine_open("forge"):
		_lamp(Vector3(n.PLACES.forge * Sketch.S, 0.8, SIDE + 2.0), Color(1.0, 0.45, 0.15), 1.8, 6.0)
	if v.echo > 0 and Economy.machine_open("echo"):
		_lamp(j.crystal.position, Color(0.65, 0.55, 1.0), 1.6, 6.0)


func _now() -> String:
	var v := Economy.state()
	return "%d,%d,%d,%s,%s,%s" % [v.mill, v.forge, v.echo, GameState.best_stage >= 4, Economy.machine_open("forge"), Economy.machine_open("echo")]


func _lamp(at: Vector3, c: Color, e: float, r: float) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = c
	o.light_energy = e
	o.omni_range = r
	o.omni_attenuation = 1.2
	add_child(o)
	_lights.append(o)


func look(delta: float) -> void:
	_t += delta
	if _now() != _built:
		for c in get_children():
			remove_child(c)
			c.queue_free()
		j.clear()
		_lights.clear()
		setup(foe)
	for i in j.flames.get_child_count():
		j.flames.get_child(i).scale = Vector3(1, 1.0 + 0.14 * sin(_t * 9.0), 1)
	_lights[0].light_energy = 2.5 + 0.4 * sin(_t * 11.0) * sin(_t * 7.3)
	j.wheel.rotation.z = -_t * 0.9
	j.crystal.position.y = 1.75 + sin(_t * 1.6) * 0.1
	j.crystal.rotation.y = _t * 0.5


func _fire_place() -> void:
	var x := VillageData.FIRE * Sketch.S
	for i in 9:
		var a := TAU * i / 9.0
		p("still", ball(0.19), STONE.darkened(0.1 * (i % 3)), Vector3(x + cos(a) * 0.72, 0.09, FIRE_Z + sin(a) * 0.72), Vector3(0, i * 40, 0), Vector3(1.1, 0.8, 0.9))
	for i in 5:
		var a := TAU * i / 5.0
		bar("still", Vector3(x + cos(a) * 0.55, 0.06, FIRE_Z + sin(a) * 0.55), Vector3(x - cos(a) * 0.08, 0.42, FIRE_Z - sin(a) * 0.08), 0.075, TIMBER.darkened(0.4))
	for i in 7:
		var a := i * 2.4
		var r := 0.05 * i
		p("flames", spike(1.05 - 0.09 * i, 0.19 - 0.012 * i), Color(1.0, 0.42 + 0.06 * (i % 5), 0.12), Vector3(cos(a) * r, 0.12, sin(a) * r), Vector3(sin(a) * 12, 0, cos(a) * 12), Vector3.ONE, 0.95)
	for i in 3:
		var a := TAU * i / 3.0
		bar("still", Vector3(x + cos(a) * 0.95, 0, FIRE_Z + sin(a) * 0.95), Vector3(x, 1.75, FIRE_Z), 0.035, TIMBER)
	bar("still", Vector3(x, 1.75, FIRE_Z), Vector3(x, 1.35, FIRE_Z), 0.015, IRON)
	p("still", ball(0.27), IRON.darkened(0.5), Vector3(x, 1.18, FIRE_Z), Vector3.ZERO, Vector3(1, 0.85, 1))
	for q: Array in [[Vector3(-1.7, 0.24, -0.9), 60.0], [Vector3(-1.5, 0.24, 1.1), -40.0], [Vector3(1.6, 0.24, -1.0), -60.0]]:
		p("still", Kit.loft([[Vector3(0, -0.65, 0), 0.24, 0.24], [Vector3(0, 0.65, 0), 0.24, 0.24]], 12), TIMBER, Vector3(x, 0, FIRE_Z) + q[0], Vector3(90, q[1], 0))
		for s: float in [-1.0, 1.0]:
			var d := Vector3(0, 0, s * 0.655).rotated(Vector3.UP, deg_to_rad(q[1]))
			p("still", Kit.loft([[Vector3(0, -0.01, 0), 0.20, 0.20], [Vector3(0, 0.01, 0), 0.20, 0.20]], 12), TIMBER.lightened(0.35), Vector3(x, 0, FIRE_Z) + q[0] + d, Vector3(90, q[1], 0))


func _site(x: float) -> void:
	for i in 3:
		p("still", box(1.1 - i * 0.1, 0.2, 0.7), STONE.lightened(0.05 * i), Vector3(x - 0.7, 0.1 + i * 0.2, SIDE))
		bar("still", Vector3(x + 0.1, 0.08 + i * 0.15, SIDE - 0.2 + i * 0.15), Vector3(x + 1.6, 0.08 + i * 0.15, SIDE + 0.1 + i * 0.1), 0.07, TIMBER.lightened(0.08 * i))
	bar("still", Vector3(x, 0, SIDE + 0.9), Vector3(x, 1.4, SIDE + 0.9), 0.05, TIMBER)
	p("still", box(1.15, 0.58, 0.07), TIMBER.lightened(0.2), Vector3(x, 1.4, SIDE + 0.97))
	bar("still", Vector3(x - 0.2, 1.24, SIDE + 1.03), Vector3(x + 0.12, 1.5, SIDE + 1.03), 0.03, Color(0.98, 0.88, 0.62))
	p("still", box(0.26, 0.13, 0.05), Color(0.98, 0.88, 0.62), Vector3(x + 0.16, 1.53, SIDE + 1.03), Vector3(0, 0, -50))


func _mill(lvl: int) -> void:
	var x: float = foe.PLACES.mill * Sketch.S
	if lvl <= 0:
		_site(x)
		return
	var h := 1.95 + lvl * 0.32
	for i in 5:
		var y := h * i / 5.0
		var r := 1.45 - 0.06 * i
		p("still", Kit.loft([[Vector3(0, y, 0), r, r], [Vector3(0, y + h / 5.0 - 0.04, 0), r - 0.05, r - 0.05], [Vector3(0, y + h / 5.0, 0), r - 0.09, r - 0.09]], 10), STONE.lightened(0.1 - 0.05 * (i % 2)), Vector3(x, 0, SIDE))
	p("still", Kit.loft([[Vector3(0, h, 0), 1.7, 1.7], [Vector3(0, h + 0.08, 0), 1.66, 1.66], [Vector3(0, h + 1.15, 0), 0.05, 0.05]], 10), Color(0.62, 0.30, 0.27), Vector3(x, 0, SIDE))
	p("still", box(0.55, 0.62, 0.1), Color(1.0, 0.7, 0.35), Vector3(x - 0.75, 0.75, SIDE + 1.18), Vector3(0, -32, 0), Vector3.ONE, 0.9)
	p("still", box(0.70, 0.10, 0.2), TIMBER, Vector3(x - 0.75, 1.1, SIDE + 1.2), Vector3(0, -32, 0))
	bar("still", Vector3(x + 0.6, 1.3, SIDE), Vector3(x + 0.6, 1.3, SIDE + 1.75), 0.09, IRON)
	# Rutsche und Kiste
	p("still", box(0.85, 0.06, 0.4), IRON, Vector3(x - 1.75, 0.62, SIDE + 0.6), Vector3(0, 0, 34))
	p("still", box(0.8, 0.42, 0.75), TIMBER, Vector3(x - 2.25, 0.21, SIDE + 0.6))
	p("still", box(0.66, 0.1, 0.6), EconomyData.EMBER, Vector3(x - 2.25, 0.40, SIDE + 0.6), Vector3.ZERO, Vector3.ONE, 0.8)
	for i in maxi(lvl - 1, 0):
		var a := i * 1.1
		bar("still", Vector3(x + sin(a) * 0.8, h, SIDE - 0.4 + cos(a) * 0.5), Vector3(x + sin(a) * 0.8, h + 1.1 + i * 0.1, SIDE - 0.4 + cos(a) * 0.5), 0.11, IRON.darkened(0.15))
	# Mühlrad
	var r := 0.85 + lvl * 0.09
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var d := Vector3(cos(a), sin(a), 0)
		var e := Vector3(cos(b), sin(b), 0)
		for z: float in [-0.14, 0.14]:
			bar("wheel", d * r * 0.88 + Vector3(0, 0, z), e * r * 0.88 + Vector3(0, 0, z), 0.05, TIMBER)
		bar("wheel", Vector3.ZERO, d * r, 0.045, TIMBER.darkened(0.15))
		p("wheel", box(0.07, 0.26, 0.42), TIMBER.lightened(0.18), d * r, Vector3(0, 0, rad_to_deg(a) - 90))
	p("wheel", Kit.loft([[Vector3(0, -0.2, 0), 0.15, 0.15], [Vector3(0, 0.2, 0), 0.15, 0.15]], 10), IRON, Vector3.ZERO, Vector3(90, 0, 0))


func _forge(lvl: int) -> void:
	var x: float = foe.PLACES.forge * Sketch.S
	if lvl <= 0:
		_site(x)
		return
	var w := 0.98 + lvl * 0.15
	p("still", Kit.loft([[Vector3(0, 0, 0), w, w], [Vector3(0, 0.6, 0), w * 0.95, w * 0.95], [Vector3(0, 1.4, 0), w * 0.8, w * 0.8], [Vector3(0, 1.9, 0), w * 0.5, w * 0.5]], 12), STONE, Vector3(x, 0, SIDE))
	var top := 3.0 + lvl * 0.28
	p("still", Kit.loft([[Vector3(0, 1.75, 0), 0.36, 0.36], [Vector3(0, top, 0), 0.30, 0.30], [Vector3(0, top, 0), 0.42, 0.42], [Vector3(0, top + 0.16, 0), 0.42, 0.42]], 8), STONE.darkened(0.15), Vector3(x, 0, SIDE))
	for i in lvl:
		var y := 0.25 + i * 0.42
		p("still", Kit.loft([[Vector3(0, y, 0), w * (1.03 - y * 0.10), w * (1.03 - y * 0.10)], [Vector3(0, y + 0.09, 0), w * (1.02 - y * 0.10), w * (1.02 - y * 0.10)]], 12), IRON, Vector3(x, 0, SIDE))
	p("still", Kit.loft([[Vector3.ZERO, 0.52, 0.52], [Vector3(0, 0.14, 0), 0.5, 0.5]], 14), IRON.darkened(0.3), Vector3(x, 0.72, SIDE + w * 0.84), Vector3(82, 0, 0))
	p("still", Kit.loft([[Vector3.ZERO, 0.40, 0.40], [Vector3(0, 0.17, 0), 0.38, 0.38]], 14), Color(1.0, 0.45, 0.14), Vector3(x, 0.72, SIDE + w * 0.84), Vector3(82, 0, 0), Vector3.ONE, 1.0)
	for i in 8:
		p("still", ball(0.10), Color(0.16, 0.14, 0.17), Vector3(x + w + 0.35 + sin(i * 2.4) * 0.3, 0.08 + 0.05 * (i % 3), SIDE + 0.3 + cos(i * 2.4) * 0.3))


func _echo(lvl: int) -> void:
	var x: float = foe.PLACES.echo * Sketch.S
	if lvl <= 0:
		_site(x)
		return
	for i in 3:
		p("still", Kit.loft([[Vector3(0, i * 0.2, 0), 1.3 - i * 0.26, 1.3 - i * 0.26], [Vector3(0, i * 0.2 + 0.2, 0), 1.25 - i * 0.26, 1.25 - i * 0.26]], 8), STONE.lightened(0.05 * i), Vector3(x, 0, SIDE))
	for s: float in [1.0, 0.6]:
		p("crystal", Kit.loft([[Vector3(0, -0.75 * s, 0), 0, 0], [Vector3(0, 0, 0), 0.40 * s, 0.40 * s], [Vector3(0, 0.75 * s, 0), 0, 0]], 6), Color(0.62, 0.52, 1.0) if s == 1.0 else Color(0.9, 0.86, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.55 if s == 1.0 else 1.0)
	for i in lvl:
		var a := TAU * i / lvl
		p("ring", Kit.loft([[Vector3(0, -0.24, 0), 0.02, 0.02], [Vector3(0, 0, 0), 0.15, 0.13], [Vector3(0, 0.22, 0), 0.05, 0.05]], 6), Color(0.60, 0.50, 0.85), Vector3(cos(a) * 1.35, sin(a * 2.0) * 0.25, sin(a) * 1.35), Vector3(0, i * 50, 12), Vector3.ONE, 0.2)


func _anvil(x: float) -> void:
	p("still", Kit.loft([[Vector3.ZERO, 0.34, 0.34], [Vector3(0, 0.45, 0), 0.32, 0.32]], 12), TIMBER, Vector3(x, 0, SIDE + 1.3))
	p("still", box(0.42, 0.18, 0.26), IRON.darkened(0.15), Vector3(x, 0.54, SIDE + 1.3))
	p("still", box(0.85, 0.2, 0.34), IRON, Vector3(x, 0.73, SIDE + 1.3))
	p("still", spike(0.45, 0.13), IRON, Vector3(x - 0.4, 0.75, SIDE + 1.3), Vector3(0, 0, 90))
	# Waffenständer
	for s: float in [-1.0, 1.0]:
		bar("still", Vector3(x + 1.9 + s * 0.95, 0, SIDE + 0.2), Vector3(x + 1.9 + s * 0.95, 1.9, SIDE + 0.2), 0.06, TIMBER)
	bar("still", Vector3(x + 0.95, 1.75, SIDE + 0.2), Vector3(x + 2.85, 1.75, SIDE + 0.2), 0.05, TIMBER)
	bar("still", Vector3(x + 0.95, 0.45, SIDE + 0.35), Vector3(x + 2.85, 0.45, SIDE + 0.35), 0.05, TIMBER)
	for i in 4:
		var at := Vector3(x + 1.25 + i * 0.44, 1.65, SIDE + 0.32)
		p("still", Kit.loft([[Vector3(0, -1.2, 0), 0, 0], [Vector3(0, -1.0, 0), 0.05, 0.012], [Vector3(0, 0, 0), 0.05, 0.014]], 4), Color(0.82, 0.87, 0.95), at, Vector3.ZERO, Vector3.ONE, 0.2)
		p("still", box(0.26, 0.05, 0.07), Color(0.88, 0.70, 0.33), at)
		bar("still", at, at + Vector3(0, 0.24, 0), 0.025, TIMBER.darkened(0.3))


func _gate() -> void:
	var x := VillageData.GATE * Sketch.S
	var red := Color(0.72, 0.24, 0.20)
	for s: float in [-1.0, 1.0]:
		bar("still", Vector3(x, 0, s * 2.9), Vector3(x, 4.3, s * 2.75), 0.24, TIMBER.lightened(0.05))
		p("still", Kit.loft([[Vector3.ZERO, 0.42, 0.42], [Vector3(0, 0.35, 0), 0.36, 0.36]], 10), STONE, Vector3(x, 0, s * 2.9))
		bar("still", Vector3(x, 3.4, s * 2.8), Vector3(x - 0.45, 3.4, s * 2.8), 0.04, TIMBER)
		p("still", box(0.34, 0.5, 0.34), Color(1.0, 0.68, 0.32), Vector3(x - 0.5, 3.0, s * 2.8), Vector3.ZERO, Vector3.ONE, 0.95)
		p("still", box(0.42, 0.08, 0.42), TIMBER.darkened(0.4), Vector3(x - 0.5, 3.29, s * 2.8))
	bar("still", Vector3(x, 4.15, -3.6), Vector3(x, 4.15, 3.6), 0.17, TIMBER)
	p("still", box(0.12, 0.5, 1.5), TIMBER.lightened(0.18), Vector3(x - 0.15, 3.75, 0))
	for i in 4:
		p("still", box(0.05, 0.06, 0.22), Color(1.0, 0.86, 0.55), Vector3(x - 0.23, 3.75, -0.45 + i * 0.3), Vector3(20 * (i % 2), 0, 0), Vector3.ONE, 0.5)
	for s: float in [-1.0, 1.0]:
		p("still", box(1.15, 0.09, 8.2), red, Vector3(x + s * 0.48, 4.62, 0), Vector3(0, 0, -s * 32))
		for i in 13:
			bar("still", Vector3(x + s * 0.06, 4.96, -3.9 + i * 0.65), Vector3(x + s * 0.98, 4.38, -3.9 + i * 0.65), 0.05, red.darkened(0.22))
	bar("still", Vector3(x, 4.96, -4.2), Vector3(x, 4.96, 4.2), 0.12, red.darkened(0.3))


func _herbs() -> void:
	var x := 930.0 * Sketch.S
	for s: float in [-1.0, 1.0]:
		bar("still", Vector3(x + s * 1.6, 0, SIDE + 0.2), Vector3(x + s * 1.6, 2.5, SIDE + 0.2), 0.06, TIMBER)
	bar("still", Vector3(x - 1.8, 2.4, SIDE + 0.2), Vector3(x + 1.8, 2.4, SIDE + 0.2), 0.05, TIMBER)
	for i in 6:
		var at := Vector3(x - 1.3 + i * 0.52, 2.38, SIDE + 0.2)
		bar("still", at, at - Vector3(0, 0.35, 0), 0.012, TIMBER)
		for q in 5:
			p("still", spike(0.42, 0.06), [Color(0.45, 0.70, 0.40), Color(0.68, 0.55, 0.78), Color(0.85, 0.75, 0.40)][i % 3], at - Vector3(0, 0.3, 0), Vector3(180 + sin(q * 1.3) * 16, 0, cos(q * 1.3) * 16))
	p("still", box(1.9, 0.09, 0.7), TIMBER.lightened(0.1), Vector3(x, 0.85, SIDE + 0.5))
	for s: float in [-1.0, 1.0]:
		p("still", box(0.09, 0.82, 0.6), TIMBER, Vector3(x + s * 0.8, 0.41, SIDE + 0.5))
	for i in 5:
		p("still", ball(0.09), [Color(0.45, 1.0, 0.6), Color(1.0, 0.5, 0.45), Color(0.5, 0.75, 1.0)][i % 3], Vector3(x - 0.7 + i * 0.34, 0.99, SIDE + 0.5 + 0.12 * (i % 2)), Vector3.ZERO, Vector3.ONE, 0.6)
		bar("still", Vector3(x - 0.7 + i * 0.34, 1.05, SIDE + 0.5 + 0.12 * (i % 2)), Vector3(x - 0.7 + i * 0.34, 1.15, SIDE + 0.5 + 0.12 * (i % 2)), 0.028, Color(0.9, 0.95, 0.92))
