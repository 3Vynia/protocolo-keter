class_name CardView
extends PanelContainer
## A visible card. In combat it is dragged or selected; on the other
## screens it is only pressed.

signal clicked(view: CardView)

const SIZE: Vector2 = Vector2(156, 228)
## Mockup colours per type: background, text, type pill, cost
## shape and cost number.
const PALETTES: Dictionary[String, Array] = {
	"attack": [Color("5c1a15"), Color("ffdad5"), Color("8c2a22"), Color("ffb4a9"), Color("690003")],
	"defense": [Color("1f3a57"), Color("d3e4ff"), Color("2f5479"), Color("a3c9ff"), Color("00315d")],
	"skill": [Color("21401f"), Color("c4efb9"), Color("33592f"), Color("a8d59e"), Color("103a10")],
	"power": [Color("4a3b00"), Color("ffe08b"), Color("6a5500"), Color("e8c349"), Color("3c2f00")],
	"madness": [Color("3e1d57"), Color("f0dbff"), Color("5a2f7a"), Color("d6a3ff"), Color("2e0a4a")],
	"curse": [Color("2e2928"), Color("e0d6d4"), Color("4a4240"), Color("b9b2b0"), Color("1d1a19")],
}
## Colour of the rarity pill (outline only).
const RARITY_COLORS: Dictionary[String, Color] = {
	"uncommon": Color("a3c9ff"),
	"rare": Color("e8c349"),
}
## Corners on hover: the card changes shape.
const HOVER_RADII: Array[int] = [40, 14, 40, 14]
const RADIUS: int = 24
const ROUND_RADII: Array[int] = [RADIUS, RADIUS, RADIUS, RADIUS]

var def: CardDef
## Deck copy it represents, if any.
var card: CardInstance
var playable: bool = true
var draggable: bool = false
var _body: String = ""
var _selected: bool = false
var _raised: bool = false
var _cost: CostCookie


