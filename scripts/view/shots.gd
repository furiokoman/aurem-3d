class_name Shots
extends RefCounted
## Skills und Geschosse als Körper im Raum. x in die Flugbahn, y nach unten,
## z quer dazu (px). Die Regeln stehen bei den Geschossen selbst.

const UP := Vector3(0, -1, 0)
const ACROSS := Vector3(0, 0, 1)


const S := Sketch.S


static func _at(n: Node2D) -> Vector3:
	return Vector3(n.global_position.x * S, -n.global_position.y * S, n.depth * S)


## Wohin ein Strahl zeigt, der mit seinem Knoten gedreht ist.
static func _way(n: Node2D, side: float) -> Vector3:
	var a := Vector2.from_angle(n.rotation) * signf(side)
	return Vector3(n.lane.x * a.x, -a.y, n.lane.y * a.x).normalized()


static func _v(d: Vector2) -> Vector3:
	return Vector3(d.x, d.y, 0)


## Die Klinge aus Luft: ein gebogener Schnitt, schräg quer zur Flugrichtung,
## damit man ihn auch von hinten sieht.
static func cut(sk: Sketch, at: Vector3, fwd: Vector3, h: float, w: float, tilt: float, rim: Color, inside: Color, fade: float) -> void:
	var up := ACROSS.cross(fwd).normalized()
	if up.y > 0.0:
		up = -up
	var along := up * cos(tilt) + ACROSS * sin(tilt)
	for layer: Array in [[1.1, 2.1, 0.22, rim, 0.0], [1.0, 1.0, 0.95, rim, 0.0], [0.86, 0.45, 1.0, inside, 1.0]]:
		var hh: float = h * layer[0]
		var ww: float = w * layer[1]
		var c := Color(layer[3], layer[2] * fade)
		const N := 12
		var a0 := Vector3.ZERO
		var b0 := Vector3.ZERO
		for i in N + 1:
			var k := lerpf(-1.0, 1.0, float(i) / N)
			var mid: Vector3 = at + along * k * hh - fwd * k * k * hh * 0.62 + fwd * layer[4] * w * 0.25
			var t := ww * pow(maxf(0.0, 1.0 - k * k), 0.7)
			if i % 2 == 1:
				t *= 1.12
			var a: Vector3 = mid + fwd * t * 0.8
			var b: Vector3 = mid - fwd * t * 1.3
			if i > 0:
				if i > 1:
					sk.tri3(a0, b0, b, w * 0.3 * layer[1], c)
				if i < N:
					sk.tri3(a0, a, b, w * 0.3 * layer[1], c)
				else:
					sk.tri3(a0, a, b0, w * 0.3 * layer[1], c)
			a0 = a
			b0 = b
	sk.glow3(at, h * 1.25, Color(rim, 0.4 * fade))
	for s: float in [-0.55, 0.55]:
		sk.glow3(at + along * s * h - fwd * 0.2 * h, h * 0.7, Color(rim, 0.3 * fade))


## Leerenschnitt. Stufe 1 gekreuzt, Stufe 2 mit Nachbildern.
static func getsuga(sk: Sketch, at: Vector3, fwd: Vector3, size: float, tier: int, rim: Color, inside: Color, fade: float, t: float) -> void:
	var h := MasteryData.GETSUGA_BASE_HALF_HEIGHT * size
	var w := 9.0 * size
	if tier >= 2:
		for i in 2:
			cut(sk, at - fwd * (34.0 + i * 32.0) * size, fwd, h * (0.86 - 0.14 * i), w * 0.6, 0.95, rim, rim, 0.3 * fade * (1.0 - 0.3 * i))
	for tilt: float in ([0.95] if tier != 1 else [0.8, -0.8]):
		cut(sk, at, fwd, h, w, tilt, rim, inside, fade)
	for i in 10:
		var k := fmod(t * 3.0 + i * 0.29, 1.0)
		var p := at + (UP * sin(i * 2.4) + ACROSS * cos(i * 1.7)) * h * 0.6 - fwd * k * 80.0 * size
		sk.ball3(p, Vector3.ONE * (1.0 - k) * 3.6 * size, Color(rim.lightened(0.3), (1.0 - k) * fade))


