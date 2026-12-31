class_name ObjectData
## Things on the map that answer to a hit: what they do (numbers) and where
## they stand. furnish() adds to every finished map
##   objects  [{kind, look, at, yaw}] built by stage.gd (scripts/world/objects)
## The index in `objects` is the id used in co-op, where every client builds
## the same list from the same stage number.
##
## Objects never hurt a player. Damage is a share of the enemy's full life,
## so an object is worth the same in stage 2 and in stage 30.

const SHARE := {"log": 0.34, "fruit": 0.42, "crane": 0.6, "mirror": 0.08, "crystal": 0.3}
## Bosses take only this part of it, elites a bit more.
const BOSS_PART := 0.06
const ELITE_PART := 0.6

const LOG_ROPE := 300.0
const BELL_RADIUS := 430.0
const BELL_STUN := 1.7
const FRUIT_RADIUS := 150.0
const CRANE_HEIGHT := 340.0
const MIRROR_LENGTH := 640.0
const CRYSTAL_RADIUS := 330.0

## Free room an object needs around it (m).
const ROOM := {"log": 4.2, "crane": 2.6, "bell": 2.4, "mirror": 2.0, "crystal": 2.0, "fruit": 1.4}
## Per region: the big object, what else comes up, the look of the blast fruit.
const REGIONS := [
	{"main": "bell", "other": "log", "fruit": "pot"},
	{"main": "crane", "other": "bell", "fruit": "barrel"},
	{"main": "mirror", "other": "bell", "fruit": "pot"},
	{"main": "log", "other": "bell", "fruit": "fruit"},
	{"main": "crystal", "other": "mirror", "fruit": "shard"},
]


static func furnish(m: Dictionary, stage: int, seed_value: int) -> void:
	# Its own dice: the map itself stays what it was before.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 5
	var kit: Dictionary = REGIONS[MapGen.region(stage)]
	for i in m.arenas.size():
		var a: Dictionary = m.arenas[i]
		if a.has("bare"):
			continue   # its own rule is enough
		# Always something, and every other arena the region's big object.
		if i % 2 == 1 or rng.randf() < 0.45:
			_put(m, String(kit.main if rng.randf() < 0.75 else kit.other), "", a.at, a.r * 0.45, a.r * 0.8, rng)
		if i % 2 == 0 or rng.randf() < 0.45:
			_fruits(m, kit, a, rng)
	# Two of them for the boss, one on each side.
	for side: float in [90.0, -90.0]:
		var dir := deg_to_rad(float(m.boss.yaw) + side)
		var c: Vector3 = m.boss.at + Vector3(cos(dir), 0, sin(dir)) * m.boss.r * 0.68
		_put(m, String(kit.main), "", c, 0.0, 130.0, rng)
	_crystals(m, rng)


## Leerenkristalle: they float over high places beside the fights, three of
## them spread over the whole map. Where nothing stands, over the way itself.
const CRYSTALS := 3


static func _crystals(m: Dictionary, rng: RandomNumberGenerator) -> void:
	if not m.shards.is_empty() or m.arenas.is_empty():
		return
	var n: int = m.arenas.size()
	var used := {}
	for k in CRYSTALS:
		var best := []
		var first := roundi((k + 0.5) * n / CRYSTALS - 0.5)
		for step in n:
			var i := (first + step) % n
			if used.has(i):
				continue
			var a: Dictionary = m.arenas[i]
			best = _high(m, MapGen.to_m(a.at), float(a.r) / MapGen.M)
			if not best.is_empty():
				used[i] = true
				break
		if not best.is_empty():
			m.shards.append(MapGen.px(best[rng.randi() % best.size()] + Vector3(0, 1.1, 0)))
			continue
		# Over the way, as high as a jump carries.
		var l: Array = m.links[clampi(int((k + 0.5) * m.links.size() / CRYSTALS), 0, m.links.size() - 1)]
		m.shards.append((m.path[l[0]] as Vector3).lerp(m.path[l[1]], 0.5) + Vector3(0, -130, 0))


## Tops of what stands in or around an arena, 1.2 to 5.2 m high (m).
static func _high(m: Dictionary, c: Vector3, r: float) -> Array:
	var out := []
	for s: Dictionary in m.sections:
		for w: Dictionary in s.works:
			if not w.k in ["post", "slab"] or w.has("group") or w.has("crumble"):
				continue
			var up: float = w.at.y - c.y
			if up < 1.2 or up > 5.2 or Vector2(w.at.x - c.x, w.at.z - c.z).length() > r + 6.0:
				continue
			if (float(w.r) if w.has("r") else minf(w.size.x, w.size.z) * 0.5) < 0.65:
				continue
			# Nothing right above it.
			var free := true
			for o: Dictionary in s.works:
				if o != w and o.has("at") and o.k in ["post", "slab"] and o.at.y > w.at.y + 0.3 and o.at.y < w.at.y + 9.0:
					var big: float = float(o.r) if o.has("r") else maxf(o.size.x, o.size.z) * 0.5
					if Vector2(o.at.x - w.at.x, o.at.z - w.at.z).length() < big + 0.5:
						free = false
						break
			if free:
				out.append(w.at)
	return out


## Ids of the objects that hide a treasure. Their order is what the save
## counts found secrets by (GameState.find_secret).
static func secrets(m: Dictionary) -> Array:
	return range(m.objects.size()).filter(func(i: int) -> bool: return m.objects[i].kind == "stash")


## Somewhere between r0 and r1 (px) around c where it has room.
static func _put(m: Dictionary, kind: String, look: String, c: Vector3, r0: float, r1: float, rng: RandomNumberGenerator) -> bool:
	for attempt in 30:
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(r0, r1)
		if roomy(m, p, float(ROOM[kind]) * MapGen.M):
			m.objects.append({"kind": kind, "look": look, "at": p.round(), "yaw": rng.randf() * TAU})
			return true
	return false


## One to three blast fruits close enough to set each other off.
static func _fruits(m: Dictionary, kit: Dictionary, a: Dictionary, rng: RandomNumberGenerator) -> void:
	if not _put(m, "fruit", kit.fruit, a.at, a.r * 0.25, a.r * 0.8, rng):
		return
	var c: Vector3 = m.objects[-1].at
	for i in rng.randi_range(0, 2):
		_put(m, "fruit", kit.fruit, c, 75.0, 125.0, rng)


## Nothing built and nothing else within r (px)?
static func roomy(m: Dictionary, p: Vector3, r: float) -> bool:
	var q := MapGen.to_m(p)
	for s: Dictionary in m.sections:
		for w: Dictionary in s.works:
			if w.has("at") and absf(w.at.y - q.y) < 7.0:
				var big: float = float(w.r) if w.has("r") else (Vector2(w.size.x, w.size.z).length() * 0.5 if w.has("size") else 1.8)
				if Vector2(q.x - w.at.x, q.z - w.at.z).length() < r / MapGen.M + big:
					return false
	for o: Dictionary in m.objects:
		if (o.at as Vector3).distance_to(p) < r + float(ROOM.get(o.kind, 1.6)) * MapGen.M * 0.5:
			return false
	return true
