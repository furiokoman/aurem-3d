extends Paint
## Was in der Luft liegt, je Region: Glut (Ascheheim), Niesel (Nebelhafen),
## Staub (Sonnenfeste), Blätter (Waldtempel), Funken der Leere (Himmelsriss).
## Ein fester Satz Teilchen in einem Kasten um die Figur; was hinausfliegt,
## kommt auf der anderen Seite wieder herein.

const COUNT := 90
## Kasten um den Blickpunkt, in px.
const ROOM := Vector3(1500, 620, 1100)

var style := "roofs"
var _p: Array[Vector4] = []   # x, y, z in der Welt, dazu die Phase
var _t := 0.0


func _ready() -> void:
	for i in COUNT:
		_p.append(Vector4(randf() * ROOM.x, randf() * ROOM.y, randf() * ROOM.z, randf() * TAU))


func _process(delta: float) -> void:
	visible = View.on and not GameFeel.light
	if not visible:
		return
	_t += delta
	var drift := _drift()
	for i in _p.size():
		var v := _p[i]
		v.x += (drift.x + sin(_t * 0.8 + v.w) * 26.0) * delta
		v.y += drift.y * delta * (0.7 + 0.6 * fmod(v.w, 1.0))
		v.z += (drift.z + cos(_t * 0.6 + v.w * 1.7) * 26.0) * delta
		_p[i] = v
	redraw()


func _drift() -> Vector3:
	match style:
		"masts":
			return Vector3(-120, 760, 40)
		"towers":
			return Vector3(150, 6, 20)
		"pines":
			return Vector3(46, 52, 20)
		"ruins":
			return Vector3(0, -36, 0)
	return Vector3(12, -50, 0)


func _draw() -> void:
	var cam: Camera3D = View.cam.cam
	var eye := cam.global_position / Sketch.S
	var mid := View.cam._focus / Sketch.S
	mid = Vector3(mid.x, -mid.y - 90.0, mid.z)
	for v in _p:
		var at := Vector3(
			mid.x + fposmod(v.x - mid.x, ROOM.x) - ROOM.x * 0.5,
			mid.y + fposmod(v.y - mid.y, ROOM.y) - ROOM.y * 0.5,
			mid.z + fposmod(v.z - mid.z, ROOM.z) - ROOM.z * 0.5)
		var far := Vector3(at.x - eye.x, -at.y - eye.y, at.z - eye.z).length()
		if far < 150.0:
			continue
		var a := clampf((far - 150.0) / 150.0, 0.0, 1.0)
		var tw := 0.5 + 0.5 * sin(_t * 3.0 + v.w * 5.0)
		match style:
			"masts":
				_dot(at, Vector3(-1.6, 11, 0.5), 0.35, Color(0.7, 0.8, 0.9, 0.3 * a))
			"towers":
				_dot(at, Vector3(1.6, 0, 0), 0.8, Color(1.0, 0.85, 0.55, 0.45 * tw * a))
			"pines":
				_dot(at, Vector3(cos(_t * 2.0 + v.w), 0.5, sin(_t * 1.7 + v.w)) * 2.6, 1.0, Color(0.45, 0.7, 0.35, 0.75 * a))
			"ruins":
				_dot(at, Vector3(0, 1.4 + tw, 0), 1.0, Color(0.7, 0.45, 1.0, (0.25 + 0.4 * tw) * a))
			_:
				_dot(at, Vector3(0, 1.3, 0), 0.8, Color(1.0, 0.55 + 0.3 * tw, 0.2, (0.3 + 0.5 * tw) * a))


## Ein kurzer Strich frei im Raum.
func _dot(at: Vector3, half: Vector3, r: float, c: Color) -> void:
	if View.drawing != self:
		return
	var q := Vector3(at.x, -at.y, at.z) * Sketch.S
	var h := Vector3(half.x, -half.y, half.z) * Sketch.S
	sketch._rod(4 + Sketch.ROD, q - h, q + h, r * Sketch.S, c)