static func element(sk: Sketch, at: Vector3, fwd: Vector3, el: String, stage: int, r: float, spin: float, t: float, fade: float) -> void:
	var ec: Color = SkillData.RAS_ELEMENTS[el].color
	var side := ACROSS
	var up := side.cross(fwd).normalized()
	match el:
		"wind":
			for i in 2 + 2 * stage:
				var a := spin * 0.35 + i * TAU / (2 + 2 * stage)
				sk.arc3(at, up, side, r * (1.35 + 0.12 * (i % 4)), a, a + 0.7 + 0.2 * stage, maxf(1.0, r * 0.05), Color(ec, 0.8 * fade), 6)
			if stage >= 2:
				for i in 3 * (stage - 1):
					var a := -spin * 0.22 + i * TAU / (3 * (stage - 1))
					sk.arc3(at, fwd, side, r * 1.75, a, a + 0.9, maxf(1.0, r * 0.05), Color(1, 1, 1, 0.75 * fade), 6)
			if stage >= 3:
				for i in 5:
					var a := spin * 0.35 + i * TAU / 5.0
					var out := up * cos(a) + side * sin(a)
					var on := side * cos(a) - up * sin(a)
					var p := at + out * r * 1.5
					sk.tri3(p - on * r * 0.85, p + out * r * 0.42, p + on * r * 0.3, 1.5, Color(ec.lightened(0.5), 0.8 * fade))
		"fire":
			var n: int = [9, 14, 22][stage - 1]
			for i in n:
				var a := i * 2.4
				var wide: float = [0.5, 0.75, 1.3][stage - 1] * sqrt((i + 0.5) / n)
				var out := (-fwd * cos(wide) + (up * cos(a) + side * sin(a)) * sin(wide)).normalized()
				var l := r * (0.9 + 0.5 * absf(sin(t * 18.0 + i * 1.7))) * (1.0 + 0.2 * (stage - 1)) * (1.2 - 0.6 * wide)
				sk.seed3(at + out * (r * 0.6 + l * 0.5), out, l * 0.5, maxf(2.0, r * 0.15), Color(ec, 0.5 * fade))
				if stage >= 2:
					sk.seed3(at + out * (r * 0.65 + l * 0.3), out, l * 0.3, maxf(1.5, r * 0.08), Color(1.0, 0.85, 0.35, 0.7 * fade))
			sk.glow3(at - fwd * r, r * (2.0 + 0.5 * stage), Color(1.0, 0.6, 0.2, 0.5 * fade))
			if stage >= 2:
				for i in 6 * (stage - 1):
					var k := fmod(t * 2.2 + i * 0.37, 1.0)
					var p := at - fwd * r * (1.4 + 2.4 * k) + (up * sin(i * 2.4) + side * cos(i * 1.9)) * r * (0.5 + 0.8 * k)
					sk.ball3(p, Vector3.ONE * maxf(1.2, r * 0.1 * (1.0 - k)), Color(1.0, 0.75, 0.25, (1.0 - k) * fade))
		"lightning":
			for i in 2 + 2 * stage:
				var out := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
				var p := at + out * r * 0.85
				var pts := [p]
				for k in 2 + stage:
					p += out * r * 0.27 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * r * 0.24
					pts.append(p)
				if stage >= 2:
					sk.path3(pts, 1.5 + 0.8 * stage, Color(ec, 0.35 * fade))
				sk.path3(pts, 0.8 + 0.3 * stage, Color(ec.lightened(0.3), fade))
			if stage >= 3:
				sk.arc3(at, up, side, r * 1.4, 0.0, TAU, maxf(1.0, r * 0.035), Color(ec, 0.6 * fade), 24)
		"water":
			for k in stage:
				var tip := 0.5 + k * 0.9
				sk.arc3(at, fwd, (side * cos(tip) + up * sin(tip)).normalized(), r * (1.2 + 0.18 * k), 0.0, TAU, maxf(1.5, r * 0.08), Color(ec.lightened(0.15 * k), (0.65 - 0.08 * k) * fade), 24)
			for i in 4 + 3 * stage:
				var a := -spin * 0.6 + i * TAU / (4 + 3 * stage)
				sk.ball3(at + (fwd * cos(a) + side * sin(a) + up * 0.5 * sin(a * 2.0 + i)) * r * (1.15 + 0.17 * stage), Vector3.ONE * maxf(2.0, r * (0.1 + 0.025 * stage)), Color(ec.lightened(0.35), 0.85 * fade))
			if stage >= 3:
				for i in 5:
					var a := -spin * 0.3 + i * TAU / 5.0
					var out := up * cos(a) + side * sin(a)
					var on := side * cos(a) - up * sin(a)
					var p := at + out * r * 1.5
					sk.tri3(p - on * r * 0.6, p + out * r * 0.45, p + on * r * 0.3, 2.0, Color(ec.lightened(0.3), 0.8 * fade))
		"earth":
			var n := 3 + stage
			var s := maxf(3.5, r * (0.2 + 0.05 * stage))
			for i in n:
				var a := spin * 0.5 + i * TAU / n
				var p := at + (fwd * cos(a) + side * sin(a) + up * 0.35 * sin(a + i)) * r * 1.35
				sk.ball3(p, Vector3(s, s * 0.8, s * 1.1), Color(ec, fade))
				if stage >= 2:
					sk.ball3(p + UP * s * 0.45, Vector3(s * 0.5, s * 0.5, s * 0.9), Color(1.0, 0.75, 0.3, fade))
			if stage >= 3:
				for i in 7:
					var a := -spin * 0.3 + i * TAU / 7.0
					sk.ball3(at + (up * cos(a) + side * sin(a)) * r * 1.8, Vector3.ONE * s * 0.6, Color(ec.lightened(0.15), fade))


