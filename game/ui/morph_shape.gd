class_name MorphShape
extends Control
## A Material 3 Expressive shape that turns into another: circle, cookie,
## clover, flower, burst, soft polygon or rounded square. Every shape is a
## radius for each angle, so any two blend smoothly; morph and turn follow
## springs.

enum Shape {CIRCLE, COOKIE_4, COOKIE_6, COOKIE_9, COOKIE_12, CLOVER_4, CLOVER_8, FLOWER, SUNNY,
		BURST, TRIANGLE, PENTAGON, SQUARE, PILL_GEM}

const POINTS: int = 120

@export var fill: Color = Color.WHITE:
	set(value):
		fill = value
		queue_redraw()
@export var shape: Shape = Shape.COOKIE_9
## How far the drawing is from shape (0) to the next one (1).
var blend: float = 1.0:
	set(value):
		blend = value
		queue_redraw()
var turn: float = 0.0:
	set(value):
		turn = value
		queue_redraw()
## Size of the drawing within the control.
var grow: float = 1.0:
	set(value):
		grow = value
		queue_redraw()

var _from: Shape = Shape.COOKIE_9


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_from = shape


## Turns into another shape, with a spring; turn_by adds a quarter-turn or so.
func morph_to(next: Shape, turn_by: float = 0.0) -> void:
	if next == shape and is_equal_approx(turn_by, 0.0):
		return
	_from = shape_at_blend()
	shape = next
	blend = 0.0
	Spring.to(self, "blend", 1.0, func(v: float) -> void: blend = v, 0.0)
	if not is_equal_approx(turn_by, 0.0):
		var goal: float = turn + turn_by
		Spring.to(self, "turn", goal, func(v: float) -> void: turn = v, turn)


## The shape it mostly looks like right now.
func shape_at_blend() -> Shape:
	return shape if blend > 0.5 else _from


## A short squash and stretch, as when tapped.
func pulse(amount: float = 0.18) -> void:
	var spring: Spring = get_node_or_null(^"Spring") as Spring
	Spring.to(self, "grow", 1.0, func(v: float) -> void: grow = v, grow)
	spring = get_node_or_null(^"Spring") as Spring
	if spring != null:
		spring.kick("grow", amount * 25.0)


## Radius (0..1) of a shape at an angle.
static func radius(kind: Shape, angle: float) -> float:
	match kind:
		Shape.CIRCLE:
			return 1.0
		Shape.COOKIE_4:
			return _lobes(angle, 4, 0.13)
		Shape.COOKIE_6:
			return _lobes(angle, 6, 0.1)
		Shape.COOKIE_9:
			return _lobes(angle, 9, 0.075)
		Shape.COOKIE_12:
			return _lobes(angle, 12, 0.055)
		Shape.CLOVER_4:
			return 0.62 + 0.38 * pow(absf(cos(2.0 * angle)), 0.6)
		Shape.CLOVER_8:
			return 0.72 + 0.28 * pow(absf(cos(4.0 * angle)), 0.7)
		Shape.FLOWER:
			return 0.8 + 0.2 * pow(absf(cos(4.0 * angle)), 2.5)
		Shape.SUNNY:
			return _lobes(angle, 8, 0.12, 2.0)
		Shape.BURST:
			return _lobes(angle, 12, 0.14, 3.0)
		Shape.TRIANGLE:
			return _soft_polygon(angle - PI / 2, 3, 0.55)
		Shape.PENTAGON:
			return _soft_polygon(angle - PI / 2, 5, 0.6)
		Shape.SQUARE:
			return _superellipse(angle, 4.5)
		Shape.PILL_GEM:
			return _soft_polygon(angle, 4, 0.5)
	return 1.0


## Rounded bumps: n of them, of a given depth; sharpness > 1 points them.
static func _lobes(angle: float, n: int, depth: float, sharpness: float = 1.0) -> float:
	var wave: float = (cos(n * angle) + 1.0) / 2.0
	return 1.0 - depth * 2.0 + depth * 2.0 * pow(wave, 1.0 / sharpness)


static func _soft_polygon(angle: float, sides: int, softness: float) -> float:
	var sector: float = TAU / sides
	var local: float = fposmod(angle, sector) - sector / 2.0
	var flat: float = cos(sector / 2.0) / cos(local)
	return lerpf(flat, 1.0, softness) * 0.9


static func _superellipse(angle: float, power: float) -> float:
	var c: float = pow(absf(cos(angle)), power)
	var s: float = pow(absf(sin(angle)), power)
	return pow(c + s, -1.0 / power) * 0.8


func _draw() -> void:
	var center: Vector2 = size / 2.0
	var scale_to: float = minf(size.x, size.y) / 2.0 * grow
	var points: PackedVector2Array = PackedVector2Array()
	points.resize(POINTS)
	var t: float = clampf(blend, -0.3, 1.3)
	for i: int in POINTS:
		var angle: float = TAU * i / POINTS
		var r: float = lerpf(radius(_from, angle), radius(shape, angle), t)
		points[i] = center + Vector2.from_angle(angle + turn) * r * scale_to
	draw_colored_polygon(points, fill)
	draw_polyline(points + PackedVector2Array([points[0]]), fill, 1.0, true)
