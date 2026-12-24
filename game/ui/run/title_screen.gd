class_name TitleScreen
extends Screen
## Title screen.

signal start_pressed
signal continue_pressed
signal records_pressed
signal options_pressed
signal archive_pressed
signal language_changed

var start_button: Button
var continue_button: Button
## Banner shown when a newer version is out. Null until then.
var update_banner: Control
var _column: VBoxContainer
var _open_news: Callable = Callable()


func setup(can_continue: bool = false) -> void:
	build("title", 1.0)
	# As in the mockup: the menu in a rounded panel on the left and the
	# Guardian in a rounded frame on the right.
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)
	row.add_child(_menu_panel(can_continue))
	row.add_child(_guardian_frame())
	Fx.sound("swell", -8.0)


## Shows a banner at the top of the menu: a newer version, "What's new" and
## "Update".
func show_update(version: String, news: Array[String], url: String) -> void:
	if update_banner != null or _column == null:
		return
	var banner: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.pill_style(Color("ffe08b"), 22)
	style.corner_radius_top_left = 8
	style.content_margin_left = 18
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	banner.add_theme_stylebox_override("panel", style)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	banner.add_child(line)
	var text: Label = UiKit.label(Localization.text("update.available", {"version": version}), 15, Color("3d3000"))
	text.add_theme_font_override("font", UiKit.heavy_font(0.6))
	text.add_theme_constant_override("outline_size", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(text)
	var lines: Array[String] = news.duplicate()
	if lines.is_empty():
		lines.append(Localization.text("update.no_news"))
	var open_news: Callable = func() -> void:
		UiKit.news_dialog(self, Localization.text("update.news_title"), version, lines,
				Localization.text("update.download"), func() -> void: OS.shell_open(url))
	_open_news = open_news
	var more: Button = UiKit.shaped_button(Localization.text("update.whats_new"), open_news,
			Color("3d3000"), Color("ffe08b"), [999, 999, 999, 999], 36)
	more.name = "WhatsNew"
	line.add_child(more)
	_column.add_child(banner)
	_column.move_child(banner, 0)
	update_banner = banner
	if Fx.animations and not Settings.reduce_motion:
		banner.modulate.a = 0.0
		create_tween().tween_property(banner, "modulate:a", 1.0, 0.4)


## Opens the newer version's news card (after show_update).
func open_update_news() -> void:
	if _open_news.is_valid():
		_open_news.call()


func _menu_panel(can_continue: bool) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 500
	panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER, 48)
	style.content_margin_left = 38
	style.content_margin_right = 38
	style.content_margin_top = 40
	style.content_margin_bottom = 34
	panel.add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# If the window is short, the content shrinks just enough to fit.
	var fit: FitBox = FitBox.new()
	fit.align_left = true
	panel.add_child(fit)
	fit.add_child(column)
	_column = column
	column.add_child(_brand_row())
	var words: PackedStringArray = Localization.text("app.title").capitalize().rsplit(" ", true, 1)
	column.add_child(UiKit.headline(words[0], words[1] if words.size() > 1 else "", 80, true))
	column.add_child(UiKit.paragraph(Localization.text("app.tagline"), 420, 18, Color("d8c2bf")))
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 28
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	var main_action: Callable = func() -> void:
		if can_continue:
			continue_pressed.emit()
		else:
			start_pressed.emit()
	var primary: Button = UiKit.make_primary(UiKit.button(
			Localization.text("ui.continue_run" if can_continue else "ui.start"), main_action, Vector2(0, 64)))
	primary.alignment = HORIZONTAL_ALIGNMENT_LEFT
	primary.add_theme_font_size_override("font_size", UiKit.font(21))
	primary.add_theme_font_override("font", UiKit.heavy_font(0.6))
	column.add_child(primary)
	if can_continue:
		continue_button = primary
		start_button = UiKit.shaped_button(Localization.text("ui.new_run"), func() -> void: start_pressed.emit(),
				UiKit.SECONDARY, Color("ffdad5"), [999, 999, 999, 999], 54)
		start_button.add_theme_font_size_override("font_size", UiKit.font(18))
		start_button.add_theme_font_override("font", UiKit.heavy_font(0.4))
		column.add_child(start_button)
	else:
		start_button = primary
	primary.grab_focus.call_deferred()
	# Two-column grid; each button with a different corner.
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	var corners: Array = [[28, 28, 10, 28], [28, 28, 28, 10], [28, 10, 28, 28], [10, 28, 28, 28]]
	var actions: Array = [["ui.records_short", func() -> void: records_pressed.emit()],
			["ui.how_to_play", func() -> void: HelpOverlay.open(self)],
			["ui.archive", func() -> void: archive_pressed.emit()],
			["ui.options", func() -> void: options_pressed.emit()]]
	for i: int in actions.size():
		var radii: Array[int] = []
		radii.assign(corners[i] as Array)
		var action: Array = actions[i]
		var item: Button = UiKit.shaped_button(Localization.text(action[0] as String), action[1] as Callable,
				UiKit.CONTAINER_HIGH, UiKit.TEXT, radii, 48)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.clip_text = true
		grid.add_child(item)
	if not OS.has_feature("web"):
		# Quit: an outline-only pill, full width.
		var quit: Button = UiKit.shaped_button(Localization.text("ui.quit"), func() -> void:
			UiKit.confirm(self, Localization.text("quit.title"), Localization.text("quit.body"),
					Localization.text("ui.quit"), func() -> void: get_tree().quit()),
				Color.TRANSPARENT, Color("d8c2bf"), [999, 999, 999, 999], 44)
		quit.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for state: String in ["normal", "hover", "pressed"]:
			var outline: StyleBoxFlat = (quit.get_theme_stylebox(state) as StyleBoxFlat).duplicate()
			outline.border_color = Color("a08c8a")
			outline.set_border_width_all(2)
			if state != "normal":
				outline.bg_color = Color(1, 1, 1, 0.06)
			quit.add_theme_stylebox_override(state, outline)
		column.add_child(quit)
	stagger(column.get_children())
	return panel