## Sonnenlanze.
static func beam(_sk: Sketch, b: Node2D) -> void:
	if not b.has_meta("comet"):
		Comet.ignite(_at(b), _way(b, b.facing), b.height * S, b.color)
	Comet.lance(b, b.height * S, b.length * S, b.color, b.core, b.tier, func() -> Array:
		var k: float = 0.0 if b.hold else b._t / b.life
		return [b.height * S * (1.0 - 0.6 * k), 1.0 - k * k, b.length * S, _way(b, b.facing)])


## Druckwelle: der Knoten sagt nur wo, wie weit und welche Farbe.
static func shock(n: Node2D, r: float, c: Color, thick: bool) -> void:
	if n.has_meta("boom"):
		return
	n.set_meta("boom", true)
	if thick:
		Blast.will(_at(n), r * S, c)
	else:
		Blast.boom(_at(n), r * S, c)


static func patch(sk: Sketch, p: Node2D) -> void:
	var fade := clampf((p.lifetime - p._t) / 0.4, 0.0, 1.0)
	var t: float = p._t
	var w: float = p.width * 0.5
	match p.style:
		"ember":
			flames(sk, Vector3.ZERO, Vector2(w, minf(w, 34.0)), int(w * 2.0 / 9.0) + 4, 22.0, t, Color(1.0, 0.5, 0.15), fade)
		"blossom":
			var grow := minf(t * 3.0, 1.0)
			sk.rod3(Vector3.ZERO, Vector3(0, -14.0 * grow, 0), 1.5, Color(0.4, 0.75, 0.3, fade))
			var mid := Vector3(0, -16.0 * grow, 0)
			for i in 6:
				var a := i * TAU / 6.0 + sin(t * 1.5) * 0.2
				sk.seed3(mid + Vector3(cos(a), -0.35, sin(a)) * 6.0 * grow, Vector3(cos(a), -0.35, sin(a)), 5.0 * grow, 2.6 * grow, Color(0.75, 1.0, 0.6, fade))
			sk.ball3(mid, Vector3.ONE * 3.2 * grow, Color(1.0, 0.95, 0.5, fade))
			sk.glow3(mid, 30.0, Color(0.7, 1.0, 0.5, 0.6 * fade))
		"roots":
			var up := sin(clampf(t / p.lifetime, 0.0, 1.0) * PI)
			for i in 9:
				var a := i * TAU / 9.0
				var out := Vector3(cos(a), 0, sin(a))
				var on := Vector3(-sin(a), 0, cos(a))
				var h := (38.0 + 14.0 * sin(i * 1.7)) * up
				sk.path3([out * w * 0.5, out * w * 0.7 + UP * h * 0.45 + on * 6.0, out * w * 0.45 + UP * h * 0.85, out * w * 0.16 + UP * h - on * 5.0], 2.6, Color(0.5, 0.8, 0.35, 0.95 * fade))


