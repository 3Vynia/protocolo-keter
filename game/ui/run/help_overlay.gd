class_name HelpOverlay
extends ColorRect
## Summary of the rules, available from the title screen and during a run.

const TOPICS: Array[Array] = [
	["combat", "help.turn"], ["attack", "help.intents"], ["block", "help.block"],
	["sanity", "help.sanity"], ["breach", "help.breach"], ["boss", "help.contain"],
	["rest", "help.hp"], ["supplies", "help.supplies"],
]


## Colour of each topic's shape.
const ACCENTS: Array[Color] = [Color("ffb4a9"), Color("ff8a7a"), Color("a3c9ff"), Color("d6a3ff"),
		Color("e8c349"), Color("a8d59e"), Color("ffb4a9"), Color("e8c349")]


static func open(parent: Control) -> void:
	var overlay: HelpOverlay = HelpOverlay.new()
	overlay.color = UiKit.SURFACE
	overlay.z_index = 16
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	center.add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var words: PackedStringArray = [Localization.text("help.short"), Localization.text("help.short2")]
	column.add_child(UiKit.page_header(words[0], words[1], overlay.queue_free))
	# Two columns of cards in wide windows; one in narrow ones.
	var wide: bool = parent.get_viewport_rect().size.x >= 1180
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	for i: int in TOPICS.size():
		var topic: Array = TOPICS[i]
		var card: PanelContainer = UiKit.section_card("", ACCENTS[i], 28)
		card.custom_minimum_size.x = 540 if wide else 680
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		(card.get_meta("rows") as VBoxContainer).add_child(line)
		var blob: PanelContainer = PanelContainer.new()
		var blob_style: StyleBoxFlat = UiKit.pill_style(Color(ACCENTS[i], 0.22), 22)
		blob_style.corner_radius_bottom_right = 8
		blob_style.set_content_margin_all(8)
		blob.add_theme_stylebox_override("panel", blob_style)
		blob.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		blob.add_child(UiKit.icon(topic[0] as String, 40))
		line.add_child(blob)
		var text: Label = UiKit.paragraph(Localization.text(topic[1] as String), (540 if wide else 680) - 120, 15,
				Color("e8dcda"))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)
		grid.add_child(card)
	var back: Button = column.get_child(0).get_node("Back") as Button
	back.grab_focus.call_deferred()
	if Fx.animations and not Settings.reduce_motion:
		overlay.modulate.a = 0.0
		overlay.create_tween().tween_property(overlay, "modulate:a", 1.0, 0.2)
