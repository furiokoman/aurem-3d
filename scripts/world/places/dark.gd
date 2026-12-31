extends "res://scripts/world/places/place.gd"
## Ein dunkler Ort (r in m): nur um den Spieler, um Lampen und Feuer ist es
## hell (view/world_look.gd `night`).

var _k := 0.0


func _exit_tree() -> void:

	if View.on:
		View.place.night = 0.0


func _process(_delta: float) -> void:
	if not View.on or not is_instance_valid(View.player):
		return
	var r := float(place.r) * 50.0
	var d := _off(View.player)
	var most := float(place.get("deep", 1.0))
	View.place.night = maxf(View.place.night if _k == 0.0 else 0.0, most * (1.0 - smoothstep(r * 0.8, r, d)))
	_k = View.place.night