## Ein Stück brennender Boden, halb so breit wie `half`.
static func flames(sk: Sketch, at: Vector3, half: Vector2, n: int, h: float, t: float, c: Color, fade: float) -> void:
	sk.glow3(at + UP * h * 0.4, maxf(half.x, half.y) * 1.5, Color(c, 0.45 * fade))
	for i in n:
		var a := i * 2.4
		var q := sqrt((i + 0.5) / n)
		var p := at + Vector3(cos(a) * half.x * q, 0, sin(a) * half.y * q)
		var l := h * (0.6 + 0.4 * absf(sin(t * 7.0 + i * 1.9))) * fade * (1.2 - 0.5 * q)
		sk.seed3(p + UP * l * 0.42, Vector3(sin(t * 6.0 + i) * 0.2, -1, cos(t * 5.0 + i) * 0.2), l * 0.62, h * 0.2, Color(c.lightened(0.12 * (i % 3)), 0.75 * fade))
		if i % 2 == 0:
			sk.seed3(p + UP * l * 0.25, UP, l * 0.34, h * 0.12, Color(1.0, 0.9, 0.45, 0.9 * fade))


## Geschosse der Spielfigur (player_projectile.gd).
static func own(sk: Sketch, p: Node2D) -> void:
	var c: Color = p._color()
	var fade := clampf((p.lifetime - p._t) / 0.15, 0.0, 1.0)
	var fwd := _v(p.velocity.normalized()) if p.velocity != Vector2.ZERO else Vector3.RIGHT
	var t: float = p._t
	match p.style:
		"getsuga":
			var cols: Array = MasteryData.getsuga_colors(p.tier, p.bankai)
			var rim: Color = p.owner_color if p.owner_color.a > 0.0 else cols[0]
			Comet.rift(p, MasteryData.GETSUGA_BASE_HALF_HEIGHT * S * p.size_scale, [0.95] if p.tier != 1 else [0.8, -0.8], rim, cols[1], 1.0 + 0.12 * p.tier, p.bankai)
		"sword_wave":
			Comet.rift(p, 0.84, [1.15], c, c.lightened(0.3), 0.75)
		"bankai_wave":
			Comet.rift(p, 0.95, [1.15, 0.45], c, Color(0.2, 0.06, 0.02), 0.9, true)
		"air_ball":
			Comet.air_ball(p, 0.55, c)
		"shadow":
			for i in 3:
				var o := -fwd * i * 18.0
				var a := (0.88 - i * 0.28) * fade
				var dark := Color(0.16, 0.13, 0.32, a)
				sk.seed3(o + UP * 2.0, Vector3(fwd.x * 0.5, -1, 0), 30.0, 11.0, dark)
				sk.ball3(o + fwd * 13.0 + UP * 32.0, Vector3.ONE * 10.0, dark)
			sk.rod3(fwd * 6.0 + UP * 8.0, fwd * 50.0 + UP * 14.0, 2.0, Color(c, fade))
			sk.glow3(Vector3.ZERO, 70.0, Color(c, 0.4 * fade))
		"tide_wave":
			Comet.surge(p, 3.4, 5.0 if not Deep.flat else 1.9, Color(0.1, 0.45, 0.9))
		"ki":
			Comet.ball(p, 0.16, c, 0.45, false, 2.8)
		_:
			Comet.ball(p, 0.14, c, 0.3, false, 1.8)


