class_name RelicLibraryScreen
extends Screen
## Every relic in the game as a tile: icon, name, rarity and effect, filtered
## by rarity. Relics not unlocked yet are shown dimmed.

signal to_cards
signal to_anomalies

const RARITIES: Array[String] = ["all", "starter", "common", "uncommon", "rare"]
const RARITY_COLORS: Dictionary[String, Color] = {
	"starter": Color("bba9a5"), "common": Color("8fd88a"),
	"uncommon": Color("7ac0e8"), "rare": Color("ffe08b")}

## Filter pills, by rarity id.
var filters: Dictionary[String, Button] = {}
## Relic ids of the tiles currently shown.
var shown: Array[String] = []
var _data: GameData
var _locked: Array[String] = []
var _filter: String = "all"
var _grid: HFlowContainer


func setup(data: GameData, profile: Profile = null) -> void:
	_data = data
	_locked = profile.locked_ids(data) if profile != null else [] as Array[String]
	build("map", 0.88)
	var switches: HBoxContainer = row(8)
	var cards: Button = UiKit.shaped_button(Localization.text("library.cards"), func() -> void: to_cards.emit(),
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	cards.name = "Cards"
	switches.add_child(cards)
	var anomalies: Button = UiKit.shaped_button(Localization.text("library.anomalies"), func() -> void: to_anomalies.emit(),
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	anomalies.name = "Anomalies"
	switches.add_child(anomalies)
	content.add_child(UiKit.page_header(Localization.text("relics.first"), Localization.text("relics.second"),
			func() -> void: done.emit(), switches))
	var bar: HFlowContainer = HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 8)
	bar.add_theme_constant_override("v_separation", 8)
	content.add_child(bar)
	for id: String in RARITIES:
		var label_text: String = Localization.text("library.all") if id == "all" else Localization.text("rarity." + id)
		var pill: Button = UiKit.shaped_button(label_text, _set_filter.bind(id),
				UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 38)
		pill.alignment = HORIZONTAL_ALIGNMENT_CENTER
		filters[id] = pill
		bar.add_child(pill)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 420
	content.add_child(scroll)
	var inner: MarginContainer = MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(inner)
	_grid = HFlowContainer.new()
	_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	inner.add_child(_grid)
	_refresh()


func _set_filter(id: String) -> void:
	_filter = id
	_refresh()


func _refresh() -> void:
	for id: String in filters:
		var on: bool = id == _filter
		var style: StyleBoxFlat = UiKit.pill_style(UiKit.PRIMARY if on else UiKit.CONTAINER_HIGH)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			filters[id].add_theme_stylebox_override(state, style)
		filters[id].add_theme_color_override("font_color", UiKit.ON_PRIMARY if on else UiKit.TEXT)
	UiKit.clear(_grid)
	shown.clear()
	var ordered: Array[RelicDef] = []
	for relic: RelicDef in _data.relics.values():
		if _filter == "all" or relic.rarity == _filter:
			ordered.append(relic)
	ordered.sort_custom(func(a: RelicDef, b: RelicDef) -> bool:
		var ra: int = RARITIES.find(a.rarity)
		var rb: int = RARITIES.find(b.rarity)
		return ra < rb if ra != rb else Localization.text(a.name_key()) < Localization.text(b.name_key()))
	for relic: RelicDef in ordered:
		shown.append(relic.id)
		_grid.add_child(_tile(relic))


func _tile(relic: RelicDef) -> Control:
	var accent: Color = RARITY_COLORS.get(relic.rarity, UiKit.MUTED)
	var tile: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER, 24)
	style.corner_radius_top_right = 8
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	tile.add_theme_stylebox_override("panel", style)
	tile.custom_minimum_size = Vector2(330, 0)
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	tile.add_child(body)
	var badge: PanelContainer = PanelContainer.new()
	var badge_style: StyleBoxFlat = UiKit.pill_style(accent.darkened(0.6), 20)
	badge_style.content_margin_left = 8
	badge_style.content_margin_right = 8
	badge_style.content_margin_top = 8
	badge_style.content_margin_bottom = 8
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.add_child(UiKit.icon(relic.id, 52))
	body.add_child(badge)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(column)
	var name_label: Label = UiKit.label(Localization.text(relic.name_key()), 18)
	name_label.add_theme_font_override("font", UiKit.heavy_font())
	column.add_child(name_label)
	var chip_row: HBoxContainer = HBoxContainer.new()
	chip_row.add_child(UiKit.chip(Localization.text("rarity." + relic.rarity), accent.darkened(0.55), accent))
	column.add_child(chip_row)
	var text: Label = UiKit.label(Localization.text(relic.text_key(), relic.text_values()), 15, UiKit.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 220
	column.add_child(text)
	if _locked.has(relic.id):
		tile.modulate = Color(1, 1, 1, 0.35)
		tile.tooltip_text = Localization.text("library.locked")
	return tile
