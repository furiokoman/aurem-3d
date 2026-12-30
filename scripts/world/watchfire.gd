extends Paint
## Wachfeuer: one of the five fires that carry the new seal (story act IV,
## docs/STORY.md). Stands in the boss arena. In act IV it is cold until the
## boss falls (main calls light() through the "watchfire" group); in the
## endless epilogue it burns from the start. Decoration only.

var lit := false
## Who keeps this fire (shown as a small sign).
var keeper := ""

var _t := 0.0
var _glow := 0.0


func _ready() -> void:
	add_to_group("watchfire")
	z_index = -1
	_glow = 1.0 if lit else 0.0


func light() -> void:
	if lit:
		return
	lit = true
	GameFeel.hit_spark(global_position + Vector2(0, -150), 1.0, Color(1.0, 0.8, 0.4), 2.5)
	GameFeel.text_popup(global_position + Vector2(0, -230), "Wachfeuer entzündet", Color(1.0, 0.85, 0.5))


func _process(delta: float) -> void:
	_t += delta
	_glow = move_toward(_glow, 1.0 if lit else 0.0, delta * 1.5)
	# Flames only move while lit; the cold brazier never needs a redraw.
	if _glow > 0.0 and _glow < 1.0 or lit:
		redraw()


func _draw() -> void:
	var stone := Color(0.3, 0.27, 0.33)
	var dark := Color(0.16, 0.14, 0.2)
	if View.drawing == self:
		_draw_deep(stone, dark)
		return
	# Stone pillar with a bowl
	pen_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(34, 0), Vector2(20, -22), Vector2(-20, -22)]), dark)
	pen_rect(Rect2(-14, -118, 28, 96), stone)
	pen_rect(Rect2(-14, -118, 8, 96), stone.lightened(0.12))
	pen_colored_polygon(PackedVector2Array([Vector2(-44, -146), Vector2(44, -146), Vector2(26, -116), Vector2(-26, -116)]), dark)
	pen_rect(Rect2(-46, -152, 92, 8), stone.lightened(0.2))
	# Five marks, one per path
	var marks := [Color(0.9, 0.3, 0.4), Color(0.4, 0.7, 1.0), Color(1.0, 0.8, 0.3), Color(0.4, 0.9, 0.5), Color(0.68, 0.5, 0.98)]
	for i in 5:
		pen_rect(Rect2(-5, -110 + i * 18, 10, 10), Color(marks[i], 0.25 + 0.75 * _glow))
	if keeper != "":
		var sign_text := Lang.t(keeper)
		var w := ThemeDB.fallback_font.get_string_size(sign_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		pen_string(ThemeDB.fallback_font, Vector2(-w * 0.5, 16), sign_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.85, 0.75, 0.7))
	if _glow <= 0.0:
		# Cold ash
		pen_rect(Rect2(-22, -156, 44, 5), Color(0.1, 0.09, 0.12))
		return
	var g := _glow
	var base := Vector2(0, -152)
	pen_circle(base + Vector2(0, -30), 120.0, Color(1.0, 0.7, 0.3, 0.07 * g))
	pen_circle(base + Vector2(0, -30), 70.0, Color(1.0, 0.75, 0.35, 0.1 * g))
	for i in 5:
		var x := (i - 2) * 13.0
		var h := (46.0 + 26.0 * sin(_t * 7.0 + i * 1.9) + (22.0 if i == 2 else 0.0)) * g
		var tip := base + Vector2(x * 0.5 + sin(_t * 5.0 + i) * 6.0, -h)
		pen_colored_polygon(PackedVector2Array([base + Vector2(x - 11, 0), base + Vector2(x + 11, 0), tip]), Color(1.0, 0.55, 0.15, 0.85 * g))
		pen_colored_polygon(PackedVector2Array([base + Vector2(x - 5, 0), base + Vector2(x + 5, 0), base + Vector2(x * 0.5, -h * 0.55)]), Color(1.0, 0.92, 0.6, 0.9 * g))
	for i in 4:
		var k := fmod(_t * 0.6 + i * 0.25, 1.0)
		pen_circle(base + Vector2(sin(_t * 2.0 + i * 2.1) * 18.0, -40.0 - k * 110.0), 2.0, Color(1.0, 0.8, 0.4, (1.0 - k) * g))


## In 3D steht es am Rand des Kampfplatzes.
func _draw_deep(stone: Color, dark: Color) -> void:
	var b := MeshBrush.new()
	var o := Vector3.ZERO
	stone = stone.lightened(0.15)
	b.lathe(o, [[20, -24], [36, -8], [38, 0]], dark.lightened(0.15))
	b.lathe(o, [[15, -118], [13, -70], [17, -22]], stone)
	b.lathe(o, [[46, -152], [48, -146], [28, -118], [14, -112]], stone.lightened(0.1), dark)
	var marks := [Color(0.9, 0.3, 0.4), Color(0.4, 0.7, 1.0), Color(1.0, 0.8, 0.3), Color(0.4, 0.9, 0.5), Color(0.68, 0.5, 0.98)]
	for i in 5:
		for s: float in [-1.0, 1.0]:
			b.ball(Vector3(s * 14.0, -105 + i * 18, 0), Vector3(4, 6, 6), (marks[i] as Color).darkened(0.7 * (1.0 - _glow)))
	if _glow <= 0.0:
		b.lathe(o, [[6, -156], [40, -151]], Color(0.12, 0.1, 0.14))
	else:
		b.glow_at(Vector3(0, -190, 0), 260.0 * _glow, Color(1.0, 0.7, 0.3, 0.7 * _glow))
		for i in 9:
			var a := i * 2.4
			var q := 9.0 * sqrt(i)
			var h := (64.0 + 22.0 * sin(_t * 7.0 + i * 1.9) - q * 1.1) * _glow
			b.flame(Vector3(cos(a) * q, -152, sin(a) * q), 13.0, h, Color(1.0, 0.55, 0.15, 0.85), sin(_t * 5.0 + i) * 6.0, 1.0)
			if i < 5:
				b.flame(Vector3(cos(a) * q * 0.6, -152, sin(a) * q * 0.6), 7.0, h * 0.55, Color(1.0, 0.92, 0.6, 0.9), 0.0, 1.0)
		for i in 6:
			var k := fmod(_t * 0.6 + i * 0.167, 1.0)
			b.ball(Vector3(sin(_t * 2.0 + i * 2.1) * 22.0, -192.0 - k * 130.0, cos(_t * 1.7 + i) * 22.0), Vector3.ONE * 2.4 * (1.0 - k), Color(1.0, 0.8, 0.4))
	b.commit(self)
	if keeper != "":
		pen_string(ThemeDB.fallback_font, Vector2(-60, 16), Lang.t(keeper), HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(0.9, 0.85, 0.75, 0.8))
