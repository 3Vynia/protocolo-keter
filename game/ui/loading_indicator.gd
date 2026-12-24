class_name LoadingIndicator
extends MorphShape
## Material 3 Expressive loading indicator: a shape that keeps turning into
## the next one while it spins.

const CYCLE: Array[MorphShape.Shape] = [MorphShape.Shape.COOKIE_9, MorphShape.Shape.PENTAGON,
		MorphShape.Shape.CLOVER_4, MorphShape.Shape.SUNNY, MorphShape.Shape.COOKIE_4, MorphShape.Shape.PILL_GEM]

## Calmer: a new shape every few seconds, for decoration.
var slow: bool = false
var _step: int = 0
var _timer: Timer


func _ready() -> void:
	super._ready()
	_timer = Timer.new()
	_timer.wait_time = 2.6 if slow else 0.65
	_timer.timeout.connect(_next)
	add_child(_timer)
	_timer.start()


## Starts or stops the morphing (it rests on its current shape).
func set_running(running: bool) -> void:
	if _timer == null:
		await ready
	if running:
		_timer.start()
		_next()
	else:
		_timer.stop()
		morph_to(MorphShape.Shape.COOKIE_9)


func _next() -> void:
	if slow and (not Fx.animations or Settings.reduce_motion):
		return
	_step = (_step + 1) % CYCLE.size()
	morph_to(CYCLE[_step], TAU / 5.0)