## Geschosse der Gegner (enemy_projectile.gd). Kugeln, Bomben, Geister und die
## Kette malt es selbst.
static func foe(sk: Sketch, p: Node2D) -> bool:
	var tint := Color(0.6, 0.9, 1.0) if p.reflected else Color.WHITE
	var t: float = p._t
	var d := signf(p.velocity.x) if p.velocity.x != 0.0 else 1.0
	var fwd := _v(p.velocity.normalized()) if p.velocity != Vector2.ZERO else Vector3(d, 0, 0)
	var k: float = p.scale_k
	if p.reflected and p.has_meta("comet") and not p.has_meta("turned"):
		p.set_meta("turned", true)
		if is_instance_valid(p.get_meta("comet")):
			p.get_meta("comet").let_go()
	match p.style:
		"orb":
			Comet.ball(p, 0.24, Color(1.0, 0.2, 0.45) * tint, 0.5)
			return true
		"ray":
			Comet.ball(p, 0.15, Color(1.0, 0.8, 0.3) * tint, 0.4, false, 3.4)
			return true
		"rift":
			Comet.rift(p, 1.16, [0.95], Color(1.0, 0.25, 0.35) * tint, Color(0.18, 0.03, 0.2), 1.0)
			return true
		"crescent":
			Comet.rift(p, 0.95 * k, [1.1], Color(0.55, 0.7, 1.0) * tint, Color(0.75, 0.85, 1.0), 0.9)
			return true
		"whirl":
			Comet.whirl(p, 0.5, Color(1.0, 0.3, 0.4) * tint, [])
			return true
		"cero":
			Comet.ball(p, 0.64, Color(0.95, 0.12, 0.3) * tint, 1.6)
			return true
		"big_bang":
			Comet.ball(p, 0.55 * k, Color(0.35, 0.65, 1.0) * tint, 1.4 * k)
			return true
		"fireball":
			Comet.ball(p, 0.52, Color(1.0, 0.42, 0.1) * tint, 1.4, true)
			return true
		"tide":
			Comet.surge(p, 1.5 * k, Deep.HALF * S + 0.8 if not Deep.flat else 1.2, Color(0.12, 0.42, 0.85) * tint)
			return true
		"fire":
			flames(sk, Vector3.ZERO, Vector2(40, 34), 16, 34.0, t * 1.6, Color(1.0, 0.5, 0.12), clampf(p.lifetime - t, 0.0, 1.0))
		"glass":
			var fade := clampf(p.lifetime - t, 0.0, 1.0)
			for i in 14:
				var a := i * 2.4
				var q := sqrt((i + 0.5) / 14.0)
				var at := Vector3(cos(a) * 40.0 * q, 0, sin(a) * 34.0 * q)
				var h := 12.0 + fmod(float(i) * 7.3, 14.0)
				sk.tri3(at + Vector3(-5, 0, -3), at + Vector3(5, 0, 3), at + Vector3((i % 3 - 1) * 5.0, -h, (i % 2) * 4.0), 2.5, Color(0.78, 0.94, 1.0, 0.88 * fade))
			sk.glow3(UP * 6.0, 50.0, Color(0.7, 0.9, 1.0, 0.3 * fade))
		"splinter":
			sk.seed3(Vector3.ZERO, fwd, 16.0, 4.0, Color(0.8, 0.95, 1.0) * tint)
			sk.glow3(Vector3.ZERO, 22.0, Color(0.6, 0.85, 1.0, 0.6))
		"snare":
			var fade := clampf(p.lifetime - t, 0.0, 1.0)
			var q := clampf(t / maxf(p.arm, 0.01), 0.0, 1.0)
			sk.ball3(UP * 1.0, Vector3(80, 1.5, 68), Color(0.12, 0.0, 0.25, (0.35 + 0.4 * q) * fade))
			sk.arc3(UP * 3.0, Vector3(1, 0, 0), Vector3(0, 0, 0.85), 80.0, 0, TAU, 3.0, Color(0.8, 0.4, 1.0, (0.4 + 0.5 * q) * fade), 28)
			if t >= p.arm:
				for i in 11:
					var a := i * 2.4
					var r := 66.0 * sqrt((i + 0.5) / 11.0)
					var at := Vector3(cos(a) * r, 0, sin(a) * r * 0.85)
					var hh := 30.0 + sin(t * 9.0 + i * 1.9) * 12.0
					sk.path3([at, at + UP * hh * 0.6 + Vector3(sin(t * 5.0 + i) * 6.0, 0, 4), at + UP * hh], 3.0, Color(0.35, 0.1, 0.6, 0.95 * fade))
		"phantom":
			var on: bool = t >= p.arm
			var a := 0.88 if on else (0.5 if int(t * 24.0) % 2 == 0 else 0.15)
			var dark := Color(0.2, 0.08, 0.34, a)
			var lean := d * (18.0 if on else 0.0)
			sk.seed3(Vector3(lean * 0.5, -40, 0), Vector3(lean, -80, 0), 42.0, 16.0, dark)
			sk.ball3(Vector3(lean, -90, 0), Vector3.ONE * 13.0, dark)
			for z: float in [-5.0, 5.0]:
				sk.ball3(Vector3(lean + 11.0 * d, -92, z), Vector3.ONE * 2.8, Color(1, 0.3, 0.3, a))
			sk.glow3(Vector3(0, -50, 0), 90.0, Color(0.6, 0.2, 1.0, 0.4 * a))
			if on:
				for i in 3:
					sk.seed3(Vector3(-d * (40.0 + i * 26.0), -44, 0), UP, 36.0, 13.0, Color(0.4, 0.15, 0.65, 0.3 - 0.08 * i))
			else:
				sk.rod3(Vector3(0, -40, 0), Vector3(d * 140.0, -40, 0), 1.5, Color(1.0, 0.3, 0.3, 0.6))
		"shuriken":
			var r := 32.0 * k
			for i in 4:
				var a := t * 18.0 + i * PI * 0.5
				var v := func(q: float, l: float) -> Vector3: return Vector3(cos(q) * l, 0, sin(q) * l)
				sk.tri3(v.call(a + 0.6, r * 0.32), v.call(a, r), v.call(a - 0.6, r * 0.32), 2.5, Color(0.78, 0.82, 0.9) * tint)
				sk.tri3(v.call(a + 0.6, r * 0.32), v.call(a - 0.6, r * 0.32), Vector3.ZERO, 2.5, Color(0.6, 0.64, 0.72) * tint)
			sk.ball3(Vector3.ZERO, Vector3(r * 0.2, 5, r * 0.2), Color(0.2, 0.2, 0.25))
			sk.arc3(Vector3.ZERO, Vector3.RIGHT, ACROSS, r * 1.05, t * 18.0, t * 18.0 + 4.5, 1.2, Color(0.85, 0.92, 1.0, 0.5), 14)
		"pillar":
			_pillar(sk, p, tint)
		"beam":
			_foe_beam(sk, p)
		_:
			return false
	return true


