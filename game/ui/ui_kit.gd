class_name UiKit
extends RefCounted
## Shared UI pieces: colours, theme, labels, buttons and images.

const TEXT: Color = Color("f1dedc")
const MUTED: Color = Color("bba9a5")
## Tonal surfaces (Material Expressive, dark scheme).
const SURFACE: Color = Color("1a1110")
const CONTAINER: Color = Color("271d1c")
const CONTAINER_HIGH: Color = Color("3d3231")
const PRIMARY: Color = Color("ffb4a9")
const ON_PRIMARY: Color = Color("690003")
const SECONDARY: Color = Color("5d3f3b")
## Pill radius: buttons and labels are fully rounded.
const PILL: int = 999
## Colours with meaning. With the colour-blind palette, red and green
## become orange and blue, which are told apart in all common forms.
static var BLOOD: Color = Color("ee6a5c")
static var BLOCK: Color = Color("8fc0f0")
static var HEAL: Color = Color("98d492")
static var GOLD: Color = Color("f0cc66")
static var MIND: Color = Color("c79be0")
static var ALARM: Color = Color("f0a050")
const PANEL: Color = Color("271d1cf4")

## Optional external art first, then the game's own.
const ART_DIRS: Array[String] = ["res://assets/external", "res://assets/art"]


static func set_palette(colorblind: bool) -> void:
	BLOOD = Color("f2913d") if colorblind else Color("ee6a5c")
	BLOCK = Color("e8e4ff") if colorblind else Color("8fc0f0")
	HEAL = Color("5ab8f0") if colorblind else Color("98d492")
	GOLD = Color("f0e070") if colorblind else Color("f0cc66")
	MIND = Color("d78ee8") if colorblind else Color("c79be0")
	ALARM = Color("f7b0c8") if colorblind else Color("f0a050")


## Font size according to the text option.
static func font(font_size: int) -> int:
	return roundi(font_size * Settings.text_scale())


static func make_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = flex_font(440, 100, 40)
	theme.default_font_size = font(16)
	theme.set_font("font", "Button", flex_font(560, 100, 70))
	# On hover the pill turns into a rounded rectangle: the change
	# of shape is the typical Material Expressive gesture.
	var states: Dictionary[String, Array] = {
		"normal": [CONTAINER_HIGH, PILL],
		"hover": [SECONDARY, 16],
		"pressed": [Color("8c2a22"), 12],
		"disabled": [Color("231918"), PILL],
	}
	for state: String in states:
		var color: Color = states[state][0]
		var radius: int = states[state][1]
		theme.set_stylebox(state, "Button", pill_style(color, radius))
	theme.set_stylebox("focus", "Button", _focus_style())
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color("6e5f5c"))
	var tip: StyleBoxFlat = pill_style(CONTAINER_HIGH, 18)
	tip.set_content_margin_all(12)
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font_size("font_size", "TooltipLabel", font(15))
	return theme


## No focus ring: with the keyboard, the chosen button grows and lights up just
## as with the mouse (add_hover_motion), and that is enough to see it.
static func _focus_style() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


## Plain rounded background, with no outline.
static func pill_style(color: Color, radius: int = PILL) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.corner_detail = 12
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


## Bold text for headlines (the engine's font, emboldened: no third-party fonts).
## Google Sans Flex, Material 3 Expressive's variable typeface (OFL). Its
## weight, width and roundness axes give the bold, rounded headlines.
const FONT_PATH: String = "res://assets/typeface/GoogleSansFlex.ttf"
static var _font_file: Font
static var _fonts: Dictionary[String, FontVariation] = {}


