extends "res://scripts/world/places/place.gd"
## The tower of the masters from outside, behind the door that leads in.


func _build() -> void:
	_layer(-3, _paint)


func _paint(b: MeshBrush) -> void:
	var m := x0 + 420.0
	var n := mini(int(place.floors), 7)
	var wood := Color(0.36, 0.23, 0.19)
	var roof := Color(0.22, 0.27, 0.38)
	var gold := Color(0.85, 0.65, 0.35)
	var w := 640.0
	var top := y
	var z := -Deep.HALF - 60.0 - w * 0.5
	for i in n:
		var h := 190.0
		var k := w * 0.5
		b.block(Rect2(m - k, top - h, w, h), z - k, z + k, wood.lightened(0.1), wood)
		for s: float in [-1.0, 1.0]:
			for q: float in [-1.0, 1.0]:
				b.pole(Vector3(m + s * k, top, z + q * k), Vector3(m + s * k, top - h, z + q * k), 12.0, Color(0.6, 0.22, 0.17))
		# Fenster vorn und an der Seite, von der man kommt.
		var u := -k + 46.0
		while u < k - 40.0:
			var lit := Color(1.0, 0.86, 0.58)
			b.block(Rect2(m + u - 22, top - 134, 44, 84), z + k - 2.0, z + k + 5.0, lit, lit.darkened(0.08))
			b.block(Rect2(m + u - 2, top - 134, 4, 84), z + k + 4.0, z + k + 8.0, wood.darkened(0.4))
			b.block(Rect2(m - k - 5.0, top - 134, 7, 84), z + u - 22.0, z + u + 22.0, lit, lit.darkened(0.08))
			b.block(Rect2(m - k - 8.0, top - 134, 5, 84), z + u - 2.0, z + u + 2.0, wood.darkened(0.4))
			u += 78.0
		top -= h
		for q in 4:
			var r := k + 84.0 - q * 30.0
			b.block(Rect2(m - r, top + 4.0 - q * 16.0, r * 2.0, 16.0), z - r, z + r, roof.lightened(0.05), roof.darkened(0.05 * q))
		var rim := k + 86.0
		b.block(Rect2(m - rim, top + 18.0, rim * 2.0, 6.0), z - rim, z + rim, gold)
		for s: float in [-1.0, 1.0]:
			b.ball(Vector3(m + s * rim, top + 40.0, z + rim), Vector3(10, 14, 10), Color(1.0, 0.7, 0.35))
			b.glow_at(Vector3(m + s * rim, top + 40.0, z + rim), 60, Color(1.0, 0.6, 0.25, 0.4))
		top -= 46.0
		w *= 0.86
	b.pole(Vector3(m, top + 6.0, z), Vector3(m, top - 130.0, z), 5.0, gold)
	for i in 4:
		b.ball(Vector3(m, top - 40 - i * 22, z), Vector3(14 - i * 2, 8, 14 - i * 2), Color(0.95, 0.78, 0.42))
