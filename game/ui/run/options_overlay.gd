class_name OptionsOverlay
extends ColorRect
## Options, available from the title screen and during a run, as a Material
## Expressive settings page: section cards, switches, segmented
## selectors and stepped volume. Every change is applied and saved at once.

signal closed

## Name of each language in its own language.
const WIDTH: float = 720.0
## Width of each column when the window is wide enough for two.
const HALF_WIDTH: float = 560.0

var _profile: Profile
var _column: VBoxContainer
## Column where the next card goes.
var _target: VBoxContainer
## Control that changes each option, by key (for the tests: pressing it once
## does what it used to: moves to the next value).
var buttons: Dictionary[String, Button] = {}
## Status line of the update check, refreshed when it finishes.
var update_label: Label
var _checker: UpdateChecker


static func open(parent: Control, profile: Profile) -> OptionsOverlay:
	var overlay: OptionsOverlay = OptionsOverlay.new()
	overlay._profile = profile
	overlay.color = UiKit.SURFACE
	overlay.z_index = 18
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# If it does not fit (short window or large text), the page scrolls.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	center.add_child(margin)
	overlay._column = VBoxContainer.new()
	overlay._column.custom_minimum_size.x = WIDTH
	overlay._column.add_theme_constant_override("separation", 14)
	margin.add_child(overlay._column)
	overlay._fill()
	if Fx.animations and not Settings.reduce_motion:
		overlay.modulate.a = 0.0
		var tween: Tween = overlay.create_tween().set_parallel()
		tween.tween_property(overlay, "modulate:a", 1.0, 0.2)
		margin.pivot_offset = Vector2(overlay._column.custom_minimum_size.x / 2, 0)
		margin.scale = Vector2(0.97, 0.97)
		tween.tween_property(margin, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return overlay


func _fill() -> void:
	UiKit.clear(_column)
	buttons.clear()
	# Header: two-tone title and "Back" as a pill.
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_column.add_child(header)
	var title: Control = UiKit.headline(Localization.text("options.title"), "", 46)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back: Button = UiKit.shaped_button("←  " + Localization.text("ui.back"), close,
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buttons["back"] = back
	header.add_child(back)
	# In wide windows, two columns of cards; in narrow ones, one.
	var wide: bool = get_viewport_rect().size.x >= HALF_WIDTH * 2 + 80
	_column.custom_minimum_size.x = HALF_WIDTH * 2 + 16 if wide else WIDTH
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	_column.add_child(columns)
	var left: VBoxContainer = VBoxContainer.new()
	var right: VBoxContainer = VBoxContainer.new()
	for side: VBoxContainer in [left, right]:
		side.add_theme_constant_override("separation", 14)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(side)
	_target = left

	var general: VBoxContainer = _section("options.section.general", Color("ffb4a9"))
	var codes: Array[String] = Localization.available()
	codes.sort()
	var language: String = Localization.choose(TranslationServer.get_locale())
	var names: Array[String] = []
	for code: String in codes:
		names.append(Localization.native_name(code))
	_language_choices(general, names, codes.find(language),
			func(index: int) -> void: _set_language(codes[index]))
	if not OS.has_feature("web"):
		_switch(general, "fullscreen", "options.label.fullscreen", "", Settings.fullscreen,
				func() -> void: Settings.fullscreen = not Settings.fullscreen)

	var access: VBoxContainer = _section("options.section.accessibility", Color("a3c9ff"))
	_segmented(access, "text_size", "options.label.text_size",
			_texts("options.choice.text_size", Settings.TEXT_SIZES.size()), Settings.text_size,
			func(index: int) -> void: Settings.text_size = index)
	_switch(access, "colorblind", "options.label.colorblind", "options.hint.colorblind", Settings.colorblind,
			func() -> void: Settings.colorblind = not Settings.colorblind)
	_switch(access, "reduce_motion", "options.label.reduce_motion", "options.hint.reduce_motion",
			Settings.reduce_motion, func() -> void: Settings.reduce_motion = not Settings.reduce_motion)

	if wide:
		_target = right
	var combat: VBoxContainer = _section("options.section.combat", Color("e8c349"))
	_segmented(combat, "combat_speed", "options.label.combat_speed",
			_texts("options.choice.combat_speed", Settings.COMBAT_SPEEDS.size()), Settings.combat_speed,
			func(index: int) -> void: Settings.combat_speed = index)

	var sound: VBoxContainer = _section("options.section.sound", Color("a8d59e"))
	_volume(sound, "effects_volume", "options.label.effects_volume", Settings.effects_volume,
			func(steps: int) -> void: Settings.effects_volume = steps)
	_volume(sound, "ambient_volume", "options.label.ambient_volume", Settings.ambient_volume,
			func(steps: int) -> void: Settings.ambient_volume = steps)

	var keys: VBoxContainer = _section("options.section.keys", Color("d8c2bf"))
	var help: Label = UiKit.paragraph(Localization.text("options.keys"), (HALF_WIDTH if wide else WIDTH) - 60, 15,
			Color("d8c2bf"))
	keys.add_child(help)
	_info(HALF_WIDTH if wide else WIDTH)
	back.grab_focus.call_deferred()


## Info: this version, updates and every version's changes.
func _info(width: float) -> void:
	var info: VBoxContainer = _section("options.section.info", Color("ffe08b"))
	var version_row: HBoxContainer = _row(info, "options.label.version", "")
	version_row.add_child(UiKit.chip(Changelog.current_version(), Color("3d3000"), Color("ffe08b"), 15))
	if UpdateChecker.supported():
		_switch(info, "check_updates", "options.label.check_updates", "options.hint.check_updates",
				Settings.check_updates, func() -> void: Settings.check_updates = not Settings.check_updates)
		var status_row: HBoxContainer = HBoxContainer.new()
		status_row.add_theme_constant_override("separation", 12)
		info.add_child(status_row)
		update_label = UiKit.label("", 15, Color("d8c2bf"))
		update_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		update_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		update_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status_row.add_child(update_label)
		var action: Button = UiKit.shaped_button("", _update_action, UiKit.CONTAINER_HIGH, UiKit.TEXT,
				[999, 999, 999, 999], 40)
		action.alignment = HORIZONTAL_ALIGNMENT_CENTER
		buttons["update"] = action
		status_row.add_child(action)
		_show_update_state()
	else:
		info.add_child(UiKit.paragraph(Localization.text("update.web"), width - 60, 15, Color("d8c2bf")))
	var history: Label = UiKit.label(Localization.text("options.label.history"), 16, UiKit.TEXT)
	history.add_theme_font_override("font", UiKit.heavy_font(0.6))
	info.add_child(history)
	var errors: Array[String] = []
	for item: Dictionary in Changelog.load_file(errors).entries:
		var heading: HBoxContainer = HBoxContainer.new()
		heading.add_theme_constant_override("separation", 10)
		var current: bool = item["version"] == Changelog.current_version()
		heading.add_child(UiKit.chip(str(item["version"]), UiKit.PRIMARY if current else UiKit.CONTAINER_HIGH,
				UiKit.ON_PRIMARY if current else UiKit.TEXT, 14))
		var date: Label = UiKit.label(str(item.get("date", "")), 13, UiKit.MUTED)
		date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		heading.add_child(date)
		info.add_child(heading)
		for line: String in Changelog.changes(item, Localization.current()):
			info.add_child(UiKit.bullet(line, width - 90))


func _show_update_state() -> void:
	if update_label == null or not is_instance_valid(update_label):
		return
	var action: Button = buttons["update"]
	var key: String = "update.idle"
	var action_key: String = "update.check_now"
	match UpdateChecker.state:
		UpdateChecker.State.CHECKING:
			key = "update.checking"
		UpdateChecker.State.LATEST:
			key = "update.latest"
		UpdateChecker.State.AVAILABLE:
			key = "update.available"
			action_key = "update.download"
		UpdateChecker.State.FAILED:
			key = "update.failed"
	update_label.text = Localization.text(key, {"version": UpdateChecker.latest_version})
	action.text = Localization.text(action_key)
	action.disabled = UpdateChecker.state == UpdateChecker.State.CHECKING


func _update_action() -> void:
	if UpdateChecker.state == UpdateChecker.State.AVAILABLE:
		OS.shell_open(UpdateChecker.download_url)
		return
	if _checker == null:
		_checker = UpdateChecker.new()
		add_child(_checker)
		_checker.finished.connect(_show_update_state)
	_checker.check()
	_show_update_state()


## Rounded card with the section name in its colour.
func _section(title_key: String, accent: Color) -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER, 32)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 18
	style.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", style)
	_target.add_child(card)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	card.add_child(rows)
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	var dot: Panel = Panel.new()
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", UiKit.pill_style(accent, 7))
	heading.add_child(dot)
	var label: Label = UiKit.label(Localization.text(title_key), 15, accent)
	label.add_theme_font_override("font", UiKit.heavy_font(0.8))
	label.add_theme_constant_override("outline_size", 0)
	heading.add_child(label)
	rows.add_child(heading)
	return rows


## Row with the name (and optional help) on the left and the control on the right.
func _row(rows: VBoxContainer, label_key: String, hint_key: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.custom_minimum_size.x = 110
	texts.add_theme_constant_override("separation", 0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	var label: Label = UiKit.label(Localization.text(label_key), 17, UiKit.TEXT)
	label.add_theme_font_override("font", UiKit.heavy_font(0.5))
	label.add_theme_constant_override("outline_size", 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(label)
	if not hint_key.is_empty():
		var hint: Label = UiKit.label(Localization.text(hint_key), 13, Color("bba9a5"))
		hint.add_theme_constant_override("outline_size", 0)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(hint)
	row.add_child(texts)
	rows.add_child(row)
	return row


func _switch(rows: VBoxContainer, key: String, label_key: String, hint_key: String, on: bool,
		change: Callable) -> void:
	var row: HBoxContainer = _row(rows, label_key, hint_key)
	var toggle: Toggle = Toggle.new()
	toggle.on = on
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggle.pressed.connect(func() -> void:
		Fx.sound("click")
		change.call()
		_changed())
	buttons[key] = toggle
	row.add_child(toggle)


## Segmented selector: joined pills; the chosen one pink with a mark.
## Pressing buttons[key] moves to the next option.
func _segmented(rows: VBoxContainer, key: String, label_key: String, choices: Array[String],
		current: int, choose: Callable) -> void:
	var row: HBoxContainer = _row(rows, label_key, "")
	var group: HBoxContainer = HBoxContainer.new()
	group.add_theme_constant_override("separation", 3)
	group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(group)
	for i: int in choices.size():
		var radii: Array[int] = [8, 8, 8, 8]
		if i == 0:
			radii = [999, 8, 8, 999]
		if i == choices.size() - 1:
			radii = [radii[0], 999, 999, radii[3]]
		var chosen: bool = i == current
		var text: String = ("✓  " if chosen else "") + choices[i]
		var segment: Button = UiKit.shaped_button(text, func() -> void:
			Fx.sound("click")
			choose.call(i)
			_changed(), UiKit.PRIMARY if chosen else UiKit.CONTAINER_HIGH,
			UiKit.ON_PRIMARY if chosen else UiKit.TEXT, radii, 40)
		segment.alignment = HORIZONTAL_ALIGNMENT_CENTER
		segment.add_theme_font_size_override("font_size", UiKit.font(14))
		if chosen:
			segment.add_theme_font_override("font", UiKit.heavy_font(0.5))
		group.add_child(segment)
		if i == (current + 1) % choices.size():
			buttons[key] = segment


## Languages: one pill per language under the label, wrapping to the next
## line when they do not fit. This works for any number of languages.
## Pressing buttons["language"] switches to the next language, like a selector.
func _language_choices(rows: VBoxContainer, choices: Array[String], current: int,
		choose: Callable) -> void:
	var row: HBoxContainer = _row(rows, "options.label.language", "")
	(row.get_child(0) as Control).size_flags_horizontal = Control.SIZE_FILL
	var flow: HFlowContainer = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.alignment = FlowContainer.ALIGNMENT_END
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	row.add_child(flow)
	for i: int in choices.size():
		var chosen: bool = i == current
		var pill: Button = UiKit.shaped_button(("✓  " if chosen else "") + choices[i],
			func() -> void:
				Fx.sound("click")
				choose.call(i)
				_changed(), UiKit.PRIMARY if chosen else UiKit.CONTAINER_HIGH,
			UiKit.ON_PRIMARY if chosen else UiKit.TEXT, [999, 999, 999, 999], 40)
		pill.alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill.add_theme_font_size_override("font_size", UiKit.font(14))
		if chosen:
			pill.add_theme_font_override("font", UiKit.heavy_font(0.5))
		flow.add_child(pill)
		if i == (current + 1) % choices.size():
			buttons["language"] = pill


## Volume: ten bars that grow from left to right, with the number beside them.
## Pressing buttons[key] raises it two steps (and from the maximum goes back to zero).
func _volume(rows: VBoxContainer, key: String, label_key: String, steps: int, change: Callable) -> void:
	var row: HBoxContainer = _row(rows, label_key, "")
	var bars: HBoxContainer = HBoxContainer.new()
	bars.add_theme_constant_override("separation", 3)
	bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bars)
	var mute: Button = UiKit.shaped_button("0", func() -> void:
		change.call(0)
		_changed(), UiKit.CONTAINER_HIGH if steps > 0 else UiKit.PRIMARY,
		UiKit.TEXT if steps > 0 else UiKit.ON_PRIMARY, [999, 999, 999, 999], 34)
	mute.alignment = HORIZONTAL_ALIGNMENT_CENTER
	mute.tooltip_text = "0%"
	bars.add_child(mute)
	for level: int in range(1, Settings.VOLUME_STEPS + 1):
		var bar: Button = Button.new()
		bar.custom_minimum_size = Vector2(14, 12 + level * 2.4)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		bar.tooltip_text = "%d%%" % (level * 100 / Settings.VOLUME_STEPS)
		var lit: bool = level <= steps
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var style: StyleBoxFlat = UiKit.pill_style(Color("a8d59e") if lit else UiKit.CONTAINER_HIGH, 6)
			if state == "hover":
				style.bg_color = style.bg_color.lightened(0.15)
			if state == "focus":
				bar.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			else:
				bar.add_theme_stylebox_override(state, style)
		bar.pressed.connect(func() -> void:
			Fx.sound("click")
			change.call(level)
			_changed())
		bars.add_child(bar)
		if level == _next_volume(steps):
			buttons[key] = bar
	if _next_volume(steps) == 0:
		buttons[key] = mute
	var value: Label = UiKit.label("%d%%" % (steps * 100 / Settings.VOLUME_STEPS), 15, Color("a8d59e"))
	value.add_theme_font_override("font", UiKit.heavy_font(0.6))
	value.add_theme_constant_override("outline_size", 0)
	value.custom_minimum_size.x = 52
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bars.add_child(value)


func _changed() -> void:
	Settings.apply()
	if _profile != null:
		Settings.save_to(_profile)
	_fill()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _set_language(code: String) -> void:
	TranslationServer.set_locale(code)
	if _profile != null:
		_profile.language = Localization.choose(TranslationServer.get_locale())


static func _texts(prefix: String, count: int) -> Array[String]:
	var result: Array[String] = []
	for i: int in count:
		result.append(Localization.text("%s.%d" % [prefix, i]))
	return result


static func _next_volume(steps: int) -> int:
	return 0 if steps >= Settings.VOLUME_STEPS else mini(steps + 2, Settings.VOLUME_STEPS)


## Material switch: a pill track and a sliding circle.
class Toggle:
	extends Button
	var on: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(60, 34)
		focus_mode = Control.FOCUS_ALL
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var track: Rect2 = Rect2(Vector2(0, (size.y - 32) / 2), Vector2(size.x, 32))
		var style: StyleBoxFlat = UiKit.pill_style(UiKit.PRIMARY if on else UiKit.CONTAINER_HIGH, 16)
		if not on:
			style.border_color = Color("a08c8a")
			style.set_border_width_all(2)
		if is_hovered():
			style.bg_color = style.bg_color.lightened(0.1)
		draw_style_box(style, track)
		var radius: float = 12.0 if on else 8.0
		var x: float = track.end.x - 16 if on else track.position.x + 16
		draw_circle(Vector2(x, track.get_center().y), radius, UiKit.ON_PRIMARY if on else Color("a08c8a"))
		if on:
			# Mark inside the circle.
			var c: Vector2 = Vector2(x, track.get_center().y)
			draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5, -4)]),
					UiKit.PRIMARY, 2.5, true)
