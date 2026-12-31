class_name Wild
extends Level
const SECTIONS := {"a": 1, "b": 2, "c": 3}
var kind := ""
func lay() -> void:
	start()
	for i in count:
		walk(20.0, 20.0, 1.0)
		arena(11.0)
	walk(20.0)
	throne()
