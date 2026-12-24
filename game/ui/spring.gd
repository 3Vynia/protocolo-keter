class_name Spring
extends Node
## Spring physics for the interface, as Material 3 Expressive moves: every value
## is pulled towards its target by a damped spring, so motion keeps its speed
## when the target changes mid-way and settles with a small bounce.
##
## One Spring node per animated object; each channel is a float with a setter.
##   Spring.to(button, "scale", 1.05, func(v: float) -> void: button.scale = Vector2(v, v))

## Bouncy, for things that move or grow (Material's "spatial" springs).
const SPATIAL: Vector2 = Vector2(700.0, 0.55)
## Fast and without overshoot, for colours and opacity ("effects" springs).
const EFFECTS: Vector2 = Vector2(1600.0, 1.0)

var _value: Dictionary[String, float] = {}
var _velocity: Dictionary[String, float] = {}
var _target: Dictionary[String, float] = {}
var _feel: Dictionary[String, Vector2] = {}
var _setter: Dictionary[String, Callable] = {}


## Pulls channel of owner_node towards target. start is its value the first time.
static func to(owner_node: Node, channel: String, target: float, setter: Callable, start: float = NAN,
		feel: Vector2 = SPATIAL) -> void:
	var spring: Spring = owner_node.get_node_or_null(^"Spring") as Spring
	if spring == null:
		spring = Spring.new()
		spring.name = "Spring"
		owner_node.add_child(spring, false, Node.INTERNAL_MODE_BACK)
	spring.pull(channel, target, setter, start, feel)


func pull(channel: String, target: float, setter: Callable, start: float = NAN, feel: Vector2 = SPATIAL) -> void:
	if not _value.has(channel):
		_value[channel] = target if is_nan(start) else start
		_velocity[channel] = 0.0
	_target[channel] = target
	_feel[channel] = feel
	_setter[channel] = setter
	if not Fx.animations or Settings.reduce_motion:
		_value[channel] = target
		_velocity[channel] = 0.0
		setter.call(target)
	set_process(true)


## Gives a channel a kick, as a tap does.
func kick(channel: String, speed: float) -> void:
	if _velocity.has(channel):
		_velocity[channel] += speed
		set_process(true)


func _process(delta: float) -> void:
	var moving: bool = false
	# Small fixed steps keep stiff springs stable on slow frames.
	var steps: int = clampi(ceili(delta / 0.004), 1, 16)
	var step: float = delta / steps
	for channel: String in _value.keys():
		var x: float = _value[channel]
		var v: float = _velocity[channel]
		var goal: float = _target[channel]
		var stiffness: float = _feel[channel].x
		var damping: float = 2.0 * _feel[channel].y * sqrt(stiffness)
		for i: int in steps:
			v += (-stiffness * (x - goal) - damping * v) * step
			x += v * step
		if absf(x - goal) < 0.0005 and absf(v) < 0.005:
			x = goal
			v = 0.0
		else:
			moving = true
		_value[channel] = x
		_velocity[channel] = v
		var setter: Callable = _setter[channel]
		if setter.is_valid():
			setter.call(x)
	if not moving:
		set_process(false)
