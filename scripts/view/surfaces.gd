class_name Surfaces
## Die Oberflächen der Welt (assets/surfaces, gerechnet von tools/surfaces.py):
## alle liegen als ein Stapel auf der Grafikkarte, jede Ecke eines Netzes weiß,
## welche sie hat.

enum { WOOD, PLANKS, PLASTER, STONE, TILE, METAL, GRASS, CLOTH, PAVING, DIRT, CLAY, ROCK, BARK, SAND, LEATHER, CRYSTAL, LAMP }
const NAMES := ["wood", "planks", "plaster", "stone", "tile", "metal", "grass", "cloth", "paving", "dirt", "clay", "rock", "bark", "sand", "leather", "crystal"]

static var _stack: Texture2DArray
static var _raw: Array[Image] = []
static var _task := -1


## Lädt im Hintergrund, damit der Titel nicht warten muss.
static func start(size := 1024) -> void:
	if _stack or _task >= 0:
		return
	_raw.resize(NAMES.size())
	_task = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var im: Image = load("res://assets/surfaces/%s.webp" % NAMES[i])
		im = im.duplicate()
		if im.get_width() != size:
			im.resize(size, size, Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps()
		_raw[i] = im, NAMES.size())


## Festhalten: ohne Besitzer wird das Bild gleich wieder freigegeben, und jeder
## Shader sieht nur noch Weiß.
static var _grain: Texture2D


static func ready() -> void:
	if _stack:
		return
	start()
	WorkerThreadPool.wait_for_group_task_completion(_task)
	_stack = Texture2DArray.new()
	_stack.create_from_images(_raw)
	_raw = []
	RenderingServer.global_shader_parameter_set("surf", _stack.get_rid())
	_grain = load("res://assets/surfaces/grain.png")
	RenderingServer.global_shader_parameter_set("grain", _grain.get_rid())


## Woraus ist etwas in dieser Farbe wohl? (wie guess_kind in surface.gdshaderinc)
static func guess(c: Color) -> int:
	var hi := maxf(c.r, maxf(c.g, c.b))
	var lo := minf(c.r, minf(c.g, c.b))
	var s := (hi - lo) / maxf(hi, 0.001)
	if hi > 0.93 and c.r > c.b * 1.5 and c.g > 0.55:
		return LAMP
	if s < 0.2:
		return PLASTER if hi > 0.7 else STONE
	if c.b >= hi:
		return STONE if c.r > c.g else (TILE if hi < 0.5 else METAL)
	if c.g >= hi:
		return GRASS
	if c.g > c.r * 0.55 and hi > 0.62:
		return CLAY
	if c.g < c.r * 0.45 and hi > 0.45:
		return CLOTH
	return WOOD


## Dasselbe für Kleidung und Körper: Haut (LAMP), Metall, Leder, Stoff.
static func guess_wear(c: Color) -> int:
	var hi := maxf(c.r, maxf(c.g, c.b))
	var lo := minf(c.r, minf(c.g, c.b))
	var s := (hi - lo) / maxf(hi, 0.001)
	if c.r >= c.g and c.g >= c.b:
		if hi > 0.60 and s > 0.18 and s < 0.52 and c.g > c.r * 0.62:
			return LAMP
		if hi > 0.62 and s >= 0.52 and c.g > c.r * 0.55:
			return METAL
		if hi < 0.6 and s > 0.3 and c.g > c.r * 0.5:
			return LEATHER
	if hi > 0.55 and s < 0.22:
		return METAL if c.b >= c.r else CLOTH
	return CLOTH
