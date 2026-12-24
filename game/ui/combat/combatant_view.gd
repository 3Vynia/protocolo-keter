class_name CombatantView
extends VBoxContainer
## Player or enemy: intent, animated figure, health, Block and statuses.

signal clicked

const FIGURE_SIZE: Vector2 = Vector2(204, 222)
## For an enemy that is on its own.
const LARGE_FIGURE_SIZE: Vector2 = Vector2(234, 254)
const INTENT_KINDS: Array[String] = [
	"attack", "defend", "buff", "debuff", "sanity", "breach", "summon"]


## Colour of each intent kind; depends on the chosen palette.
static func intent_color(kind: String) -> Color:
	match kind:
		"attack":
			return UiKit.BLOOD
		"defend":
			return UiKit.BLOCK
		"buff":
			return UiKit.GOLD
		"breach", "summon":
			return UiKit.ALARM
	return UiKit.MIND

var combatant: Combatant
var _size: Vector2 = FIGURE_SIZE
var _intent: VBoxContainer = VBoxContainer.new()
var _holder: Control = Control.new()
var _figure: Control
var _material: ShaderMaterial = ShaderMaterial.new()
var _marker: Panel = Panel.new()
var _hp_bar: ProgressBar = ProgressBar.new()
var _hp_label: Label = UiKit.label("", 13)
var _block: HBoxContainer = HBoxContainer.new()
var _block_label: Label = UiKit.label("", 16, Color("00315d"))
var _extra: Label = UiKit.label("", 13, UiKit.MIND)
var _statuses: HBoxContainer = HBoxContainer.new()


func setup(who: Combatant, display_name: String, art_folder: String, art_id: String,
		large: bool = false) -> void:
	combatant = who
	_size = LARGE_FIGURE_SIZE if large else FIGURE_SIZE
	custom_minimum_size.x = _size.x
	size_flags_vertical = Control.SIZE_SHRINK_END
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("separation", 2)

	_intent.alignment = BoxContainer.ALIGNMENT_END
	_intent.custom_minimum_size.y = 48
	_intent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent.add_theme_constant_override("separation", 4)
	add_child(_intent)

	_holder.custom_minimum_size = _size
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring: StyleBoxFlat = UiKit.pill_style(Color(UiKit.GOLD, 0.08), 40)
	ring.border_color = UiKit.GOLD
	ring.set_border_width_all(3)
	ring.shadow_color = Color(UiKit.GOLD, 0.25)
	_marker.add_theme_stylebox_override("panel", ring)
	_holder.add_child(_marker)
	_figure = UiKit.art(art_folder, art_id, Color("4d2530"), _size)
	_figure.size = _size
	_figure.pivot_offset = Vector2(_size.x / 2.0, _size.y)
	_material.shader = load("res://ui/fx/figure.gdshader") as Shader
	_material.set_shader_parameter("phase", who.id.hash() % 100 / 7.0)
	# A parameter with no initial value cannot be animated.
	for parameter: String in ["flash", "dissolve", "freeze"]:
		_material.set_shader_parameter(parameter, 0.0)
	_figure.material = _material
	_holder.add_child(_figure)
	set_highlighted(false)

	var title: Label = UiKit.label(display_name, 15)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	_build_bars(who)
	show_values(who.hp, who.block, false)


func _build_bars(who: Combatant) -> void:
	_hp_bar.max_value = who.max_hp
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size.y = 20
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Pill bar, with no outline, over the tonal container.
	var fill: StyleBoxFlat = UiKit.pill_style(Color("ffb4a9"), 10)
	fill.set_content_margin_all(0)
	var back: StyleBoxFlat = UiKit.pill_style(Color("3d2422"), 10)
	back.set_content_margin_all(0)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	_hp_bar.add_theme_stylebox_override("background", back)
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_bar.add_child(_hp_label)
	add_child(_hp_bar)

	_extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extra.custom_minimum_size.y = 19
	add_child(_extra)
	# Block and statuses share a line, so nothing jumps around.
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size.y = 28
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	# Block: a number in a rounded blue square.
	_block.mouse_filter = Control.MOUSE_FILTER_PASS
	_block.tooltip_text = Localization.text("keyword.block.desc")
	var badge: PanelContainer = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style: StyleBoxFlat = UiKit.pill_style(Color("a3c9ff"), 10)
	badge_style.content_margin_left = 9
	badge_style.content_margin_right = 9
	badge_style.content_margin_top = 2
	badge_style.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", badge_style)
	_block_label.add_theme_font_override("font", UiKit.heavy_font(0.9))
	_block_label.add_theme_constant_override("outline_size", 0)
	badge.add_child(_block_label)
	_block.add_child(badge)
	row.add_child(_block)
	_statuses.add_theme_constant_override("separation", 5)
	_statuses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_statuses)


## Point on screen where effects appear.
func center() -> Vector2:
	return _holder.global_position + _size * Vector2(0.5, 0.5)


func show_values(hp: int, block: int, animated: bool = true) -> void:
	_hp_label.text = Localization.text("combat.hp", {"hp": hp, "max": combatant.max_hp})
	if animated and Fx.animations and is_inside_tree():
		create_tween().tween_property(_hp_bar, "value", hp, 0.25).set_ease(Tween.EASE_OUT)
	else:
		_hp_bar.value = hp
	_block.visible = block > 0
	_block_label.text = str(block)


