class_name Screen
extends Control
## Base for screens outside combat: background, margin and a soft entrance.

## The screen has finished; Main decides which comes next.
signal done

var content: VBoxContainer = VBoxContainer.new()


func build(scene: String, dim: float = 0.35) -> void:
	theme = UiKit.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background: Control = UiKit.art("scenes", scene, Color("0b0b0e"), Vector2.ZERO)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, dim)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	# With large text something may not fit: then the screen scrolls.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 14)
	margin.add_child(content)
	if Fx.animations:
		modulate.a = 0.0
		var tween: Tween = create_tween().set_parallel()
		tween.tween_property(self, "modulate:a", 1.0, 0.35)
		if not Settings.reduce_motion:
			content.scale = Vector2(1.03, 1.03)
			content.resized.connect(func() -> void: content.pivot_offset = content.size / 2, CONNECT_ONE_SHOT)
			tween.tween_property(content, "scale", Vector2.ONE, 0.45) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Staggered entrance: each element slides in, one after another.
func stagger(nodes: Array[Node], step: float = 0.06, distance: float = 34.0) -> void:
	if not Fx.animations:
		return
	var items: Array[Control] = []
	for node: Node in nodes:
		if node is Control:
			(node as Control).modulate.a = 0.0
			items.append(node as Control)
	await get_tree().process_frame
	for i: int in items.size():
		var item: Control = items[i]
		if not is_instance_valid(item):
			continue
		var tween: Tween = item.create_tween().set_parallel()
		tween.tween_property(item, "modulate:a", 1.0, 0.3).set_delay(0.15 + i * step)
		if not Settings.reduce_motion:
			var final_x: float = item.position.x
			item.position.x = final_x - distance
			tween.tween_property(item, "position:x", final_x, 0.45).set_delay(0.15 + i * step) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Centred container that fills the free space. With on_card, the column sits on
## a rounded tonal card so busy backgrounds do not run through the text.
func centered(on_card: bool = false) -> VBoxContainer:
	# Centred and, if it does not fit in the window, shrunk just enough.
	var center: FitBox = FitBox.new()
	content.add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 18)
	if not on_card:
		center.add_child(column)
		return column
	var card: PanelContainer = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(UiKit.SURFACE, 0.88)
	style.set_corner_radius_all(32)
	style.corner_radius_top_right = 64
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 28
	style.content_margin_bottom = 30
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 24
	card.add_theme_stylebox_override("panel", style)
	card.add_child(column)
	center.add_child(card)
	return column


func title(text: String, parent: Control, font_size: int = 34, color: Color = UiKit.TEXT) -> void:
	var heading: Label = UiKit.label(text, font_size, color)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(heading)


func row(separation: int = 18) -> HBoxContainer:
	var result: HBoxContainer = HBoxContainer.new()
	result.alignment = BoxContainer.ALIGNMENT_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_constant_override("separation", separation)
	return result
