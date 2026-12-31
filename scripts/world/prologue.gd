extends Paint
## Plays the prologue (data/prologue_data.gd): one scene after the other, step
## by step, on a map of its own (StageData.prologue, GameState.start_prologue).
## main.gd adds this node instead of telling the story of a stage; the stage
## director has no waves here and only lends its arena walls.
##
## Nobody can die, nothing is trained and nothing dropped. Finished scenes are
## saved, so an interrupted prologue goes on with the scene it stopped in.

signal finished

const Teacher := preload("res://scripts/enemies/teacher.gd")
const Puppet := preload("res://scripts/enemies/straw_puppet.gd")
const Night := preload("res://scripts/ui/prologue_night.gd")

const MEET_DISTANCE := 340.0
const HEAL_PER_SEC := 10.0
const ENERGY_PER_SEC := 30.0
## A skill's hit counts for its goal this long after it was used.
const HIT_WINDOW := 1.4
const STUDENTS := 6
const ROLLERS := 6

var main: Node            # set by main.gd
var teacher: Teacher
var night: CanvasLayer

var _scene := 0
var _step := -1
var _what := ""
var _arg: Variant
var _t := 0.0             # seconds in this step
var _gates := {}          # scene -> gate
var _puppets := {}        # scene -> [puppets]
var _students: Array = []
var _bubble := ""
var _bubble_t := 0.0
var _bubble_len := 1.0
var _hits := 0
var _style := ""
var _used := {}           # skill -> seconds since it was last used
var _cooldowns := {}
var _cut := {}            # puppets hit by the running Leerenschnitt
var _goal_done := false
var _beaten := false
var _canvas: Control


func _ready() -> void:
	_scene = GameState.prologue_from()
	main.player.undying = true
	var scene: Dictionary = PrologueData.SCENES[_scene]
	main.player.set_spot(PrologueData.at(scene.from) + Vector3(0, -4, 0))
	View.cam.start(main.player)
	for i in PrologueData.SCENES.size():
		if float(PrologueData.SCENES[i].gate) <= 0.0:
			continue
		_gates[i] = get_tree().get_first_node_in_group("gate_scene%d" % i)
		if i < _scene:
			_gates[i].open(true)
	for p: Array in PrologueData.PUPPETS:
		_add_puppet(p[0], p[1], p[2])
	teacher = Teacher.new()
	teacher.setup("boss", 1.0)
	teacher.s = float(scene.from) + 160.0
	teacher.beaten.connect(func() -> void: _beaten = true)
	add_child(teacher)
	_style = GameState.style
	var layer := CanvasLayer.new()
	layer.layer = 6   # above the HUD, below the touch buttons and menus
	add_child(layer)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_bubble)
	layer.add_child(_canvas)
	main.hud.story(PrologueData.TITLE, PrologueData.INTRO, 6.0)
	_next_step()


func _add_puppet(scene: int, x: float, kind: String, spot := Vector3.INF) -> Puppet:
	var p := Puppet.new()
	p.kind = kind
	var at := PrologueData.at(x, PrologueData.CLIFF if kind == "roof" else 0.0)
	if spot != Vector3.INF:
		at = spot
	at.y = MapGen.floor_of(at + Vector3(0, -80, 0))
	p.set_spot(at + Vector3(0, -2, 0))
	p.facing = -1.0
	p.lane = Deep.lane_of(PrologueData.ahead(x))
	if p.lane.dot(PrologueData.ahead(x)) < 0.0:
		p.facing = 1.0
	p.struck.connect(_on_struck)
	add_child(p)
	if scene < _scene:
		p.topple()
	if not _puppets.has(scene):
		_puppets[scene] = []
	_puppets[scene].append(p)
	return p


# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if delta <= 0.0 or night != null:
		return
	_t += delta
	_bubble_t = maxf(0.0, _bubble_t - delta)
	_canvas.queue_redraw()
	_help_player(delta)
	_watch_skills(delta)
	if _step_done():
		_next_step()


func _next_step() -> void:
	_step += 1
	if _step >= PrologueData.SCENES[_scene].steps.size():
		for p: Puppet in _puppets.get(_scene, []):
			p.topple()
		_scene += 1
		_step = 0
		GameState.prologue_scene_done(_scene)
	var s: Array = PrologueData.SCENES[_scene].steps[_step]
	_what = s[0]
	_arg = s[1] if s.size() > 1 else null
	_t = 0.0
	_start_step()


