class_name CreditsOverlay
extends PageOverlay
## Credits: the SCP Wiki and its licence, every article used with its
## authors (as CC BY-SA asks), the art, the engine and the code licence.
## SCP-001 stays redacted here too; CREDITS.md keeps its full credit.

const WIKI_URL: String = "https://scp-wiki.wikidot.com/"
const LICENSE_URL: String = "https://creativecommons.org/licenses/by-sa/3.0/"
const GODOT_URL: String = "https://godotengine.org/"
const ARTICLES_PATH: String = "res://data/credits/articles.json"

## Article tiles, by SCP number.
var tiles: Dictionary[String, Button] = {}
var _tile_width: float = 250.0


static func open(parent: Control) -> CreditsOverlay:
	var page: CreditsOverlay = CreditsOverlay.new()
	page.build(parent, Localization.text("credits.first"), Localization.text("credits.second"))
	page._fill()
	return page


func _fill() -> void:
	var width: float = column.custom_minimum_size.x
	var wiki: PanelContainer = PageOverlay.card(UiKit.CONTAINER_HIGH, 36)
	var wiki_rows: VBoxContainer = _rows(wiki, "credits.wiki_title", Color("ffb4a9"))
	wiki_rows.add_child(UiKit.paragraph(Localization.text("credits.wiki_text"), width - 60, 16, Color("d8c2bf")))
	var links: HFlowContainer = HFlowContainer.new()
	links.add_theme_constant_override("h_separation", 8)
	links.add_theme_constant_override("v_separation", 8)
	links.add_child(_link("credits.open_wiki", WIKI_URL, true))
	links.add_child(_link("credits.open_license", LICENSE_URL, false, UiKit.SECONDARY))
	wiki_rows.add_child(links)
	column.add_child(wiki)

	var articles: PanelContainer = PageOverlay.card(UiKit.CONTAINER, 32)
	var article_rows: VBoxContainer = _rows(articles, "credits.articles", Color("ffe08b"))
	var grid: HFlowContainer = HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	article_rows.add_child(grid)
	var errors: Array[String] = []
	# As many equal columns as fit, so the tiles fill the card's width.
	var inner: float = width - 48.0
	var columns: int = maxi(1, int((inner + 10.0) / 240.0))
	_tile_width = floorf((inner - 10.0 * (columns - 1)) / columns)
	var raw: Variant = JsonData.read(ARTICLES_PATH, errors)
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				grid.add_child(_article(item as Dictionary))
	column.add_child(articles)

	for section: Array in [["credits.art_title", "credits.art_text", Color("a8d59e")],
			["credits.engine_title", "credits.engine_text", Color("a3c9ff")],
			["credits.code_title", "credits.code_text", Color("d8c2bf")]]:
		var panel: PanelContainer = PageOverlay.card(UiKit.CONTAINER, 28)
		var rows: VBoxContainer = _rows(panel, section[0] as String, section[2] as Color)
		rows.add_child(UiKit.paragraph(Localization.text(section[1] as String), width - 60, 15, Color("d8c2bf")))
		if section[0] == "credits.engine_title":
			rows.add_child(_link("credits.open_godot", GODOT_URL, false))
		column.add_child(panel)
	var note: Label = UiKit.label(Localization.text("credits.full"), 13, UiKit.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)


func _rows(panel: PanelContainer, title_key: String, accent: Color) -> VBoxContainer:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	panel.add_child(rows)
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	var dot: Panel = Panel.new()
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", UiKit.pill_style(accent, 7))
	heading.add_child(dot)
	var label: Label = UiKit.label(Localization.text(title_key), 17, accent)
	label.add_theme_font_override("font", UiKit.heavy_font(0.8))
	label.add_theme_constant_override("outline_size", 0)
	heading.add_child(label)
	rows.add_child(heading)
	return rows


func _link(key: String, url: String, primary: bool, fill: Color = UiKit.CONTAINER_HIGH) -> Button:
	var button: Button = UiKit.shaped_button(Localization.text(key) + "  →", func() -> void: OS.shell_open(url),
			UiKit.PRIMARY if primary else fill, UiKit.ON_PRIMARY if primary else UiKit.TEXT,
			[999, 999, 999, 999], 40)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return button


## A tile for one article: its number and its authors; it opens the article.
func _article(item: Dictionary) -> Button:
	var redacted: bool = item.get("redacted", false) == true
	var number: String = "SCP-" + "\u2588".repeat(3) if redacted else str(item.get("scp", ""))
	var url: String = str(item.get("url", ""))
	var tile: Button = Button.new()
	tile.custom_minimum_size = Vector2(_tile_width, 74)
	tile.focus_mode = Control.FOCUS_ALL
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.tooltip_text = url
	var style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER_HIGH, 20)
	style.corner_radius_bottom_right = 6
	var hover: StyleBoxFlat = UiKit.pill_style(UiKit.SECONDARY, 20)
	hover.corner_radius_bottom_right = 6
	for state: String in ["normal", "disabled"]:
		tile.add_theme_stylebox_override(state, style)
	for state: String in ["hover", "pressed", "focus"]:
		tile.add_theme_stylebox_override(state, hover)
	tile.pressed.connect(func() -> void:
		if not url.is_empty():
			OS.shell_open(url))
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	tile.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 16
	box.offset_top = 10
	box.offset_right = -12
	var title: Label = UiKit.label(number, 17, Color("ffdad5"))
	title.add_theme_font_override("font", UiKit.heavy_font(0.7))
	title.add_theme_constant_override("outline_size", 0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	var authors: Label = UiKit.label(str(item.get("authors", "")), 13, UiKit.MUTED)
	authors.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	authors.max_lines_visible = 2
	authors.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	authors.custom_minimum_size.x = _tile_width - 28
	tile.tooltip_text = str(item.get("authors", "")) + "\n" + url
	authors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(authors)
	tiles[str(item.get("scp", ""))] = tile
	UiKit.add_hover_motion(tile, 1.03)
	return tile