## The typeface at a weight (100-1000), width (25-151) and roundness (0-100).
static func flex_font(weight: int, width: int = 100, round_amount: int = 100) -> Font:
	var key: String = "%d/%d/%d" % [weight, width, round_amount]
	if _fonts.has(key):
		return _fonts[key]
	if _font_file == null:
		_font_file = load(FONT_PATH) as Font
		if _font_file == null:
			return ThemeDB.fallback_font
		# Glyphs it lacks (arrows, blocks) come from Godot's own font, unless
		# that has already been set to this one.
		var engine_font: Font = ThemeDB.fallback_font
		if engine_font != null and not (engine_font is FontVariation and (engine_font as FontVariation).base_font == _font_file):
			_font_file.fallbacks = [engine_font]
	var server: TextServer = TextServerManager.get_primary_interface()
	var variation: FontVariation = FontVariation.new()
	variation.base_font = _font_file
	variation.variation_opentype = {
		server.name_to_tag("wght"): weight, server.name_to_tag("wdth"): width,
		server.name_to_tag("ROND"): round_amount}
	_fonts[key] = variation
	return variation


## Bold, rounded type for titles and numbers; weight 1 is about 800.
static func heavy_font(weight: float = 1.1) -> Font:
	return flex_font(clampi(roundi(500.0 + weight * 300.0), 500, 1000), 104)


## Bold headline in one or two parts; the second in the primary colour.
static func headline(first: String, second: String, font_size: int, stacked: bool = false) -> Control:
	var box: BoxContainer = VBoxContainer.new() if stacked else HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -roundi(font_size * 0.22) if stacked else roundi(font_size * 0.25))
	for i: int in 2:
		var words: String = first if i == 0 else second
		if words.is_empty():
			continue
		var text: Label = label(words, font_size, TEXT if i == 0 else PRIMARY)
		text.add_theme_constant_override("outline_size", 0)
		text.add_theme_font_override("font", heavy_font())
		box.add_child(text)
	return box


## Button with its own background and per-corner radii (top left, top right, bottom right, bottom left).
static func shaped_button(content: String, action: Callable, color: Color, text_color: Color,
		radii: Array[int], height: float = 46.0) -> Button:
	var result: Button = button(content, action, Vector2(0, height))
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var normal: StyleBoxFlat = pill_style(color)
	normal.corner_radius_top_left = radii[0]
	normal.corner_radius_top_right = radii[1]
	normal.corner_radius_bottom_right = radii[2]
	normal.corner_radius_bottom_left = radii[3]
	normal.content_margin_left = 20
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.12)
	hover.set_corner_radius_all(14)
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("hover", hover)
	result.add_theme_stylebox_override("focus", _focus_style())
	result.add_theme_stylebox_override("pressed", hover)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		result.add_theme_color_override(key, text_color)
	return result


## The main button of a screen: primary colour and dark text.
static func make_primary(target: Button) -> Button:
	target.add_theme_stylebox_override("normal", pill_style(PRIMARY))
	target.add_theme_stylebox_override("hover", pill_style(Color("ffdad5"), 16))
	target.add_theme_stylebox_override("pressed", pill_style(Color("ff8a7a"), 12))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		target.add_theme_color_override(key, ON_PRIMARY)
	return target


## Short label inside a coloured pill.
static func chip(content: String, background: Color, color: Color, font_size: int = 12) -> PanelContainer:
	var result: PanelContainer = PanelContainer.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = pill_style(background)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	result.add_theme_stylebox_override("panel", style)
	var text: Label = label(content, font_size, color)
	text.add_theme_constant_override("outline_size", 0)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_child(text)
	return result


## Label that does not capture the mouse, so it does not get in the way of dragging.
static func label(content: String, font_size: int = 16, color: Color = TEXT) -> Label:
	var result: Label = Label.new()
	result.text = content
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_font_size_override("font_size", font(font_size))
	result.add_theme_color_override("font_color", color)
	result.add_theme_constant_override("outline_size", 4)
	result.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	return result


