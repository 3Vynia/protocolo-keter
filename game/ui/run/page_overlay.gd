class_name PageOverlay
extends ColorRect
## Full-screen page over whatever is open (title screen, options, a run): an
## opaque background, a page header with "Back" and a scrolling column.
## Version log and credits are built on it.

signal closed

var column: VBoxContainer
var scroll: ScrollContainer


## Builds the page inside parent and returns it, with its header in place.
func build(parent: Control, first: String, second: String, width: float = 860.0) -> void:
	color = UiKit.SURFACE
	z_index = 24
	mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	center.add_child(margin)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = minf(width, parent.get_viewport_rect().size.x - 48)
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	# Narrow windows get a smaller title, so the page never grows past the screen.
	var title_size: int = 46 if column.custom_minimum_size.x >= 760.0 else 32
	column.add_child(UiKit.page_header(first, second, close, null, title_size))
	if Fx.animations and not Settings.reduce_motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## A rounded card for the page, with the given radius and colour.
static func card(color: Color = UiKit.CONTAINER, radius: int = 32) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.pill_style(color, radius)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	return panel
