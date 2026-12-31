extends Paint
## The village (data/village_data.gd): people, machines, the way out. main.gd
## adds this node instead of telling the story of a stage; the stage director
## has nothing to do here. The attack button talks to whoever is closest, and
## so does ↑ on the controller stick or the keyboard.

signal talk(who: Dictionary)
signal leave

const Villager := preload("res://scripts/world/villager.gd")
const REACH := 95.0
const GREEN := Color(0.4, 1.0, 0.6)

var main: Node             # set by main.gd
var _kit: VillageLook
var _people: Array = []
var _near := {}
var _t := 0.0
var _wait := 0.0           # after a conversation, so its last press starts none
var _signs := {}           # machine -> what shows how full it is
var _canvas: Control


func _ready() -> void:
	for p: Dictionary in VillageData.PEOPLE:
		if not VillageData.here(p):
			continue
		var v := Villager.new()
		v.def = p
		add_child(v)
		_people.append(v)
	if View.on:
		_kit = View.figure(self, VillageLook.new())
	for id: String in ["mill", "forge", "echo"]:
		var n := Paint.new()
		var at := VillageData.at(id)
		n.position = Vector2(at.x, at.y)
		n.depth = at.z
		n.face = Sketch.CAM
		n.draw.connect(_draw_sign.bind(n, id))
		add_child(n)
		_signs[id] = n
	var layer := CanvasLayer.new()
	layer.layer = 6   # above the HUD, below the touch buttons and menus
	add_child(layer)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_prompt)
	layer.add_child(_canvas)


## Something was built (the look sees it by itself).
func refresh() -> void:
	pass


## "J: Reden" goes away under a menu.
func show_prompt(on: bool) -> void:
	_canvas.visible = on


## A conversation ends.
func resume() -> void:
	_wait = 0.25


func _process(delta: float) -> void:
	if _kit:
		_kit.look(delta)
	_t += delta
	for n: Paint in _signs.values():
		n.redraw()
	_canvas.queue_redraw()


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	_near = closest(main.player.spot())
	if _near.is_empty() or _wait > 0.0:
		return
	if Input.is_action_just_pressed("attack") or (Input.is_action_just_pressed("fly_up") and main.player.is_on_floor()):
		_wait = 0.25
		if _near.has("who"):
			talk.emit(_near.who)
		else:
			leave.emit()


## Who or what stands in reach: {who, at, h, label} or {at, h, label}, {} = nobody.
func closest(from: Vector3) -> Dictionary:
	var best := {}
	var best_d := REACH * 1.3
	for v: Node2D in _people:
		var d: float = (Vector3(v.position.x, v.position.y, v.depth) - from).length()
		if d < best_d:
			best_d = d
			best = {"who": v.def, "at": v.global_position, "z": v.depth, "h": v.height(), "label": v.def.name}
	var gate := VillageData.at("gate")
	if (gate - from).length() < maxf(best_d, 170.0) and best.is_empty():
		best = {"at": Vector2(gate.x, gate.y), "z": gate.z, "h": 190.0, "label": VillageData.GATE_TEXT}
	return best


## How full the machines are, and what is ready.
func _draw_sign(c: Paint, id: String) -> void:
	var v := Economy.state()
	if id != "mill" and not Economy.machine_open(id) or int(v[id]) <= 0:
		return
	match id:
		"mill":
			_draw_fill(c, Vector2(0, -190.0 - v.mill * 16.0), v.mill_store, Economy.room("mill"), EconomyData.EMBER)
		"echo":
			_draw_fill(c, Vector2(0, -150), v.echo_store, Economy.room("echo"), Color(0.75, 0.65, 1.0))
		"forge":
			if v.job != "":
				for i in 3:
					var k := fmod(_t * 0.4 + i / 3.0, 1.0)
					Ink.disc(c, Vector2(sin(k * 5.0 + i) * 8.0, -170 - v.forge * 14.0 - k * 80.0), 7.0 + k * 12.0, Color(0.6, 0.58, 0.62, 0.35 * (1.0 - k)))
				if v.job_left == 0:
					_draw_ready(c, Vector2(0, -130))


## How full a store is.
func _draw_fill(c, at: Vector2, n: int, room: int, col: Color) -> void:
	Ink.rect(c, Rect2(at.x - 22, at.y - 4, 44, 7), Color(0, 0, 0, 0.55))
	Ink.rect(c, Rect2(at.x - 21, at.y - 3, 42.0 * clampf(float(n) / maxf(1.0, room), 0.0, 1.0), 5), col)
	if n > 0:
		_draw_ready(c, at + Vector2(0, -20))


func _draw_ready(c, at: Vector2) -> void:
	var p := at + Vector2(0, sin(_t * 4.0) * 3.0)
	Ink.poly(c, PackedVector2Array([p + Vector2(0, -9), p + Vector2(7, 0), p + Vector2(0, 9), p + Vector2(-7, 0)]), Color(GREEN, 0.9))


# ---------------------------------------------------------------------------
# "J: Reden"
# ---------------------------------------------------------------------------

func _draw_prompt() -> void:
	if _near.is_empty() or main.menu.screen != "" or main.tree.is_open:
		return
	var font := ThemeDB.fallback_font
	var key := SkillData.key_label("attack")
	var text: String = Lang.t(_near.label) if not _near.has("who") else Lang.t("Mit %s reden") % _near.label
	var at: Vector2 = View.screen(_near.at + Vector2(0, -float(_near.h) - 24.0), _near.get("z", 0.0))
	var kw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16.0
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var vp := _canvas.get_viewport_rect().size
	var w := kw + tw + 26.0
	var r := Rect2(clampf(at.x - w * 0.5, 10.0, vp.x - w - 10.0), maxf(at.y - 34.0, 70.0), w, 34)
	_canvas.draw_rect(r, Color(0.05, 0.05, 0.1, 0.82))
	_canvas.draw_rect(Rect2(r.position + Vector2(6, 5), Vector2(kw, 24)), Color(GREEN, 0.25))
	_canvas.draw_rect(Rect2(r.position + Vector2(6, 5), Vector2(kw, 24)), Color(GREEN, 0.9), false, 2.0)
	_canvas.draw_string(font, r.position + Vector2(14, 23), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	_canvas.draw_string(font, r.position + Vector2(kw + 14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.95, 0.85))
