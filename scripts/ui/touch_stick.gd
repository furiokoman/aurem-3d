extends Control
## Der Daumen links: ein Stick, der dort erscheint, wo man hinfasst. Er drückt
## dieselben vier Aktionen wie WASD, je weiter ausgelenkt, desto stärker.

const ACTIONS := ["move_left", "move_right", "move_forward", "move_back"]
const REACH := 58.0

var rest := Vector2.ZERO        # wo er ohne Daumen zu sehen ist
var size_mult := 1.0
var finger := -1
var _from := Vector2.ZERO
var _tilt := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func grab(index: int, at: Vector2) -> void:
	finger = index
	_from = at
	drag(at)


func drag(at: Vector2) -> void:
	var reach := REACH * size_mult
	var off := at - _from
	# Der Stick zieht mit, wenn der Daumen weiter rutscht.
	if off.length() > reach:
		_from = at - off.limit_length(reach)
		off = at - _from
	_tilt = off / reach
	for i in 4:
		var axis := _tilt.x if i < 2 else _tilt.y
		var push := maxf(0.0, -axis if i % 2 == 0 else axis)
		if push > 0.05:
			Input.action_press(ACTIONS[i], push)
		else:
			Input.action_release(ACTIONS[i])
	queue_redraw()


func release() -> void:
	if finger == -1:
		return
	finger = -1
	_tilt = Vector2.ZERO
	for a: String in ACTIONS:
		Input.action_release(a)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		release()


func _draw() -> void:
	var held := finger != -1
	var at := _from if held else rest
	var r := REACH * size_mult
	draw_circle(at, r * 1.25, Color(1, 1, 1, 0.10 if held else 0.06))
	draw_arc(at, r * 1.25, 0.0, TAU, 48, Color(1, 1, 1, 0.5 if held else 0.3), 3.0)
	draw_circle(at + _tilt * r, r * 0.5, Color(1, 1, 1, 0.45 if held else 0.22))
