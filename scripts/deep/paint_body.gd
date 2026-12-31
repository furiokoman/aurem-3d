class_name PaintBody
extends Node2D
## Wie Paint, für Figuren mit Physik (Spieler, Gegner). Zeichnen wie in
## paint.gd, dazu ein Körper im Raum (deep/solid.gd), der an Boden und Wände
## stößt.

## px je Sekunde: x in der Bahn (`lane`), y nach unten.
var velocity := Vector2.ZERO
## So groß ist der Körper (px).
var girth := Vector2(32, 84)
var on_floor := false
var wedged := 0
var on_wall := false
var on_ceiling := false
var _hull: CharacterBody3D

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


func _exit_tree() -> void:
	if is_instance_valid(_hull):
		_hull.queue_free()
	_hull = null


func hull() -> CharacterBody3D:
	if not is_instance_valid(_hull):
		_hull = Solid.figure(girth.x, girth.y)
		View.add_child(_hull)
	return _hull


## Der Körper hat eine andere Größe bekommen (`girth`).
func reshape() -> void:
	if is_instance_valid(_hull):
		_hull.queue_free()
	_hull = null


func is_on_floor() -> bool:
	return on_floor


func is_on_wall() -> bool:
	return on_wall


func is_on_ceiling() -> bool:
	return on_ceiling


## Der Ort im Raum (px): x, y nach unten, Tiefe.
func spot() -> Vector3:
	return Vector3(global_position.x, global_position.y, depth)


## An einen Ort im Raum setzen (px).
func set_spot(at: Vector3) -> void:
	global_position = Vector2(at.x, at.y)
	depth = 0.0 if Deep.flat else at.z


func redraw() -> void:
	_stale = true


## Gezeichnet wird nur, wenn View darum bittet; was die Engine von sich aus
## anstößt, geht ins Leere.
func _pen() -> Sketch:
	return sketch if View.drawing == self else View.nowhere


func pen_set_transform(at: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	_pen().xf = Transform2D(rot, sc, 0.0, at)


func pen_set_transform_matrix(m: Transform2D) -> void:
	_pen().xf = m


func pen_circle(at: Vector2, r: float, c: Color, _filled := true, _w := -1.0, _aa := false) -> void:
	_pen().disc(at, r, c)


func pen_ring(at: Vector2, r: float, c: Color, w := 3.0) -> void:
	_pen().ring(at, r, c, w)


func pen_globe(at: Vector2, r: float, c: Color) -> void:
	_pen().globe(at, r, c)


func pen_flat(at: Vector2, r: float, c: Color) -> void:
	_pen().disc_flat(at, r, c)


func pen_line(a: Vector2, b: Vector2, c: Color, w := 1.0, _aa := false) -> void:
	_pen().line(a, b, c, w)


func pen_rect(r: Rect2, c: Color, filled := true, w := -1.0, _aa := false) -> void:
	if filled:
		_pen().rect(r, c)
	else:
		var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		_pen().polyline(q, c, w)


func pen_colored_polygon(pts: PackedVector2Array, c: Color, _uv := PackedVector2Array(), _tex: Texture2D = null) -> void:
	_pen().poly(pts, c)


func pen_polygon(pts: PackedVector2Array, cols: PackedColorArray, _uv := PackedVector2Array(), _tex: Texture2D = null) -> void:
	var c := cols[0]
	if cols.size() > 1:
		c = cols[0].lerp(cols[cols.size() / 2], 0.5)
	_pen().poly(pts, c)


func pen_primitive(pts: PackedVector2Array, cols: PackedColorArray, _uv: PackedVector2Array, _tex: Texture2D = null) -> void:
	pen_polygon(pts, cols)


func pen_polyline(pts: PackedVector2Array, c: Color, w := 1.0, _aa := false) -> void:
	_pen().polyline(pts, c, w)


func pen_arc(at: Vector2, r: float, from: float, to: float, n: int, c: Color, w := 1.0, _aa := false) -> void:
	_pen().arc(at, r, from, to, n, c, w)


func pen_string(_font: Font, at: Vector2, text: String, al := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, c := Color.WHITE, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	_pen().text(at, text, al, width, size, c)


func pen_string_outline(_font: Font, _at: Vector2, _text: String, _al := HORIZONTAL_ALIGNMENT_LEFT, _width := -1.0, _size := 16, _outline := 1, _c := Color.WHITE, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	pass   # Label3D hat seinen eigenen Rand


func pen_multiline_string(font: Font, at: Vector2, text: String, al := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, _lines := -1, c := Color.WHITE, _brk := 3, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	pen_string(font, at, text, al, width, size, c)


func pen_texture_rect(tex: Texture2D, r: Rect2, _tile := false, c := Color.WHITE, _flip := false) -> void:
	_pen().picture(tex, r, c)


# Dieselben Aufrufe von außen (Ink und andere Helfer kennen nur draw_...).

func draw_set_transform(at: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	pen_set_transform(at, rot, sc)


func draw_set_transform_matrix(m: Transform2D) -> void:
	pen_set_transform_matrix(m)


func draw_circle(at: Vector2, r: float, c: Color, _filled := true, _w := -1.0, _aa := false) -> void:
	pen_circle(at, r, c, _filled, _w, _aa)


func draw_line(a: Vector2, b: Vector2, c: Color, w := 1.0, _aa := false) -> void:
	pen_line(a, b, c, w, _aa)


func draw_rect(r: Rect2, c: Color, filled := true, w := -1.0, _aa := false) -> void:
	pen_rect(r, c, filled, w, _aa)


func draw_colored_polygon(pts: PackedVector2Array, c: Color, _uv := PackedVector2Array(), _tex: Texture2D = null) -> void:
	pen_colored_polygon(pts, c, _uv, _tex)


func draw_polygon(pts: PackedVector2Array, cols: PackedColorArray, _uv := PackedVector2Array(), _tex: Texture2D = null) -> void:
	pen_polygon(pts, cols, _uv, _tex)


func draw_primitive(pts: PackedVector2Array, cols: PackedColorArray, _uv: PackedVector2Array, _tex: Texture2D = null) -> void:
	pen_primitive(pts, cols, _uv, _tex)


func draw_polyline(pts: PackedVector2Array, c: Color, w := 1.0, _aa := false) -> void:
	pen_polyline(pts, c, w, _aa)


func draw_arc(at: Vector2, r: float, from: float, to: float, n: int, c: Color, w := 1.0, _aa := false) -> void:
	pen_arc(at, r, from, to, n, c, w, _aa)


func draw_string(_font: Font, at: Vector2, text: String, al := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, c := Color.WHITE, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	pen_string(_font, at, text, al, width, size, c, _just, _dir, _ori, _over)


func draw_string_outline(_font: Font, _at: Vector2, _text: String, _al := HORIZONTAL_ALIGNMENT_LEFT, _width := -1.0, _size := 16, _outline := 1, _c := Color.WHITE, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	pen_string_outline(_font, _at, _text, _al, _width, _size, _outline, _c, _just, _dir, _ori, _over)


func draw_multiline_string(font: Font, at: Vector2, text: String, al := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, _lines := -1, c := Color.WHITE, _brk := 3, _just := 3, _dir := TextServer.DIRECTION_AUTO, _ori := TextServer.ORIENTATION_HORIZONTAL, _over := 0.0) -> void:
	pen_multiline_string(font, at, text, al, width, size, _lines, c, _brk, _just, _dir, _ori, _over)


func draw_texture_rect(tex: Texture2D, r: Rect2, _tile: bool, c := Color.WHITE, _flip := false) -> void:
	pen_texture_rect(tex, r, _tile, c, _flip)
