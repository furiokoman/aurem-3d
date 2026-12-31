extends Camera2D
## Wem die Kamera folgt und wie stark das Bild gerade bebt. Das Bild selbst
## macht view/follow_camera.gd; dieser Knoten hält die 2D-Seite (Anzeige,
## Meldungen über Figuren) in ihrem Maßstab. Shake decays in real time so it
## keeps moving during hitstop.

@export var target: Node2D
@export var max_shake := 18.0

var _shake := 0.0
var _last_us := 0


func _ready() -> void:
	_last_us = Time.get_ticks_usec()
	snap()


## At the target at once (it was moved over a long way).
func snap() -> void:
	if target:
		global_position = target.global_position
	if is_instance_valid(View.cam):
		View.cam.snap()


func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount, max_shake)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	if target:
		global_position = target.global_position
	_shake = maxf(0.0, _shake - 40.0 * real_dt)