## body is the text already resolved for the current state.
func setup(card_def: CardDef, can_play: bool, body: String) -> void:
	def = card_def
	playable = can_play
	_body = body
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y)
	modulate = Color.WHITE if playable else Color(0.62, 0.62, 0.66)
	tooltip_text = _keyword_help()
	set_selected(false)

	var palette: Array[Color] = []
	palette.assign(PALETTES[def.type])
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 5)
	add_child(column)

	# Art in a window with a very rounded bottom-left corner, and the
	# cost on top in a cookie shape that turns on hover.
	var window: PanelContainer = PanelContainer.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var mask: StyleBoxFlat = UiKit.pill_style(Color.BLACK, 18)
	mask.corner_radius_bottom_left = 46
	mask.set_content_margin_all(0)
	window.add_theme_stylebox_override("panel", mask)
	var art: Control = UiKit.art("cards", def.id, palette[3], Vector2(0, 88))
	if art is TextureRect:
		(art as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	window.add_child(art)
	if not def.keywords.has("unplayable"):
		var holder: Control = Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(_cost_badge(palette))
		window.add_child(holder)
	column.add_child(window)

	var info: VBoxContainer = VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override("separation", 4)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad: MarginContainer = MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 5)
	pad.add_theme_constant_override("margin_right", 5)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(info)
	column.add_child(pad)
	var title: Label = UiKit.label(UiKit.card_name(def), 14, UiKit.HEAL if def.is_upgraded else palette[1])
	title.add_theme_font_override("font", UiKit.heavy_font(0.8))
	title.add_theme_constant_override("outline_size", 0)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	info.add_child(title)
	var chips: HFlowContainer = HFlowContainer.new()
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 3)
	chips.add_child(UiKit.chip(Localization.text("card_type." + def.type), palette[2], palette[1], 9))
	var rarity_color: Color = RARITY_COLORS.get(def.rarity, Color("d8c2bf"))
	var rarity: PanelContainer = UiKit.chip(Localization.text("rarity." + def.rarity), Color.TRANSPARENT, rarity_color, 9)
	var ring: StyleBoxFlat = (rarity.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	ring.border_color = rarity_color
	ring.set_border_width_all(1)
	rarity.add_theme_stylebox_override("panel", ring)
	chips.add_child(rarity)
	info.add_child(chips)
	var body_label: Label = UiKit.label(body, 12 if body.length() < 62 else 10, palette[1])
	body_label.add_theme_constant_override("outline_size", 0)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(body_label)


## Key number that picks it, in a corner.
func set_hotkey(number: int) -> void:
	# The panel stretches its children: the number aligns to the bottom-right corner.
	var hint: Label = UiKit.label(str(number), 12, UiKit.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(hint)


func set_selected(selected: bool) -> void:
	_selected = selected
	_apply_frame(HOVER_RADII if _raised else ROUND_RADII)


func _apply_frame(radii: Array[int]) -> void:
	var palette: Array[Color] = []
	palette.assign(PALETTES[def.type])
	var style: StyleBoxFlat = UiKit.pill_style(palette[0], RADIUS)
	style.set_content_margin_all(7)
	style.corner_radius_top_left = radii[0]
	style.corner_radius_top_right = radii[1]
	style.corner_radius_bottom_right = radii[2]
	style.corner_radius_bottom_left = radii[3]
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 6)
	if _selected:
		# Thick golden ring around it.
		style.border_color = Color("e8c349")
		style.set_border_width_all(3)
		style.shadow_color = Color(Color("e8c349"), 0.35)
	if not playable:
		style.bg_color = Color("3d3231")
	add_theme_stylebox_override("panel", style)


func body_text() -> String:
	return _body


func _ready() -> void:
	mouse_entered.connect(_set_raised.bind(true))
	mouse_exited.connect(_set_raised.bind(false))


func _cost_badge(palette: Array[Color]) -> Control:
	_cost = CostCookie.new()
	_cost.fill = palette[3]
	_cost.position = Vector2(5, 5)
	_cost.size = Vector2(38, 38)
	_cost.pivot_offset = _cost.size / 2
	var number: Label = UiKit.label(str(def.cost), 19, palette[4])
	number.add_theme_font_override("font", UiKit.heavy_font(1.0))
	number.add_theme_constant_override("outline_size", 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.position = _cost.position
	number.size = _cost.size
	var both: Control = Control.new()
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_child(_cost)
	both.add_child(number)
	return both


## Explains the statuses and keywords the card mentions.
func _keyword_help() -> String:
	var lines: Array[String] = []
	for effect: Dictionary in def.effects + def.hand_effects + def.insane_effects:
		var key: String = "status.%s" % effect["status"] if effect.has("status") else \
				"keyword.%s" % effect["type"]
		var help: String = Localization.text(key + ".desc")
		var line: String = "%s: %s" % [Localization.text(key), help]
		if help != key + ".desc" and not lines.has(line):
			lines.append(line)
	for keyword: String in def.keywords:
		var key: String = "keyword." + keyword
		lines.append("%s: %s" % [Localization.text(key), Localization.text(key + ".desc")])
	return UiKit.wrap_lines("\n".join(lines))


## On hover the card springs up, tilts, changes shape and the
## cost turns, as in the mockup.
func _set_raised(raised: bool) -> void:
	_raised = raised
	z_index = 1 if raised else 0
	_apply_frame(HOVER_RADII if raised else ROUND_RADII)
	var target: Vector2 = Vector2.ONE * (1.14 if raised else 1.0)
	var tilt: float = deg_to_rad(-2.0) if raised and not Settings.reduce_motion else 0.0
	var turn: float = PI / 2 if raised else 0.0
	if not Fx.animations:
		scale = target
		rotation = tilt
		return
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", target, 0.35)
	tween.tween_property(self, "rotation", tilt, 0.35)
	if _cost != null:
		tween.tween_property(_cost, "rotation", turn, 0.5)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed and playable:
		clicked.emit(self)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not playable or not draggable:
		return null
	var preview: CardView = CardView.new()
	preview.setup(def, true, _body)
	preview.position = -SIZE / 2.0
	preview.modulate.a = 0.88
	var holder: Control = Control.new()
	holder.z_index = 20
	holder.add_child(preview)
	set_drag_preview(holder)
	modulate.a = 0.3
	return self


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and playable:
		modulate.a = 1.0


## Cookie shape (a circle with nine waves) for the cost.
class CostCookie:
	extends Control
	var fill: Color = Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var points: PackedVector2Array = PackedVector2Array()
		var center: Vector2 = size / 2
		var radius: float = minf(size.x, size.y) / 2 * 0.9
		for i: int in 72:
			var angle: float = TAU * i / 72.0
			var r: float = radius * (1.0 + 0.1 * cos(9.0 * angle))
			points.append(center + Vector2(cos(angle), sin(angle)) * r)
		draw_colored_polygon(points, fill)
