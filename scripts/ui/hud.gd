class_name Hud
extends CanvasLayer
## Anzeige: Leben, Haltung, Welle, Zielmarke, Gegnerleben, Hinweise, Pause.

signal resume

const INK := Color(0.05, 0.04, 0.09, 0.82)
const GOLD := Color(0.92, 0.74, 0.38)

var player: Player
var paint: Control
var _title: Label
var _sub: Label
var _keys: Label
var _count: Label
var _pause: Control
var _pause_keys: GridContainer
var _version: Label
var _resume: Button
var _update: Button
var _title_t := 0.0
var _hp_shown := 1.0
var _keys_t := 14.0
var _hold := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	paint = Control.new()
	paint.set_anchors_preset(Control.PRESET_FULL_RECT)
	paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paint.draw.connect(_draw_bars)
	add_child(paint)
	_title = _label(44, GOLD)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title.offset_top = 56
	_sub = _label(20, Color(0.93, 0.92, 1.0))
	_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_sub.offset_top = 114
	_count = _label(20, Color(0.93, 0.92, 1.0))
	_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_count.offset_top = 26
	_count.offset_right = -30
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys = _label(17, Color(0.86, 0.86, 0.96))
	_keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_keys.offset_top = -44
	_keys.offset_bottom = -20
	for l: Label in [_title, _sub, _keys]:
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	GameInput.device_changed.connect(_texts)

	_pause = ColorRect.new()
	_pause.color = Color(0.02, 0.02, 0.06, 0.78)
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.hide()
	add_child(_pause)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 18)
	_pause.add_child(box)
	var head := _style(Label.new(), 46, GOLD)
	head.text = "Pause"
	box.add_child(head)
	_pause_keys = GridContainer.new()
	_pause_keys.columns = 2
	_pause_keys.add_theme_constant_override("h_separation", 42)
	_pause_keys.add_theme_constant_override("v_separation", 9)
	box.add_child(_pause_keys)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_resume = _button("Weiter", resume.emit)
	_update = _button("Update: jetzt neu starten", Updater.apply)
	for b: Button in [_resume, _update, _button("Beenden", get_tree().quit)]:
		row.add_child(b)
	_version = _style(Label.new(), 16, Color(0.7, 0.7, 0.82))
	box.add_child(_version)
	_texts()


func _style(l: Label, size: int, color: Color) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.07))
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(what: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = what
	b.add_theme_font_size_override("font_size", 21)
	b.custom_minimum_size = Vector2(150, 46)
	b.pressed.connect(action)
	return b


func _label(size: int, color: Color) -> Label:
	var l := _style(Label.new(), size, color)
	add_child(l)
	return l


const KEYS := [["WASD", "Laufen"], ["Maus", "Kamera"], ["Leertaste", "Springen, in der Luft noch einmal"], ["Shift", "Dash, macht kurz unverwundbar"],
	["Linksklick / J", "Schwertkombo"], ["Rechtsklick / E", "Blocken, im letzten Moment: Parade"], ["Q / Mittelklick", "Gegner anvisieren"], ["R", "Neu starten"], ["Esc", "Weiter"]]
const PAD := [["Linker Stick", "Laufen"], ["Rechter Stick", "Kamera"], ["A", "Springen, in der Luft noch einmal"], ["B", "Dash, macht kurz unverwundbar"],
	["X", "Schwertkombo"], ["LT", "Blocken, im letzten Moment: Parade"], ["R3", "Gegner anvisieren"], ["View", "Neu starten"], ["Menu", "Weiter"]]


func _texts() -> void:
	if GameInput.pad:
		_keys.text = "Linker Stick laufen   ·   A springen   ·   B Dash   ·   X Kombo   ·   LT blocken   ·   R3 anvisieren"
	else:
		_keys.text = "WASD laufen   ·   Leertaste springen   ·   Shift Dash   ·   Linksklick Kombo   ·   Rechtsklick blocken   ·   Q anvisieren"
	for c in _pause_keys.get_children():
		c.queue_free()
	for row: Array in (PAD if GameInput.pad else KEYS):
		for i in 2:
			var l := _style(Label.new(), 21, GOLD if i == 0 else Color(0.93, 0.92, 1.0))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT
			l.text = row[i]
			_pause_keys.add_child(l)


func title(big: String, small := "", hold := false) -> void:
	_title.text = big
	_sub.text = small
	_title_t = 2.8
	_hold = hold


func count(text: String) -> void:
	_count.text = text


func pause(on: bool) -> void:
	_pause.visible = on
	if on:
		_resume.grab_focus()


func _process(delta: float) -> void:
	if _pause.visible:
		_version.text = Updater.text()
		_update.visible = Updater.ready_to_apply()
		if Updater.pc and Updater.pc.state == SelfUpdate.State.MANUAL:
			_update.text = "Update herunterladen"
	if player == null:
		return
	if not get_tree().paused:
		if not _hold:
			_title_t -= delta
		_keys_t -= delta
	_title.modulate.a = clampf(_title_t / 0.6, 0.0, 1.0)
	_sub.modulate.a = _title.modulate.a
	_keys.modulate.a = clampf(_keys_t, 0.0, 1.0)
	_hp_shown = move_toward(_hp_shown, player.hp / PlayerData.STATS.max_hp, delta * 0.45)
	paint.queue_redraw()


func _bar(at: Vector2, size: Vector2, k: float, color: Color, ghost := -1.0) -> void:
	var slant := size.y * 0.55
	paint.draw_colored_polygon(_para(at - Vector2(4, 4), size + Vector2(8, 8), slant), INK)
	if ghost > k:
		paint.draw_colored_polygon(_para(at, Vector2(size.x * ghost, size.y), slant), Color(1, 0.9, 0.8, 0.75))
	if k > 0.004:
		paint.draw_colored_polygon(_para(at, Vector2(size.x * k, size.y), slant), color)
		paint.draw_colored_polygon(_para(at + Vector2(slant * 0.65, 0), Vector2(size.x * k, size.y * 0.32), slant * 0.32), color.lightened(0.35))


func _para(at: Vector2, size: Vector2, slant: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(slant, 0), at + Vector2(size.x + slant, 0), at + Vector2(size.x, size.y), at + Vector2(0, size.y)])


