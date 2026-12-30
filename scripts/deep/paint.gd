class_name Paint
extends Node2D
## Alles, was in der Welt steht oder fliegt und sich selbst zeichnet. Der
## übernommene Code zeichnet mit denselben draw_-Aufrufen wie im 2D-Spiel;
## hier landen sie als Körper in der 3D-Welt (view/sketch.gd). Gleicher Inhalt
## wie paint_body.gd, das von CharacterBody2D erbt.

## Quer zum Weg, siehe Deep.
var depth := 0.0
var lane := Vector2.RIGHT
## Das Bild in 3D (view/sketch.gd). Tests ohne Bild haben keins.
var sketch: Sketch
var _stale := true
var face := 0                 # Sketch.LANE, CAM, ROLL
## Effekte an einer Figur, siehe Deep.place.
var snaps := false


func _enter_tree() -> void:
	View.add(self)
	var p := get_parent()
	if p and p.has_meta("layer"):
		Deep.place(self, snaps)


func queue_redraw() -> void:
	_stale = true


## Gezeichnet wird nur, wenn View darum bittet; was die Engine von sich aus
## anstößt, geht ins Leere.
func _pen() -> Sketch:
	return sketch if View.drawing == self else View.nowhere


func draw_set_transform(at: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	_pen().xf = Transform2D(rot, sc, 0.0, at)


func draw_set_transform_matrix(m: Transform2D) -> void:
	_pen().xf = m


func draw_circle(at: Vector2, r: float, c: Color, _filled := true, _w := -1.0, _aa := false) -> void:
	_pen().disc(at, r, c)


func draw_line(a: Vector2, b: Vector2, c: Color, w := 1.0, _aa := false) -> void:
	_pen().line(a, b, c, w)


func draw_rect(r: Rect2, c: Color, filled := true, w := -1.0, _aa := false) -> void:
	if filled:
		_pen().rect(r, c)
	else:
		var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		_pen().polyline(q, c, w)


func draw_colored_polygon(pts: PackedVector2Array, c: Color, _uv := PackedVector2Array(), _tex: Texture2D = null) -> void:
	_pen().poly(pts, c)


func draw_polygon(pts: PackedVector2Array, cols: PackedColorArray, _uv := PackedVector2Array(), _tex: Texture2D = null) -> void:
	var c := cols[0]
	if cols.size() > 1:
		c = cols[0].lerp(cols[cols.size() / 2], 0.5)
	_pen().poly(pts, c)


func draw_primitive(pts: PackedVector2Array, cols: PackedColorArray, _uv: PackedVector2Array, _tex: Texture2D = null) -> void:
	draw_polygon(pts, cols)


func draw_polyline(pts: PackedVector2Array, c: Color, w := 1.0, _aa := false) -> void:
	_pen().polyline(pts, c, w)


func draw_arc(at: Vector2, r: float, from: float, to: float, n: int, c: Color, w := 1.0, _aa := false) -> void:
	_pen().arc(at, r, from, to, n, c, w)


func draw_string(_font: Font, at: Vector2, text: String, al := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, c := Color.WHITE, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	_pen().text(at, text, al, width, size, c)


func draw_string_outline(_font: Font, _at: Vector2, _text: String, _al := HORIZONTAL_ALIGNMENT_LEFT, _width := -1.0, _size := 16, _outline := 1, _c := Color.WHITE, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	pass   # Label3D hat seinen eigenen Rand


func draw_multiline_string(font: Font, at: Vector2, text: String, al := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, _lines := -1, c := Color.WHITE, _brk := 3, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	draw_string(font, at, text, al, width, size, c)
