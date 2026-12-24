class_name WavyBar
extends Control
## Material Expressive progress bar: the filled part is a moving wave
## and the rest, a dimmed straight line.

var fraction: float = 1.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()
var color: Color = Color("ffb4a9")
var track: Color = Color("5c2a26")
var _phase: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(150, 12)


func _process(delta: float) -> void:
	if Fx.animations and not Settings.reduce_motion:
		_phase += delta * 3.0
		queue_redraw()


func _draw() -> void:
	var mid: float = size.y / 2
	var split: float = size.x * fraction
	if split < size.x - 4:
		draw_line(Vector2(split + 4, mid), Vector2(size.x, mid), track, 3.0, true)
	if split < 2:
		return
	var points: PackedVector2Array = PackedVector2Array()
	var x: float = 0.0
	while x <= split:
		points.append(Vector2(x, mid + sin(x / 20.0 * TAU / 2 - _phase) * (size.y / 2 - 2)))
		x += 2.0
	draw_polyline(points, color, 3.0, true)
