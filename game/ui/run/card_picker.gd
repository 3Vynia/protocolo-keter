class_name CardPicker
extends ColorRect
## Window with the deck's cards, to look at them or pick one.

signal picked(card: CardInstance)

var views: Array[CardView] = []


## With filter, a card can be picked among those that match it.
static func open(parent: Control, run: Run, heading: String, filter: Callable = Callable(),
		show_upgraded: bool = false) -> CardPicker:
	var picker: CardPicker = CardPicker.new()
	picker.color = Color(0.02, 0.02, 0.03, 0.93)
	picker.z_index = 15
	parent.add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	picker.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var title: Label = UiKit.label(heading, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	# Margin so enlarged cards are not cut off at the edges.
	var inner: MarginContainer = MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 30)
	scroll.add_child(inner)
	var grid: HFlowContainer = HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	inner.add_child(grid)
	for card: CardInstance in run.deck:
		var selectable: bool = filter.is_valid() and filter.call(card) == true
		if filter.is_valid() and not selectable:
			continue
		var view: CardView = CardView.new()
		var shown: CardDef = card.def.upgraded if show_upgraded else card.def
		view.setup(shown, true, UiKit.card_text(shown, run.player.madness_level()))
		view.card = card
		if selectable:
			view.clicked.connect(picker._on_clicked)
		picker.views.append(view)
		grid.add_child(view)
	var back: Button = UiKit.button(Localization.text("ui.back"), picker.queue_free)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(back)
	return picker


func _on_clicked(view: CardView) -> void:
	Fx.sound("card")
	picked.emit(view.card)
	queue_free()