static func _pillar(sk: Sketch, p: Node2D, tint: Color) -> void:
	var k: float = p.scale_k
	var t: float = p._t
	if t < p.arm:
		var q := clampf(t / maxf(p.arm, 0.01), 0.0, 1.0)
		sk.ball3(UP, Vector3(32 * k, 2, 32 * k), Color(0.7, 0.2, 1.0, 0.25 + 0.5 * q))
		sk.arc3(UP * 3.0, Vector3.RIGHT, ACROSS, 32.0 * k, 0, TAU, 2.5, Color(0.95, 0.65, 1.0, 0.4 + 0.6 * q), 22)
		sk.rod3(Vector3.ZERO, UP * 340.0 * k, 30.0 * k * q, Color(0.6, 0.2, 1.0, 0.06 + 0.08 * q))
		return
	Comet.column(p, 0.62 * k, 6.8 * k, Color(0.6, 0.22, 1.0) * tint)


static func _foe_beam(sk: Sketch, p: Node2D) -> void:
	var l := Vector3(1000.0 * p.scale_k * (1.0 if p.beam_dir > 0.0 else -1.0), 0, 0)
	if p._t < p.arm:
		var q := clampf(p._t / maxf(p.arm, 0.01), 0.0, 1.0)
		sk.rod3(Vector3.ZERO, l, 2.0, Color(1.0, 0.3, 0.4, 0.3 + 0.6 * q))
		sk.rod3(Vector3.ZERO, l, 26.0 * q, Color(1.0, 0.2, 0.3, 0.08 + 0.1 * q))
		sk.ball3(Vector3.ZERO, Vector3.ONE * (10.0 + 22.0 * q), Color(1.0, 0.4, 0.5, 0.5 + 0.4 * q))
		sk.glow3(Vector3.ZERO, 40.0 + 60.0 * q, Color(1.0, 0.3, 0.4, 0.8))
		return
	if not p.has_meta("comet"):
		Comet.ignite(_at(p), _way(p, p.beam_dir), 0.8, Color(1.0, 0.2, 0.35))
	Comet.lance(p, 0.9, l.length() * S, Color(1.0, 0.16, 0.32), Color(1.0, 0.85, 0.9), 1, func() -> Array:
		return [0.95, clampf((p.lifetime - p._t) / 0.2, 0.0, 1.0), 20.0 * p.scale_k, _way(p, p.beam_dir)])


