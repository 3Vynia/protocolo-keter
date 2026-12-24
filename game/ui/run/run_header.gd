class_name RunHeader
extends HBoxContainer
## Top bar of the run: health, Sanity, supplies, relics and deck.

var _run: Run
var _screen: Control
## Numbers the bar showed last time: when they change, they count up to the new one.
var _shown: Dictionary[String, int] = {}


func setup(run: Run, screen: Control) -> void:
	_run = run
	_screen = screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 50
	add_theme_constant_override("separation", 14)
	refresh()


## Pill background behind the whole bar, as in the mockup.
func _draw() -> void:
	var style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER, 28)
	draw_style_box(style, Rect2(Vector2(-14, -4), size + Vector2(28, 8)))


func refresh() -> void:
	UiKit.clear(self)
	var player: Player = _run.player
	_wave("rest", "ui.hp_short", player.hp, player.max_hp, Color("ffb4a9"), Color("5c2a26"), "help.hp")
	_wave("sanity", "ui.sanity_short", player.sanity, Player.MAX_SANITY, Color("d6a3ff"), Color("3e2a57"), "help.sanity")
	var supplies: PanelContainer = UiKit.chip("", Color("4a3b00"), Color("ffe08b"), 15)
	supplies.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	supplies.tooltip_text = Localization.text("help.supplies")
	supplies.mouse_filter = Control.MOUSE_FILTER_PASS
	var supplies_row: HBoxContainer = HBoxContainer.new()
	supplies_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	supplies_row.add_child(UiKit.icon("supplies", 20))
	var amount: Label = (supplies.get_child(0) as Label)
	supplies.remove_child(amount)
	amount.text = str(_run.supplies)
	supplies_row.add_child(amount)
	supplies.add_child(supplies_row)
	add_child(supplies)
	_animate(amount, "supplies", _run.supplies, "%d")
	for relic: RelicDef in _run.relics:
		add_child(UiKit.icon(relic.id, 34, UiKit.relic_tooltip(relic)))
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spacer)
	var zone: Label = UiKit.label(Localization.text("zone.%d.name" % _run.zone), 15, Color("d8c2bf"))
	zone.add_theme_constant_override("outline_size", 0)
	add_child(zone)
	if _run.threat > 0:
		var level: PanelContainer = UiKit.chip(Localization.text("threat.chip", {"level": _run.threat}),
				Color("5c1712"), Color("ffb4a9"), 13)
		level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(level)
	# Grouped buttons: the ones at the ends are rounded on the outside.
	var group: HBoxContainer = HBoxContainer.new()
	group.add_theme_constant_override("separation", 3)
	group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(group)
	var items: Array = [[Localization.text("ui.deck", {"count": _run.deck.size()}), _show_deck],
			["?", func() -> void: HelpOverlay.open(_screen)]]
	var main: Main = _screen.get_parent() as Main
	if main != null:
		items.append([Localization.text("ui.options"), main.open_options])
		items.append([Localization.text("ui.menu"), main.leave_run])
	for i: int in items.size():
		var radii: Array[int] = [8, 8, 8, 8]
		if i == 0:
			radii = [20, 8, 8, 20]
		elif i == items.size() - 1:
			radii = [8, 20, 20, 8]
		var item: Array = items[i]
		var button: Button = UiKit.shaped_button(item[0] as String, item[1] as Callable,
				UiKit.CONTAINER_HIGH, UiKit.TEXT, radii, 38)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size", UiKit.font(14))
		group.add_child(button)


## Health or Sanity: name and number above a wavy bar.
func _wave(id: String, name_key: String, value: int, most: int, color: Color, track: Color,
		help_key: String) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.tooltip_text = Localization.text(help_key)
	box.add_theme_constant_override("separation", 1)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label: Label = UiKit.label(Localization.text(name_key), 13, UiKit.TEXT)
	name_label.add_theme_font_override("font", UiKit.heavy_font(0.6))
	name_label.add_theme_constant_override("outline_size", 0)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var pattern: String = "%d / " + str(most)
	var number: Label = UiKit.label(pattern % value, 13, color)
	number.add_theme_font_override("font", UiKit.heavy_font(0.6))
	number.add_theme_constant_override("outline_size", 0)
	top.add_child(number)
	box.add_child(top)
	var bar: WavyBar = WavyBar.new()
	bar.color = color
	bar.track = track
	bar.fraction = float(value) / maxf(most, 1)
	box.add_child(bar)
	add_child(box)
	_animate(number, id, value, pattern)


## If the number changed since last time, counts up to the new one with a bump.
func _animate(label: Label, icon_id: String, value: int, pattern: String) -> void:
	var before: int = _shown.get(icon_id, value)
	_shown[icon_id] = value
	if not Fx.animations or before == value:
		return
	label.pivot_offset = Vector2(0, 12)
	label.scale = Vector2(1.35, 1.35)
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_method(func(shown: float) -> void: label.text = pattern % roundi(shown),
			float(before), float(value), 0.6)
	tween.tween_property(label, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	label.modulate = Color(1.6, 1.6, 1.6) if value > before else Color(1.6, 0.6, 0.6)
	tween.tween_property(label, "modulate", Color.WHITE, 0.6)


func _show_deck() -> void:
	CardPicker.open(_screen, _run, Localization.text("ui.your_deck"))
