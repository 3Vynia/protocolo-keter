class_name TitleBackdrop
extends Control
## Animated title background: the Gate Guardian (SCP-001, Dr. Clef's proposal), seen from
## Site 0. The layers shift with the mouse by depth, the light pulses,
## the weapon's flames flicker, sparks rise and sometimes an order is heard.

## The layers have been repositioned (when the window size changes).
signal placed

## Layers from back to front and their depth: how much they move with the mouse.
const LAYERS: Dictionary[String, float] = {
	"sky": 0.15, "halo": 0.18, "eden": 0.22, "gate": 0.3, "glow": 0.35, "guardian": 0.42, "flames": 0.42, "ground": 1.0,
}
## Layers that add light instead of covering it.
const LIGHTS: Array[String] = ["glow", "flames"]
## Maximum shift, in pixels, of the nearest layer.
const MAX_SHIFT: float = 46.0
## Extra margin on each layer so its edges never show while it moves.
const OVERSCAN: float = 1.1
## Size of the drawn layers; the Guardian is at their centre.
const ART_SIZE: Vector2 = Vector2(1440, 810)
## Width of the Guardian with open wings, in drawing pixels.
const GUARDIAN_WIDTH: float = 760.0
## Space left on the left for the menu.
const MENU_WIDTH: float = 0.0

var _layers: Dictionary[String, TextureRect] = {}
var _depths: Dictionary[String, float] = {}
var _look: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _next_whisper: float = 5.0
var _whisper: Control
## Plain floor under the drawing, so it reaches the edges of any window.
var _floor: ColorRect
## Where the centre of the layers falls: right of the menu if the window is narrow.
var _center: Vector2 = Vector2.ZERO
var _art_scale: float = 1.0
## Behind the Guardian, two Material shapes that keep turning into others
## (in place of the drawn halo), and the order they go through.
var _halo: Control
var _halo_shapes: Array[MorphShape] = []
var _halo_step: int = 0
const HALO_CYCLE: Array[MorphShape.Shape] = [MorphShape.Shape.COOKIE_12, MorphShape.Shape.CLOVER_8,
		MorphShape.Shape.SUNNY, MorphShape.Shape.FLOWER, MorphShape.Shape.BURST, MorphShape.Shape.COOKIE_9]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for id: String in LAYERS:
		if id == "halo":
			_build_halo()
			continue
		if id == "eden":
			_floor = ColorRect.new()
			_floor.color = Color("271d1c")
			_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_floor)
		var image: Texture2D = UiKit.texture("title", id)
		if image == null:
			continue
		var rect: TextureRect = TextureRect.new()
		rect.texture = image
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if id in LIGHTS:
			var additive: CanvasItemMaterial = CanvasItemMaterial.new()
			additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			rect.material = additive
		add_child(rect)
		_layers[id] = rect
		_depths[id] = LAYERS[id]
		if id == "flames":
			add_child(_embers())
		if id == "eden":
			add_child(_motes())
	add_child(_dust())
	# "FORGET" appears in a golden pill, as in the mockup.
	_whisper = UiKit.chip(Localization.text("title.whisper"), Color("ffe08b"), Color("3c2f00"), 22)
	(_whisper.get_child(0) as Label).add_theme_font_override("font", UiKit.heavy_font())
	_whisper.modulate.a = 0.0
	add_child(_whisper)
	resized.connect(_place)
	_place()


func _build_halo() -> void:
	_halo = Control.new()
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_halo)
	for ring: Array in [[Color("2a1c12"), MorphShape.Shape.COOKIE_12, 1.0], [Color("3a2614"), MorphShape.Shape.COOKIE_9, 0.78]]:
		var shape: MorphShape = MorphShape.new()
		shape.fill = ring[0] as Color
		shape.shape = ring[1] as MorphShape.Shape
		shape.set_meta("size", ring[2])
		_halo.add_child(shape)
		_halo_shapes.append(shape)
	var timer: Timer = Timer.new()
	timer.wait_time = 3.2
	timer.timeout.connect(_morph_halo)
	add_child(timer)
	timer.start()


