extends RefCounted
## The chest of a cellar or a walled-up room: its picture and what is in it.
## What is worth finding once (a memory, a push for a mastery) is only in
## there the first time; life, energy and XP are there on every run.

const GOLD := Color(1.0, 0.83, 0.4)


## `id`: the map object it belongs to. `rich`: the treasure of a walled-up room.
static func give(player: Node, at: Vector2, id: int, rich: bool) -> void:
	var first := GameState.find_secret(ObjectData.secrets(MapGen.current).find(id))
	Sfx.play("levelup", 1.2)
	GameFeel.hit_spark(at + Vector2(0, -30), 0.0, GOLD, 3.0 if rich else 2.0)
	GameFeel.text_popup(at + Vector2(0, -70), "Geheimer Fund", GOLD)
	player.heal(player.stats.max_hp * (0.5 if rich else 0.3))
	player.add_energy(player.stats.max_energy)
	var main := player.get_tree().current_scene
	if main and main.has_method("_on_xp_collected"):
		main._on_xp_collected(int(round((26.0 if rich else 14.0) * GameState.enemy_mult())))
	if main and main.has_method("give_material"):
		main.give_material(EconomyData.MATS_RICH if rich else EconomyData.MATS_TREASURE, at)
	if not first or not rich:
		return
	# Every third room keeps a memory, the others help the best mastery along.
	var room := (GameState.stage + id) % 3 == 0
	if room and not StoryData.next_memory(GameState.stage, GameState.memories).is_empty() and main and main.has_method("show_memory"):
		main.show_memory()
		return
	var m := GameState.best_mastery()
	if m != "":
		GameState.add_prof(m, int(MasteryData.prof_xp_for(GameState.prof_level(m)) * 0.5))
		GameFeel.text_popup(at + Vector2(0, -100), "Meisterung wächst", Color(0.7, 1.0, 0.75))


static func paint(b: MeshBrush, c: Vector2, opened: bool, open_t: float) -> void:
	var wood := Color(0.55, 0.33, 0.19)
	var gold := GOLD.darkened(0.12)
	b.glow(c + Vector2(0, -20), 74, 60, Color(GOLD, 0.35 + 0.25 * float(opened)))
	# Offen zum Weg zurück, von wo man kommt.
	b.block(Rect2(c.x - 20, c.y - 28, 40, 28), -32.0, 32.0, wood, wood.darkened(0.12))
	for z: float in [-26.0, 0.0, 26.0]:
		b.block(Rect2(c.x - 21.5, c.y - 28.5, 43, 29), z - 3.0, z + 3.0, gold)
	var lift := minf(open_t * 5.0, 1.0) if opened else 0.0
	var hinge := Vector3(c.x + 19.0, c.y - 28.0, 0)
	const N := 6
	for i in N:
		# Gewölbter Deckel, dreht sich um die hintere Kante.
		var a0 := PI * i / N
		var a1 := PI * (i + 1) / N
		var on := func(a: float, z: float) -> Vector3:
			var p := Vector2(-19.5 - cos(a) * 20.5, -sin(a) * 15.0).rotated(lift * 1.75)
			return hinge + Vector3(p.x, p.y, z)
		b.quad(on.call(a0, -32), on.call(a1, -32), on.call(a1, 32), on.call(a0, 32), wood.lightened(0.14 - 0.02 * i))
		for z: float in [-26.0, 0.0, 26.0]:
			b.pole(on.call(a0, z), on.call(a1, z), 2.6, gold)
		for z: float in [-32.0, 32.0]:
			b.quad(on.call(a0, z), on.call(a1, z), on.call(PI * 0.5, z).lerp(on.call(0.0, z), 0.5), on.call(a0, z), wood)
	b.block(Rect2(c.x - 24, c.y - 34, 5, 13), -6.0, 6.0, GOLD.lightened(0.2))
	if opened:
		b.block(Rect2(c.x - 17, c.y - 30, 34, 4), -28.0, 28.0, GOLD.lightened(0.15))
		b.glow(c + Vector2(0, -34), 70, 56, Color(1, 0.9, 0.5, 0.8 * (1.0 - minf(open_t, 0.8))))