## Right-hand frame with the animated Guardian, two pills at the top and the credit at the bottom.
func _guardian_frame() -> Control:
	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask: StyleBoxFlat = UiKit.pill_style(Color.BLACK, 48)
	mask.corner_radius_bottom_left = 160
	mask.set_content_margin_all(0)
	frame.add_theme_stylebox_override("panel", mask)
	frame.add_child(TitleBackdrop.new())
	# Darkens the bottom so the credit can be read.
	var shade: TextureRect = TextureRect.new()
	var fade: GradientTexture2D = GradientTexture2D.new()
	fade.fill_from = Vector2(0, 1)
	fade.fill_to = Vector2(0, 0)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.35])
	fade.gradient.colors = PackedColorArray([Color(0.1, 0.067, 0.063, 0.85), Color(0.1, 0.067, 0.063, 0)])
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(shade)
	var overlay: MarginContainer = MarginContainer.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["top", "right", "bottom"]:
		overlay.add_theme_constant_override("margin_" + side, 28)
	overlay.add_theme_constant_override("margin_left", 150)
	frame.add_child(overlay)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(layout)
	var chips: HBoxContainer = HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_theme_constant_override("separation", 10)
	chips.add_child(UiKit.chip("● " + Localization.text("title.breach"), Color(0.1, 0.067, 0.063, 0.7), Color("ffdad5"), 14))
	chips.add_child(UiKit.chip(Localization.text("title.site"), Color(0.1, 0.067, 0.063, 0.7), Color("d8c2bf"), 14))
	layout.add_child(chips)
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(spacer)
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 20)
	layout.add_child(bottom)
	var credit: VBoxContainer = VBoxContainer.new()
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credit.add_theme_constant_override("separation", 4)
	# SCP-001 is the Foundation's most secret file: its number, name and class
	# stay redacted here.
	var number: Label = UiKit.label("SCP-" + "\u2588".repeat(3), 30, Color("ffe08b"))
	number.add_theme_font_override("font", UiKit.heavy_font(0.9))
	number.add_theme_constant_override("outline_size", 0)
	credit.add_child(number)
	var name_label: Label = UiKit.label(Localization.text("title.redacted"), 16, UiKit.TEXT)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.add_child(name_label)
	credit.add_child(UiKit.label(Localization.text("title.clearance"), 12, Color("d8c2bf")))
	bottom.add_child(credit)
	var disclaimer: Label = UiKit.label(Localization.text("app.disclaimer"), 12, Color("d8c2bf"))
	disclaimer.custom_minimum_size.x = 240
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	disclaimer.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(disclaimer)
	return frame


## Logo inside a pink shape with different corners, and the motto in a pill.
func _brand_row() -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)
	# The logo sits on a Material shape that keeps turning into the next one.
	var badge: Control = Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(68, 68)
	var shape: LoadingIndicator = LoadingIndicator.new()
	shape.fill = UiKit.PRIMARY
	shape.slow = true
	badge.add_child(shape)
	shape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo: Control = UiKit.art("brand", "scp_logo", UiKit.PRIMARY, Vector2(44, 44))
	logo.modulate = Color(0.25, 0.05, 0.05)
	logo.position = Vector2(12, 12)
	logo.size = Vector2(44, 44)
	badge.add_child(logo)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(badge)
	var motto: PanelContainer = UiKit.chip(Localization.text("title.motto"), UiKit.SECONDARY, Color("ffdad5"), 14)
	motto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(motto)
	return line
