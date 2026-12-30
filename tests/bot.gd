class_name TestBot
extends RefCounted
## Spielt statt eines Menschen: gleiche Funktionen wie Input.

var move := Vector2.ZERO
var held := {}
var tapped := {}


func press(a: String) -> void:
	tapped[a] = Engine.get_physics_frames()


func is_action_just_pressed(a: String) -> bool:
	return tapped.get(a, -1) == Engine.get_physics_frames()


func is_action_pressed(a: String) -> bool:
	return held.get(a, false)


func get_vector(_l: String, _r: String, _f: String, _b: String) -> Vector2:
	return move.limit_length(1.0)
