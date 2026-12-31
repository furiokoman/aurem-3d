class_name Photos
## Foto-Oberflächen fürs Gelände (assets/photos, umgerechnet von
## tools/photos.py): zwei Stapel auf der Grafikkarte, Farbe und Neigung.

enum { FOREST, MOSS, ROCK, SANDSTONE, MEADOW, SNOW, BARK, FLOOR, BOARDS }
const NAMES := ["forest", "moss", "rock", "sandstone", "meadow", "snow", "bark", "floor", "boards"]

static var colour: Texture2DArray
static var tilt: Texture2DArray
static var _raw: Array[Image] = []
static var _task := -1


## Lädt im Hintergrund, damit der Titel nicht warten muss.
static func start(size := 512 if OS.has_feature("web") else 1024) -> void:
	if colour or _task >= 0:
		return
	_raw.resize(NAMES.size() * 2)
	_task = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var im: Image = (load("res://assets/photos/%s%s.webp" % [NAMES[i / 2], "_n" if i % 2 else ""]) as Image).duplicate()
		if im.get_width() != size:
			im.resize(size, size, Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps()
		_raw[i] = im, _raw.size())


static func ready() -> void:
	if colour:
		return
	start()
	WorkerThreadPool.wait_for_group_task_completion(_task)
	var a: Array[Image] = []
	var b: Array[Image] = []
	for i in NAMES.size():
		a.append(_raw[i * 2])
		b.append(_raw[i * 2 + 1])
	colour = Texture2DArray.new()
	colour.create_from_images(a)
	tilt = Texture2DArray.new()
	tilt.create_from_images(b)
	_raw = []