func _morph_halo() -> void:
	if not Fx.animations or Settings.reduce_motion:
		return
	_halo_step += 1
	for i: int in _halo_shapes.size():
		var next: MorphShape.Shape = HALO_CYCLE[(_halo_step + i * 3) % HALO_CYCLE.size()]
		_halo_shapes[i].morph_to(next, PI / 8 * (1 if i == 0 else -1))


func _place() -> void:
	# The Guardian goes right of the menu, whole and standing on the floor; the sky
	# and the plain floor cover the rest of the window, whatever its shape.
	var menu: float = minf(MENU_WIDTH, size.x * 0.5)
	_art_scale = minf(size.y * 0.98 / ART_SIZE.y, (size.x - menu) / GUARDIAN_WIDTH)
	var drawn: Vector2 = ART_SIZE * _art_scale
	_center = Vector2(menu + (size.x - menu) / 2, size.y - drawn.y / 2 + MAX_SHIFT * 0.4)
	for id: String in _layers:
		var rect: TextureRect = _layers[id]
		var cover: float = maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y) * OVERSCAN * 1.1
		rect.size = ART_SIZE * cover if id == "sky" else drawn
		rect.pivot_offset = rect.size / 2
	if _halo != null:
		# The drawn halo was 772 px wide, centred at (720, 405) of the drawing.
		var side: float = 772.0 * _art_scale
		_halo.size = Vector2(side, side)
		for shape: MorphShape in _halo_shapes:
			var ring: float = side * (shape.get_meta("size") as float)
			shape.size = Vector2(ring, ring)
			shape.position = (_halo.size - shape.size) / 2
	if _floor != null:
		_floor.position = Vector2(-MAX_SHIFT, art_to_screen(Vector2(0, 735)).y)
		_floor.size = Vector2(size.x + MAX_SHIFT * 2, size.y)
	placed.emit()


## Point of the illustration (in ART_SIZE pixels) on screen, without parallax.
func art_to_screen(point: Vector2) -> Vector2:
	return _center + (point - ART_SIZE / 2) * _art_scale


func _moving() -> bool:
	return Fx.animations and not Settings.reduce_motion


func _process(delta: float) -> void:
	_time += delta
	var target: Vector2 = Vector2.ZERO
	if _moving() and size.x > 0:
		var mouse: Vector2 = get_local_mouse_position()
		target = ((mouse / size) - Vector2(0.5, 0.5)) * 2.0
		target = target.clamp(Vector2(-1, -1), Vector2(1, 1))
		# Slow drift, so it breathes even when the mouse is still.
		target += Vector2(sin(_time * 0.21), cos(_time * 0.17)) * 0.12
	_look = _look.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	for id: String in _layers:
		var anchor: Vector2 = size / 2 if id == "sky" else _center
		_layers[id].position = anchor - _layers[id].size / 2 - _look * _depths[id] * MAX_SHIFT
	if _halo != null:
		_halo.position = art_to_screen(Vector2(720, 405)) - _halo.size / 2 - _look * LAYERS["halo"] * MAX_SHIFT
		# The shapes also turn slowly behind the Guardian.
		var spin: float = _time * TAU / 40.0 * (0.3 if Settings.reduce_motion else 1.0) if Fx.animations else 0.0
		_halo.pivot_offset = _halo.size / 2
		_halo.rotation = spin
	if not Fx.animations:
		return
	var calm: float = 0.35 if Settings.reduce_motion else 1.0
	if _layers.has("eden"):
		# What is behind the gate barely moves: a sway and a breathing light.
		_layers["eden"].rotation = sin(_time * 0.35) * 0.0035 * calm
		_layers["eden"].modulate.a = 0.85 + 0.15 * sin(_time * 0.5)
	if _layers.has("glow"):
		_layers["glow"].modulate.a = 0.55 + 0.15 * sin(_time * 0.9) * calm
	if _layers.has("flames"):
		var flicker: float = sin(_time * 11.0) * 0.5 + sin(_time * 17.3) * 0.3 + sin(_time * 5.1) * 0.2
		_layers["flames"].modulate.a = 0.82 + 0.18 * flicker * calm
	if _layers.has("guardian"):
		var breath: float = 1.0 + 0.006 * sin(_time * 0.6) * calm
		_layers["guardian"].scale = Vector2(breath, breath)
		_layers["guardian"].modulate = Color(1, 1, 1).lerp(Color(1.12, 1.06, 0.95), 0.5 + 0.5 * sin(_time * 0.9 + 0.6) * calm)
	_update_whisper(delta)