func _start_step() -> void:
	match _what:
		"walk":
			teacher.walk_to(_arg)
		"say":
			_bubble = Lang.t(_arg)
			# Long enough to read, and shown a bit longer than it holds up.
			_bubble_len = (1.4 + 0.045 * String(_arg).length()) * (1.8 if Settings.long_texts else 1.0)
			_bubble_t = _bubble_len + 1.5
		"demo":
			_demo(_arg)
		"learn":
			GameState.learn_skill(_arg)
		"goal":
			_start_goal(_arg)
		"lock":
			main.director._lock_arena(PrologueData.court(_scene))
		"open":
			main.director._unlock_arena()
			_gates[_scene].open()
		"topple":
			for p: Puppet in _puppets.get(_scene, []):
				p.topple()
		"fight":
			teacher.start_fight(PrologueData.court(_scene))
			main.hud.boss = teacher
			Music.play_boss(GameState.stage)
		"bow":
			main.hud.boss = null
			main.director._unlock_arena()
			Music.play_stage(GameState.stage)
			teacher.bowing = true
		"night":
			_start_night()


func _step_done() -> bool:
	match _what:
		"meet":
			return Deep.dist(main.player, teacher) < MEET_DISTANCE and not teacher.walking()
		"say":
			return _t >= _bubble_len
		"demo":
			return _t >= 1.1
		"goal":
			if not _goal_done and _reached(_arg):
				_goal_done = true
				_t = 0.0
				Sfx.play("orb", 1.6)
				main.tutorial.finish_lesson()
			return _goal_done and _t >= 0.9
		"topple":
			return _t >= 0.5
		"bow":
			return _t >= 1.0
		"night":
			return false
	return true


## Vael does it first (drawn only, like a partner's skill in co-op).
func _demo(id: String) -> void:
	teacher.swing()
	var was := Deep.enter(teacher)
	_show_demo(id, teacher.global_position + Vector2(40 * teacher.facing, -52), teacher.facing)
	Deep.leave(was)
	for p: Puppet in _puppets.get(_scene, []):
		if id != "kamehameha" and id != "sword":   # doesn't shake the puppet that waits for the player
			p.wobble(8.0)


func _show_demo(id: String, at: Vector2, dir: float) -> void:
	var here := {"x": at.x, "y": at.y, "z": teacher.depth, "ux": teacher.lane.x, "uz": teacher.lane.y}
	match id:
		"sword":
			Sfx.play("swing", 1.0)
			GameFeel.hit_spark(at + Vector2(30 * dir, 0), dir, Color.WHITE, 1.2)
			return
		"getsuga":
			Sfx.play("wave", 1.0)
			main.coop._on_fx({"k": "proj", "s": "getsuga", "vx": MasteryData.GETSUGA_SPEED * dir, "l": 0.8}.merged(here))
		"rasengan":
			main.coop._on_fx({"k": "ras", "dx": dir, "rg": 300.0}.merged(here))
		"kamehameha":
			var cols: Array = MasteryData.kame_colors(0)
			main.coop._on_fx({"k": "beam", "f": dir, "len": 900.0, "h": 60.0, "c": cols[0].to_html(false), "cc": cols[1].to_html(false), "l": 0.7}.merged(here))
		"clones":
			teacher.show_clones()
			Sfx.play("dash", 1.4)
		"haoshoku":
			main.coop._on_fx({"k": "ring", "r": 170.0, "c": "8ce6f2", "th": true}.merged(here).merged({"x": teacher.global_position.x}, true))
			Sfx.play("aura", 0.6)


# ---------------------------------------------------------------------------
# Goals
# ---------------------------------------------------------------------------

func _start_goal(id: String) -> void:
	_goal_done = false
	_hits = 0
	_cut.clear()
	_style = GameState.style
	match id:
		"energy":
			main.player.energy = minf(main.player.energy, main.player.stats.max_energy * 0.1)
		"students":
			for i in STUDENTS:
				_add_student(TAU * i / STUDENTS, i / 2)
		"will":
			for i in ROLLERS:
				var p := _add_puppet(_scene, PrologueData.ARENAS[_scene].x, "wheels", _round(TAU * i / ROLLERS, 40.0))
				p.rolls = true
	main.tutorial.show_lesson(PrologueData.GOALS[id])


func _reached(id: String) -> bool:
	var p: Node = main.player
	match id:
		"move":
			return _come() > 540.0
		"jump":
			return p.is_on_floor() and _come() > 860.0
		"double":
			return p.is_on_floor() and _come() > 1300.0
		"dash":
			return p.state == p.State.DASH
		"combo":
			main.tutorial.lesson_progress("%d / %d" % [mini(_hits, PrologueData.COMBO_HITS), PrologueData.COMBO_HITS])
			return _hits >= PrologueData.COMBO_HITS
		"style":
			return GameState.style != _style
		"energy":
			return p.energy >= p.stats.max_energy * 0.8
		"cut":
			return _cut.size() >= PrologueData.CUT_PUPPETS
		"push":
			var gate: Node2D = _gates[_scene]
			if gate._local(_puppets[_scene][0].spot()).x < -70.0:
				return false
			gate.open()
			_puppets[_scene][0].topple()
			return true
		"bolt", "beam":
			return _hits > 0
		"clones":
			return p.skills._live_clones() > 0
		"students":
			_students = _students.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.ai != e.AI.DEAD)
			main.tutorial.lesson_progress("%d / %d" % [STUDENTS - _students.size(), STUDENTS])
			return _students.is_empty()
		"will":
			var held: int = _puppets[_scene].filter(func(q: Puppet) -> bool: return q.stunned > 0.0).size()
			return held >= PrologueData.WILL_PUPPETS and _fresh("haoshoku")
		"spar":
			return _beaten
	return true