## Multi-line label with a fixed width.
static func paragraph(content: String, width: float, font_size: int = 17,
		color: Color = TEXT) -> Label:
	var result: Label = label(content, font_size, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.custom_minimum_size.x = width
	return result


static func button(content: String, action: Callable, min_size: Vector2 = Vector2(220, 46)) -> Button:
	var result: Button = Button.new()
	result.text = content
	result.custom_minimum_size = min_size
	result.pressed.connect(func() -> void:
		Fx.sound("click")
		action.call())
	add_hover_motion(result)
	return result


## On hover or focus: grows a little, lights up and plays a soft swish.
static func add_hover_motion(target: Control, grow: float = 1.05) -> void:
	target.resized.connect(func() -> void: target.pivot_offset = target.size / 2)
	var animate: Callable = func(on: bool) -> void:
		if not Fx.animations or not target.is_inside_tree():
			return
		if on and not (target is BaseButton and (target as BaseButton).disabled):
			Fx.sound("hover", -10.0)
		# Wide buttons grow less: about 10 px per side at most.
		var limit: float = 1.0 + 20.0 / maxf(target.size.x, 1.0)
		var size_to: float = minf(grow, limit) if on and not Settings.reduce_motion else 1.0
		Spring.to(target, "scale", size_to, func(v: float) -> void: target.scale = Vector2(v, v), target.scale.x)
		if target is Button:
			_morph_corners(target as Button, 1.0 if on else 0.0)
		Spring.to(target, "glow", 1.0 if on else 0.0, func(v: float) -> void:
			target.self_modulate = Color.WHITE.lerp(Color(1.15, 1.08, 1.05), v), 0.0, Spring.EFFECTS)
	target.mouse_entered.connect(animate.bind(true))
	# A tap squashes the button and it springs back, as in Material 3 Expressive.
	if target is BaseButton:
		var pressed_button: BaseButton = target as BaseButton
		pressed_button.button_down.connect(func() -> void:
			if target is Button:
				_morph_corners(target as Button, 2.0)
			if Fx.animations and not Settings.reduce_motion:
				Spring.to(target, "scale", 0.93, func(v: float) -> void: target.scale = Vector2(v, v), target.scale.x))
		pressed_button.button_up.connect(func() -> void:
			if target is Button:
				_morph_corners(target as Button, 1.0 if pressed_button.is_hovered() else 0.0)
			var back: float = minf(grow, 1.0 + 20.0 / maxf(target.size.x, 1.0)) if pressed_button.is_hovered() else 1.0
			Spring.to(target, "scale", back, func(v: float) -> void: target.scale = Vector2(v, v), target.scale.x))
	target.mouse_exited.connect(animate.bind(false))
	target.focus_entered.connect(animate.bind(true))
	target.focus_exited.connect(animate.bind(false))


## Springs a button's shape between its normal (0), hover (1) and pressed (2)
## styles: the corners and colour flow from one to the next instead of
## jumping, which is Material 3 Expressive's shape morph.
static func _morph_corners(target: Button, goal: float) -> void:
	var live: StyleBoxFlat = target.get_meta("live_style") as StyleBoxFlat if target.has_meta("live_style") else null
	if live == null or target.get_theme_stylebox("normal") != live:
		var normal: StyleBoxFlat = target.get_theme_stylebox("normal") as StyleBoxFlat
		var hover: StyleBoxFlat = target.get_theme_stylebox("hover") as StyleBoxFlat
		var pressed: StyleBoxFlat = target.get_theme_stylebox("pressed") as StyleBoxFlat
		if normal == null or hover == null or pressed == null:
			return
		live = normal.duplicate() as StyleBoxFlat
		target.set_meta("live_style", live)
		target.set_meta("styles", [normal, hover, pressed])
		for state: String in ["normal", "hover", "pressed"]:
			target.add_theme_stylebox_override(state, live)
	var styles: Array = target.get_meta("styles")
	var start: float = target.get_meta("shape_state", 0.0)
	Spring.to(target, "shape", goal, func(t: float) -> void:
		target.set_meta("shape_state", t)
		var low: StyleBoxFlat = styles[0] if t <= 1.0 else styles[1]
		var high: StyleBoxFlat = styles[1] if t <= 1.0 else styles[2]
		var k: float = clampf(t if t <= 1.0 else t - 1.0, -0.4, 1.4)
		# A pill's radius is far bigger than half its height: cap it, or
		# the corners would only start to change at the very end.
		var cap: float = target.size.y / 2.0
		live.bg_color = low.bg_color.lerp(high.bg_color, clampf(k, 0.0, 1.0))
		live.corner_radius_top_left = maxi(0, roundi(lerpf(minf(low.corner_radius_top_left, cap), minf(high.corner_radius_top_left, cap), k)))
		live.corner_radius_top_right = maxi(0, roundi(lerpf(minf(low.corner_radius_top_right, cap), minf(high.corner_radius_top_right, cap), k)))
		live.corner_radius_bottom_right = maxi(0, roundi(lerpf(minf(low.corner_radius_bottom_right, cap), minf(high.corner_radius_bottom_right, cap), k)))
		live.corner_radius_bottom_left = maxi(0, roundi(lerpf(minf(low.corner_radius_bottom_left, cap), minf(high.corner_radius_bottom_left, cap), k))),
		start)


static func panel_style(border: Color, width: int = 2, margin: int = 8) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(clampi(margin + 12, 14, 32))
	style.corner_detail = 12
	style.set_content_margin_all(margin)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	return style


static func panel(border: Color = Color("3d3231"), margin: int = 20) -> PanelContainer:
	var result: PanelContainer = PanelContainer.new()
	result.add_theme_stylebox_override("panel", panel_style(border, 2, margin))
	return result


static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func texture(folder: String, id: String) -> Texture2D:
	for dir_path: String in ART_DIRS:
		var path: String = "%s/%s/%s.png" % [dir_path, folder, id]
		if ResourceLoader.exists(path, "Texture2D"):
			return load(path) as Texture2D
	return null


## Illustration, or a coloured rectangle if it does not exist yet.
static func art(folder: String, id: String, fallback: Color, min_size: Vector2) -> Control:
	var image: Texture2D = texture(folder, id)
	var result: Control
	if image != null:
		var rect: TextureRect = TextureRect.new()
		rect.texture = image
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# Figures are shown whole; backgrounds and cards fill their slot.
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED \
				if folder in ["enemies", "characters", "icons"] \
				else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		result = rect
	else:
		var block: ColorRect = ColorRect.new()
		block.color = fallback
		result = block
	result.custom_minimum_size = min_size
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func icon(id: String, size: float, tooltip: String = "") -> Control:
	var result: Control = art("icons", id, Color("60606a"), Vector2(size, size))
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not tooltip.is_empty():
		result.tooltip_text = wrap_lines(tooltip)
		result.mouse_filter = Control.MOUSE_FILTER_PASS
	return result


## Godot's tooltips do not wrap lines by themselves.
static func wrap_lines(content: String, width: int = 52) -> String:
	var lines: Array[String] = []
	for source: String in content.split("\n"):
		var line: String = ""
		for word: String in source.split(" "):
			if line.length() + word.length() > width:
				lines.append(line)
				line = ""
			line += word if line.is_empty() else " " + word
		lines.append(line)
	return "\n".join(lines)


static func card_name(def: CardDef) -> String:
	return Localization.text(def.name_key()) + ("+" if def.is_upgraded else "")


## Text of a card outside combat.
static func card_text(def: CardDef, madness: int = 0) -> String:
	return Localization.text(def.text_key_at(madness), def.text_values_at(madness))


static func relic_tooltip(relic: RelicDef) -> String:
	return "%s\n%s" % [Localization.text(relic.name_key()),
			Localization.text(relic.text_key(), relic.text_values())]


## Colour of an object class: Safe green, Euclid amber, Keter red.
const CLASS_COLORS: Dictionary[String, Color] = {
	"safe": Color("8fd88a"), "euclid": Color("ffcf6a"), "keter": Color("ff7a6a"), "euclid_keter": Color("ffa56a")}


## "Class: Keter", with "(provisional)" for the game's own creatures.
static func class_name_of(def: EnemyDef) -> String:
	var key: String = "class.provisional" if def.provisional else "class.line"
	return Localization.text(key, {"class": Localization.text("class." + def.object_class)})


## Coloured pill with an enemy's object class.
static func class_chip(def: EnemyDef, font_size: int = 14) -> PanelContainer:
	var accent: Color = CLASS_COLORS.get(def.object_class, MUTED)
	return chip(class_name_of(def), accent.darkened(0.62), accent, font_size)


## An enemy's file: story and its own mechanics.
static func dossier(def: EnemyDef) -> String:
	var lines: Array[String] = [class_name_of(def), Localization.text("enemy.%s.lore" % def.id)]
	if not def.trait_id.is_empty():
		lines.append(Localization.text("trait.%s" % def.trait_id))
	for move: String in def.moves:
		for effect: Dictionary in def.moves[move]:
			if effect["type"] == "raise_dead":
				lines.append(Localization.text("dossier.raises_dead"))
	if def.containment > 0:
		lines.append(Localization.text("dossier.containable", {
			"amount": def.containment, "turns": def.ally_turns}))
	return "\n\n".join(lines)


## Page header: two-tone bold title, something optional beside it and
## "← Back" as a pill on the right.
static func page_header(first: String, second: String, back: Callable, extra: Control = null,
		title_size: int = 46) -> HBoxContainer:
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	var heading: Control = headline(first, second, title_size)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	if extra != null:
		extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(extra)
	var button: Button = shaped_button("←  " + Localization.text("ui.back"), back, CONTAINER_HIGH, TEXT,
			[999, 999, 999, 999], 44)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.name = "Back"
	header.add_child(button)
	return header


## Rounded card with the section name and a dot of its colour.
## Returns the card; its rows go in card.get_meta("rows").
static func section_card(title_text: String, accent: Color, radius: int = 32) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = pill_style(CONTAINER, radius)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", style)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	card.add_child(rows)
	if not title_text.is_empty():
		var heading: HBoxContainer = HBoxContainer.new()
		heading.add_theme_constant_override("separation", 10)
		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", pill_style(accent, 7))
		heading.add_child(dot)
		var label_node: Label = label(title_text, 15, accent)
		label_node.add_theme_font_override("font", heavy_font(0.8))
		label_node.add_theme_constant_override("outline_size", 0)
		heading.add_child(label_node)
		rows.add_child(heading)
	card.set_meta("rows", rows)
	return card


## Tile with a big number above its name.
static func stat_tile(value: String, caption: String, accent: Color) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = pill_style(CONTAINER_HIGH, 22)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	tile.add_theme_stylebox_override("panel", style)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", -4)
	tile.add_child(column)
	var number: Label = label(value, 30, accent)
	number.add_theme_font_override("font", heavy_font(0.9))
	number.add_theme_constant_override("outline_size", 0)
	column.add_child(number)
	var text: Label = label(caption, 13, Color("d8c2bf"))
	text.add_theme_constant_override("outline_size", 0)
	column.add_child(text)
	return tile


## Material confirmation dialog: rounded card over the darkened
## screen, with "Cancel" and the action button. Esc closes it.
static func confirm(parent: Control, title_text: String, body: String, action_text: String,
		action: Callable) -> Control:
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(0, 0, 0, 0.6)
	veil.z_index = 30
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	veil.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = pill_style(CONTAINER_HIGH, 36)
	style.set_content_margin_all(28)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 24
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = 380
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var heading: Label = label(title_text, 26, TEXT)
	heading.add_theme_font_override("font", heavy_font(0.9))
	heading.add_theme_constant_override("outline_size", 0)
	column.add_child(heading)
	column.add_child(paragraph(body, 380, 16, Color("d8c2bf")))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var cancel: Button = shaped_button(Localization.text("ui.cancel"), veil.queue_free, CONTAINER, TEXT,
			[999, 999, 999, 999], 44)
	cancel.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var escape: InputEventAction = InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	cancel.shortcut = Shortcut.new()
	cancel.shortcut.events = [escape]
	cancel.shortcut_in_tooltip = false
	buttons.add_child(cancel)
	var go: Button = make_primary(button(action_text, func() -> void:
		veil.queue_free()
		action.call(), Vector2(120, 44)))
	go.add_theme_font_override("font", heavy_font(0.5))
	buttons.add_child(go)
	cancel.grab_focus.call_deferred()
	veil.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed:
			veil.queue_free())
	card.gui_input.connect(func(event: InputEvent) -> void: card.accept_event())
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	if Fx.animations and not Settings.reduce_motion:
		veil.modulate.a = 0.0
		card.pivot_offset = Vector2(220, 100)
		card.scale = Vector2(0.9, 0.9)
		var tween: Tween = veil.create_tween().set_parallel()
		tween.tween_property(veil, "modulate:a", 1.0, 0.15)
		tween.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.sound("click")
	return veil


