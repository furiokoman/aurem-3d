extends "res://scripts/world/places/place.gd"
## Zwei Welten am selben Ort: ein Schlag gegen einen der Kristalle
## (objects/shift.gd) dreht die eine in die andere (group.gd, mode "world").

var _dark := false
var _flash := 0.0
var _a := 0.0


func _build() -> void:
	add_to_group("two_worlds")


func turn() -> void:
	_dark = not _dark
	_flash = 1.0
	get_tree().call_group("worlds", "turn", 1 if _dark else 0)


func _process(delta: float) -> void:
	var want := 1.0 if _dark else 0.0
	if _a == want and _flash <= 0.0:
		return
	_a = move_toward(_a, want, delta * 3.0)
	_flash = maxf(0.0, _flash - delta * 2.5)
	var c := Color(0.12, 0.02, 0.3, 0.26 * _a)
	if _flash > 0.0 and not Settings.reduce_flashes:
		c = c.lerp(Color(0.85, 0.7, 1.0, 0.35), _flash)
	View.veil(self, c)