## How far up the hill the player is.
func _come() -> float:
	return PrologueData.along(main.player.spot())


## A place at the edge of this scene's court.
func _round(a: float, rim: float) -> Vector3:
	var c := PrologueData.court(_scene)
	if Deep.flat:
		return Vector3(c.x + signf(cos(a) + 0.01) * (c.z - rim - 40.0 * absf(sin(a))), c.w, 0)
	return Vector3(c.x + cos(a) * (c.z - rim), c.w, c.y + sin(a) * (c.z - rim))


func _on_struck(p: Puppet) -> void:
	if _what != "goal" or _goal_done:
		return
	match _arg:
		"combo":
			_hits += 1
		"cut":
			if _fresh("getsuga"):
				_cut[p] = true
		"bolt":
			if _fresh("kamehameha"):
				_hits += 1
		"beam":
			if p.kind == "roof":
				_hits += 1


func _fresh(skill: String) -> bool:
	return float(_used.get(skill, 99.0)) < HIT_WINDOW


## Notices every use of a skill by its cooldown going up.
func _watch_skills(delta: float) -> void:
	for id: String in SkillData.SKILLS:
		var cd := float(main.player.skills.cooldowns.get(id, 0.0))
		_used[id] = float(_used.get(id, 99.0)) + delta
		if cd > float(_cooldowns.get(id, 0.0)):
			_used[id] = 0.0
			_cut.clear()
		_cooldowns[id] = cd


## Practice hurts nobody for long, and there is always enough to try again.
func _help_player(delta: float) -> void:
	main.player.heal(HEAL_PER_SEC * delta)
	if _scene >= 2:
		main.player.add_energy(ENERGY_PER_SEC * delta)


## One of Ren's students. They only have practice weapons, and leave in a
## puff of mist.
func _add_student(a: float, row: int) -> void:
	var e := Enemy.new()
	e.setup("student", 1.0)
	var d: Dictionary = e.data.duplicate()
	d.substitute = false
	d.damage = 4
	d.hp = 34
	e.data = d
	e.set_spot(_round(a, 60.0) + Vector3(0, -260.0 - 120.0 * row, 0))
	e._spawn_t = Enemy.SPAWN_TIME   # they jump down, they don't come out of a rift
	e.court = PrologueData.court(_scene)
	add_child(e)
	_students.append(e)


# ---------------------------------------------------------------------------
# The night after it
# ---------------------------------------------------------------------------

func _start_night() -> void:
	main.hide_for_scene()
	night = Night.new()
	night.finished.connect(func() -> void: finished.emit())
	add_child(night)


# ---------------------------------------------------------------------------
# Speech bubble
# ---------------------------------------------------------------------------

func _draw_bubble() -> void:
	if _bubble_t <= 0.0 or not is_instance_valid(teacher) or main.menu.screen != "" or main.tree.is_open:
		return
	var vp := _canvas.get_viewport_rect().size
	if vp.y > vp.x:
		return
	var font := ThemeDB.fallback_font
	var fs := 19
	var room := minf(430.0, vp.x * 0.42)
	var box := font.get_multiline_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, room, fs)
	var size := Vector2(minf(box.x, room) + 32.0, box.y + 44.0)
	var head: Vector2 = View.screen(teacher.global_position + Vector2(0, -float(teacher.data.size.y) - 26.0), teacher.depth)
	# Stays on the screen, also when he is further ahead, and below the goal card.
	var at := Vector2(clampf(head.x - size.x * 0.5, 16.0, vp.x - size.x - 16.0), maxf(head.y - size.y - 12.0, main.hud.info_bottom() + 84.0))
	var a := clampf(_bubble_t * 3.0, 0.0, 1.0)
	var r := Rect2(at, size)
	_canvas.draw_rect(r, Color(0.05, 0.06, 0.1, 0.88 * a))
	_canvas.draw_rect(Rect2(at, Vector2(size.x, 3)), Color(0.86, 0.8, 0.66, a))
	var tip := clampf(head.x, r.position.x + 20.0, r.end.x - 20.0)
	if head.y > r.end.y:
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(tip - 9, r.end.y), Vector2(tip + 9, r.end.y), Vector2(tip, r.end.y + 11)]), Color(0.05, 0.06, 0.1, 0.88 * a))
	_canvas.draw_string(font, at + Vector2(16, 22), PrologueData.VAEL.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.85, 0.6, a))
	_canvas.draw_multiline_string(font, at + Vector2(16, 30 + font.get_ascent(fs)), _bubble, HORIZONTAL_ALIGNMENT_LEFT, room, fs, -1, Color(0.96, 0.96, 1.0, a))