## "FORGET": the order that, according to the article, nearly everyone who sees it hears.
func _update_whisper(delta: float) -> void:
	_next_whisper -= delta
	if _next_whisper > 0.0 or Settings.reduce_motion:
		return
	_next_whisper = randf_range(9.0, 15.0)
	_whisper.position = art_to_screen(Vector2(720 + randf_range(-260, 260), randf_range(140, 380))) \
			- _whisper.get_minimum_size() / 2
	var tween: Tween = create_tween()
	tween.tween_property(_whisper, "modulate:a", 0.9, 1.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_whisper, "modulate:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE)


func _embers() -> CPUParticles2D:
	var embers: CPUParticles2D = CPUParticles2D.new()
	embers.amount = 60 if not Settings.reduce_motion else 20
	embers.lifetime = 5.0
	embers.preprocess = 5.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(40, 140)
	embers.direction = Vector2(0, -1)
	embers.spread = 35.0
	embers.gravity = Vector2(0, -6)
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 40.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 3.0
	embers.color = Color("ffb44a")
	embers.color_ramp = _fade([0.0, 0.2, 1.0], [Color(1, 0.85, 0.5, 0.0), Color(1, 0.8, 0.4, 0.9), Color(1, 0.4, 0.1, 0.0)])
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	embers.material = additive
	placed.connect(func() -> void:
		embers.position = art_to_screen(Vector2(720, 430))
		embers.emission_rect_extents = Vector2(40, 140) * _art_scale)
	embers.emitting = Fx.animations
	return embers


## Specks of light behind the gate; the gate itself, drawn on top, hides them.
func _motes() -> CPUParticles2D:
	var motes: CPUParticles2D = CPUParticles2D.new()
	motes.amount = 26 if not Settings.reduce_motion else 10
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.direction = Vector2(0, -1)
	motes.spread = 25.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 14.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 2.2
	var light: Color = Color(1.0, 0.95, 0.75)
	motes.color_ramp = _fade([0.0, 0.5, 1.0], [Color(light, 0.0), Color(light, 0.8), Color(light, 0.0)])
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	motes.material = additive
	placed.connect(func() -> void:
		motes.position = art_to_screen(Vector2(720, 400))
		motes.emission_rect_extents = Vector2(120, 150) * _art_scale)
	motes.emitting = Fx.animations
	return motes


func _dust() -> CPUParticles2D:
	var dust: CPUParticles2D = CPUParticles2D.new()
	dust.amount = 90 if not Settings.reduce_motion else 25
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.direction = Vector2(1, -0.1)
	dust.spread = 10.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 30.0
	dust.initial_velocity_max = 90.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.5
	var sand: Color = Color(0.85, 0.7, 0.5)
	dust.color_ramp = _fade([0.0, 0.5, 1.0], [Color(sand, 0.0), Color(sand, 0.35), Color(sand, 0.0)])
	var place: Callable = func() -> void:
		dust.position = Vector2(size.x * 0.45, size.y * 0.8)
		dust.emission_rect_extents = Vector2(size.x * 0.6, size.y * 0.2)
	resized.connect(place)
	place.call()
	dust.emitting = Fx.animations
	return dust


func _fade(offsets: Array[float], colors: Array[Color]) -> Gradient:
	var result: Gradient = Gradient.new()
	result.offsets = PackedFloat32Array(offsets)
	result.colors = PackedColorArray(colors)
	return result