## extra is a line of each participant's own: Sanity or Containment.
func refresh(extra: String, intent: Dictionary = {}) -> void:
	_extra.text = extra
	show_values(combatant.hp, combatant.block)
	UiKit.clear(_statuses)
	var current: Dictionary[String, int] = combatant.statuses()
	for status: String in current:
		# Each status in a pill with its icon and number.
		var chip: PanelContainer = UiKit.chip("", UiKit.CONTAINER_HIGH, Color("ffe08b"), 13)
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = "%s %d\n%s" % [Localization.text("status." + status), current[status],
				Localization.text("status.%s.desc" % status)]
		var inside: HBoxContainer = HBoxContainer.new()
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_theme_constant_override("separation", 2)
		inside.add_child(UiKit.icon(status, 18))
		var number: Label = UiKit.label(str(current[status]), 13, Color("ffe08b"))
		number.add_theme_constant_override("outline_size", 0)
		inside.add_child(number)
		chip.get_child(0).queue_free()
		chip.add_child(inside)
		_statuses.add_child(chip)

	UiKit.clear(_intent)
	if intent.is_empty() or not combatant.is_alive():
		return
	var kinds: Array[String] = intent["kinds"]
	var values: Dictionary = intent.duplicate()
	if intent["hidden"]:
		values["damage"] = "??"
	# A single small pill: one icon per intent, and the number only for attacks.
	# The full text shows on hover.
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_PASS
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var main_color: Color = intent_color(kinds[0]) if not kinds.is_empty() else UiKit.MUTED
	var pill_style: StyleBoxFlat = UiKit.pill_style(Color(main_color.darkened(0.75), 0.92), UiKit.PILL)
	pill_style.content_margin_left = 4
	pill_style.content_margin_right = 10
	pill_style.content_margin_top = 3
	pill_style.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", pill_style)
	var line: HBoxContainer = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 4)
	pill.add_child(line)
	var help: Array[String] = []
	for kind: String in kinds:
		var key: String = "intent.mad." if intent["madness"] > 0 else "intent."
		key += "attack_times" if kind == "attack" and intent["times"] > 1 else kind
		help.append(Localization.text(key, values))
		var color: Color = intent_color(kind)
		var dot: PanelContainer = PanelContainer.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot_style: StyleBoxFlat = UiKit.pill_style(color.lightened(0.35), UiKit.PILL)
		dot_style.set_content_margin_all(1)
		dot.add_theme_stylebox_override("panel", dot_style)
		dot.add_child(UiKit.icon(kind, 22))
		line.add_child(dot)
		if kind == "attack":
			var amount: String = str(values["damage"])
			if intent["times"] > 1:
				amount += "×%d" % intent["times"]
			var text: Label = UiKit.label(amount, 15, color.lightened(0.45))
			text.add_theme_font_override("font", UiKit.heavy_font(0.8))
			text.add_theme_constant_override("outline_size", 0)
			line.add_child(text)
	pill.tooltip_text = "\n".join(help)
	_intent.add_child(pill)


func set_highlighted(highlighted: bool) -> void:
	_marker.visible = highlighted


func set_frozen(frozen: bool) -> void:
	_material.set_shader_parameter("freeze", 1.0 if frozen else 0.0)
	_material.set_shader_parameter("sway", 0.0 if frozen else 1.0)


func hide_intent() -> void:
	UiKit.clear(_intent)


func play_hit(strength: float) -> void:
	if not Fx.animations:
		return
	_material.set_shader_parameter("flash", 0.9)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_material, "shader_parameter/flash", 0.0, 0.28)
	var push: float = clampf(strength, 5.0, 26.0) * (-1.0 if combatant is Player else 1.0)
	_figure.position.x = push
	_figure.rotation = push * 0.006
	tween.tween_property(_figure, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC) \
			.set_ease(Tween.EASE_OUT)
	tween.tween_property(_figure, "rotation", 0.0, 0.3)


## Lunge towards the opponent.
func play_lunge() -> void:
	if not Fx.animations:
		return
	var direction: float = 1.0 if combatant is Player else -1.0
	var tween: Tween = create_tween()
	tween.tween_property(_figure, "position:x", -14.0 * direction, 0.1)
	tween.tween_property(_figure, "position:x", 46.0 * direction, 0.09).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_figure, "scale", Vector2.ONE * 1.1, 0.09)
	tween.tween_property(_figure, "position:x", 0.0, 0.25).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_figure, "scale", Vector2.ONE, 0.25)


func play_pulse(color: Color) -> void:
	if not Fx.animations:
		return
	_figure.modulate = color.lightened(0.4)
	_figure.scale = Vector2.ONE * 1.06
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_figure, "modulate", Color.WHITE, 0.35)
	tween.tween_property(_figure, "scale", Vector2.ONE, 0.35)


func play_death() -> void:
	hide_intent()
	if not Fx.animations:
		return
	create_tween().tween_property(_material, "shader_parameter/dissolve", 1.0, 0.75)


func play_contained() -> void:
	hide_intent()
	if not Fx.animations:
		return
	set_frozen(true)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_figure, "scale", Vector2(0.1, 0.1), 0.6).set_ease(Tween.EASE_IN)
	tween.tween_property(_figure, "modulate:a", 0.0, 0.6)


func play_arrival() -> void:
	if not Fx.animations:
		return
	_figure.modulate = Color(0, 0, 0, 0)
	create_tween().tween_property(_figure, "modulate", Color.WHITE, 0.7)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		clicked.emit()