static func _hands(sk: Sketch, at: Vector3) -> Vector3:
	return sk.global_transform * (Vector3(at.x, -at.y, at.z) * S)


## Was sich vor den Händen sammelt, solange die Taste gehalten wird.
static func charge(sk: Sketch, p: Node2D) -> void:
	var s = p.skills
	var t: float = p._anim
	var f: float = p.facing
	var dir := _v(s.aim_dir(f, p.puppet_aim if p.puppet else s.aim))
	var from := UP * 48.0
	var guide := 60.0
	var col := Color.WHITE
	var shown := 0.15
	if not s.charge_skill in SkillData.CHARGED_SHOTS:
		var r := MasteryData.kame_ball_radius(s.charge_power())
		var tier: int = p.puppet_kame_tier if p.puppet else s.kame_tier()
		var cols: Array = MasteryData.kame_colors(tier)
		col = cols[0]
		Comet.gather(p, _hands(sk, from + dir * (14.0 + r)), r * S * 1.1, col, cols[1], s.charge_power(), 0.0)
		guide = 14.0 + r * 2.0 + 30.0
	else:
		if s.charge_t < 0.1:
			return
		var size: float = p.puppet_shot_size if p.puppet and p.puppet_shot_size > 0.0 else s.shot_preview()
		var full: float = 0.95 if s.charge_power() >= 1.0 else 0.65
		size *= 1.0 + 0.05 * sin(t * 40.0)
		if s.charge_skill == "getsuga":
			var tier: int = 0 if p.puppet else MasteryData.getsuga_tier(GameState.prof_level("getsuga"))
			var cols: Array = MasteryData.getsuga_colors(tier, s.has_mode("bankai"))
			col = cols[0]
			getsuga(sk, from + dir * (34.0 + 26.0 * size), dir, size * 0.8, mini(tier, 1), col, cols[1], full * 0.55, t)
			Comet.gather(p, _hands(sk, from + dir * (34.0 + 26.0 * size)), 0.35 * size, col, cols[1], s.charge_power(), 2.0)
			guide = 80.0 + 26.0 * size
		else:
			var r := MasteryData.RAS_RADIUS * size
			var elements: Array = [] if p.puppet else GameState.ras_elements()
			col = SkillData.ras_color(elements)
			var ranks := {}
			for e: String in elements:
				ranks[e] = GameState.ras_element_rank(e)
			Comet.gather(p, _hands(sk, from + dir * (16.0 + r)), r * S, col, Color.WHITE, s.charge_power(), 1.0)
			for e: String in elements:
				element(sk, from + dir * (16.0 + r), dir, e, int(ranks[e]), r, t * 30.0, t, full * 0.6)
			guide = 40.0 + r * 2.0
		shown = SkillData.TAP_TIME
	if s.charge_t >= shown:
		for i in 6:
			var p0 := from + dir * (guide + i * 46.0)
			sk.rod3(p0, p0 + dir * 22.0, 1.6, Color(col.lightened(0.3), 0.6 - i * 0.08))