## Card listing changes, such as a version's news: a title, a subtitle, a
## scrolling bullet list, "Close" and an optional primary action.
static func news_dialog(parent: Control, title_text: String, subtitle: String, lines: Array[String],
		action_text: String = "", action: Callable = Callable()) -> Control:
	var veil: ColorRect = ColorRect.new()
	veil.name = "NewsDialog"
	veil.color = Color(0, 0, 0, 0.6)
	veil.z_index = 30
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	veil.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = pill_style(CONTAINER_HIGH, 36)
	style.corner_radius_top_right = 12
	style.set_content_margin_all(28)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 24
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = 520
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var heading: Label = label(title_text, 28, TEXT)
	heading.add_theme_font_override("font", heavy_font(0.9))
	heading.add_theme_constant_override("outline_size", 0)
	column.add_child(heading)
	if not subtitle.is_empty():
		var sub_row: HBoxContainer = HBoxContainer.new()
		sub_row.add_child(chip(subtitle, Color("3d3000"), Color("ffe08b"), 14))
		column.add_child(sub_row)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(520, mini(380, 40 + lines.size() * 64))
	column.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for line: String in lines:
		list.add_child(bullet(line, 490))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var close: Button = shaped_button(Localization.text("ui.close"), veil.queue_free, CONTAINER, TEXT,
			[999, 999, 999, 999], 44)
	close.name = "Close"
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var escape: InputEventAction = InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	close.shortcut = Shortcut.new()
	close.shortcut.events = [escape]
	close.shortcut_in_tooltip = false
	buttons.add_child(close)
	if not action_text.is_empty():
		var go: Button = make_primary(button(action_text, func() -> void:
			veil.queue_free()
			action.call(), Vector2(150, 44)))
		go.name = "Action"
		go.add_theme_font_override("font", heavy_font(0.5))
		buttons.add_child(go)
		go.grab_focus.call_deferred()
	else:
		close.grab_focus.call_deferred()
	veil.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed:
			veil.queue_free())
	if Fx.animations and not Settings.reduce_motion:
		veil.modulate.a = 0.0
		card.pivot_offset = Vector2(280, 200)
		card.scale = Vector2(0.92, 0.92)
		var tween: Tween = veil.create_tween().set_parallel()
		tween.tween_property(veil, "modulate:a", 1.0, 0.15)
		tween.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return veil


## A line of text with a small coloured dot in front.
static func bullet(content: String, width: float, color: Color = Color("d8c2bf"),
		dot_color: Color = PRIMARY) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	var dot: Panel = Panel.new()
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dot.add_theme_stylebox_override("panel", pill_style(dot_color, 4))
	var holder: MarginContainer = MarginContainer.new()
	holder.add_theme_constant_override("margin_top", 8)
	holder.add_child(dot)
	line.add_child(holder)
	var text: Label = paragraph(content, width, 15, color)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	return line
