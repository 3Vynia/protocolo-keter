class_name CardLibraryScreen
extends Screen
## Every card in the game, filtered by who can get it. Cards not unlocked yet
## are shown dimmed with a padlock; "Upgraded" shows their improved version.

signal to_anomalies
signal to_relics

## Filter pills, by filter id.
var filters: Dictionary[String, Button] = {}
var upgraded_button: Button
## Card views currently shown.
var views: Array[CardView] = []
var _data: GameData
var _locked: Array[String] = []
var _filter: String = "all"
var _upgraded: bool = false
var _grid: HFlowContainer


func setup(data: GameData, profile: Profile = null) -> void:
	_data = data
	_locked = profile.locked_ids(data) if profile != null else [] as Array[String]
	build("map", 0.88)
	var switch: Button = UiKit.shaped_button(Localization.text("library.anomalies"), func() -> void: to_anomalies.emit(),
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	switch.name = "Anomalies"
	var relics: Button = UiKit.shaped_button(Localization.text("library.relics"), func() -> void: to_relics.emit(),
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	relics.name = "Relics"
	var switches: HBoxContainer = row(8)
	switches.add_child(switch)
	switches.add_child(relics)
	content.add_child(UiKit.page_header(Localization.text("library.first"), Localization.text("library.second"),
			func() -> void: done.emit(), switches))
	var bar: HFlowContainer = HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 8)
	bar.add_theme_constant_override("v_separation", 8)
	content.add_child(bar)
	var ids: Array[String] = ["all"]
	for character: CharacterDef in data.characters.values():
		ids.append(character.id)
	ids.append_array(["shared", "madness", "curse"] as Array[String])
	for id: String in ids:
		var pill: Button = UiKit.shaped_button(_filter_name(id), _set_filter.bind(id),
				UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 38)
		pill.alignment = HORIZONTAL_ALIGNMENT_CENTER
		filters[id] = pill
		bar.add_child(pill)
	upgraded_button = UiKit.shaped_button(Localization.text("library.upgraded"), _toggle_upgraded,
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 38)
	upgraded_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(upgraded_button)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 460
	content.add_child(scroll)
	# Margin so enlarged cards are not cut off at the edges.
	var inner: MarginContainer = MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(inner)
	_grid = HFlowContainer.new()
	_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	inner.add_child(_grid)
	_refresh()


func shown_ids() -> Array[String]:
	var result: Array[String] = []
	for card: CardDef in _data.cards.values():
		if _matches(card):
			result.append(card.id)
	return result


func _matches(card: CardDef) -> bool:
	match _filter:
		"all":
			return true
		"shared":
			return card.shared
		"madness", "curse":
			return card.type == _filter
		_:
			return card.character == _filter


func _filter_name(id: String) -> String:
	match id:
		"all":
			return Localization.text("library.all")
		"shared":
			return Localization.text("library.shared")
		"madness", "curse":
			return Localization.text("library." + id)
		_:
			return Localization.text("character.%s.name" % id)


func _set_filter(id: String) -> void:
	_filter = id
	_refresh()


func _toggle_upgraded() -> void:
	_upgraded = not _upgraded
	_refresh()


func _refresh() -> void:
	for id: String in filters:
		_paint(filters[id], id == _filter, UiKit.PRIMARY, UiKit.ON_PRIMARY)
	_paint(upgraded_button, _upgraded, Color("ffe08b"), Color("3d3000"))
	UiKit.clear(_grid)
	views.clear()
	for card: CardDef in _data.cards.values():
		if not _matches(card):
			continue
		var shown: CardDef = card.upgraded if _upgraded and card.upgraded != null else card
		var view: CardView = CardView.new()
		view.setup(shown, true, UiKit.card_text(shown, 0))
		if _locked.has(card.id):
			view.modulate = Color(1, 1, 1, 0.35)
			view.tooltip_text = Localization.text("library.locked")
		views.append(view)
		_grid.add_child(view)


func _paint(button: Button, on: bool, color: Color, text_color: Color) -> void:
	var style: StyleBoxFlat = UiKit.pill_style(color if on else UiKit.CONTAINER_HIGH)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", text_color if on else UiKit.TEXT)
