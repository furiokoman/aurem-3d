extends Paint
## Dash afterimage ("Rissschritt shadow"): a fading silhouette of the player.

var lifetime := 0.25
var facing := 1.0
var color := Color(0.45, 0.8, 1.0)
var _t := 0.0


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	_t += delta
	if _t >= lifetime:
		queue_free()
	if GameFeel.on_screen(global_position):
		redraw()


## In 3D: ein Standbild der Figur, die hier gerade war.
var _mat: ShaderMaterial


func look(_delta: float) -> void:
	if _mat == null:
		var best: Node2D = View.player
		for p in get_tree().get_nodes_in_group("targets"):
			if "rig" in p and p.rig and p.global_position.distance_squared_to(global_position) < best.global_position.distance_squared_to(global_position):
				best = p
		if best == null or best.rig == null:
			return
		var s: MeshInstance3D = best.rig.copy(color, color.v >= 0.4, best.rig.j.get("halo"))
		_mat = s.material_override
		s.basis = (sketch as Node3D).global_basis.inverse() * best.rig.global_basis
		sketch.add_child(s)
	_mat.set_shader_parameter("color", Color(color, (1.0 - _t / lifetime) * (0.35 if color.v >= 0.4 else 0.6)))


func _draw() -> void:
	if _mat:
		return
	var a := (1.0 - _t / lifetime) * 0.5
	var c := Color(color, a)
	Ink.poly(self, PackedVector2Array([
		Vector2(-13, -64), Vector2(13, -64), Vector2(16, -26), Vector2(-16, -26),
	]), c)
	Ink.line(self, Vector2(-5, -30), Vector2(-8, 0), c, 8.0)
	Ink.line(self, Vector2(5, -30), Vector2(8, 0), c, 8.0)
	Ink.disc(self, Vector2(0, -76), 12.0, c)
