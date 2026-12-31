extends Level
## Ein ebener Streifen ohne Eigenheiten: der Prüfstand für Tests, die an einer
## Figur messen und nicht an einer Karte (MapGen.plain).


func lay() -> void:
	edges("meadow", "meadow")
	wide = 6.0
	start()
	walk(22.0)
	for i in count:
		arena(12.0)
		walk(6.0)
	throne(19.0)
	yaw = 0.0