func _draw_bars() -> void:
	if player == null:
		return
	var font := ThemeDB.fallback_font
	_bar(Vector2(34, 30), Vector2(330, 22), player.hp / PlayerData.STATS.max_hp, Color(0.86, 0.22, 0.25), _hp_shown)
	paint.draw_string_outline(font, Vector2(52, 47), "%d" % ceili(player.hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, 0.8))
	paint.draw_string(font, Vector2(52, 47), "%d" % ceili(player.hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	var p := player.posture / PlayerData.GUARD.posture
	_bar(Vector2(28, 64), Vector2(210, 9), p, Color(0.95, 0.35, 0.3) if player.broken > 0.0 else Color(0.5, 0.78, 1.0))
	paint.draw_string_outline(font, Vector2(252, 75), "Haltung", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.7))
	paint.draw_string(font, Vector2(252, 75), "Haltung", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.88, 1.0))

	var cam := paint.get_viewport().get_camera_3d()
	if cam == null:
		return
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		var head := e.global_position + Vector3(0, 1.95, 0)
		if cam.is_position_behind(head):
			continue
		var at := cam.unproject_position(head)
		if e.hp < e.data.hp or e == player.lock_target:
			paint.draw_rect(Rect2(at + Vector2(-29, -4), Vector2(58, 8)), INK)
			paint.draw_rect(Rect2(at + Vector2(-27, -2), Vector2(54.0 * e.hp / e.data.hp, 4)), Color(1.0, 0.36, 0.3))
		if e.ai == Enemy.AI.WINDUP:
			var k: float = e.time / e.data.windup
			paint.draw_string_outline(font, at + Vector2(-5, -14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 + 12 * k), 8, Color(0, 0, 0, 0.9))
			paint.draw_string(font, at + Vector2(-5, -14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 + 12 * k), Color(1.0, 0.85 - 0.5 * k, 0.25))
	var foe := player.lock_target
	if foe and is_instance_valid(foe) and not cam.is_position_behind(foe.center()):
		var c := cam.unproject_position(foe.center() + Vector3(0, 0.15, 0))
		var r := 13.0 + sin(Time.get_ticks_msec() * 0.006) * 1.5
		for i in 4:
			var d := Vector2.from_angle(i * PI * 0.5 + PI * 0.25)
			var t := d.orthogonal()
			paint.draw_colored_polygon(PackedVector2Array([c + d * r, c + d * (r + 10) + t * 5, c + d * (r + 10) - t * 5]), GOLD)
