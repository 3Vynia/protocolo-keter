class_name ArchiveScreen
extends Screen
## Anomaly archive: list of files on the left and, on the right, the
## illustration and story of the chosen one.

signal to_cards
signal to_relics

var _portrait: Control
var _detail: HBoxContainer
var _profile: Profile
var _entries: Dictionary[String, Button] = {}
var _selected: String = ""


## Without a profile everything is shown; with one, only what has been encountered.
func setup(data: GameData, profile: Profile = null) -> void:
	_profile = profile
	build("map", 0.88)
	var switch: Button = UiKit.shaped_button(Localization.text("library.cards"), func() -> void: to_cards.emit(),
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	switch.name = "Cards"
	var relics: Button = UiKit.shaped_button(Localization.text("library.relics"), func() -> void: to_relics.emit(),
			UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 44)
	relics.name = "Relics"
	var switches: HBoxContainer = row(8)
	switches.add_child(switch)
	switches.add_child(relics)
	content.add_child(UiKit.page_header(Localization.text("archive.first"), Localization.text("archive.second"),
			func() -> void: done.emit(), switches))
	var body: HBoxContainer = row(16)
	body.alignment = BoxContainer.ALIGNMENT_BEGIN
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	var list_card: PanelContainer = UiKit.section_card("", UiKit.PRIMARY, 32)
	list_card.custom_minimum_size.x = 290
	body.add_child(list_card)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(list_card.get_meta("rows") as VBoxContainer).add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var detail_card: PanelContainer = UiKit.section_card("", UiKit.PRIMARY, 40)
	detail_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail_card)
	_detail = row(24)
	_detail.alignment = BoxContainer.ALIGNMENT_BEGIN
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(detail_card.get_meta("rows") as VBoxContainer).add_child(_detail)
	for enemy: EnemyDef in data.enemies.values():
		var known: bool = _knows(enemy)
		var entry: Button = UiKit.shaped_button(Localization.text(enemy.name_key()) if known else "? ? ?",
				_show.bind(enemy), UiKit.CONTAINER, UiKit.TEXT if known else Color("7a6a68"), [999, 999, 999, 999], 40)
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.clip_text = true
		entry.disabled = not known
		_entries[enemy.id] = entry
		list.add_child(entry)
	var first: EnemyDef = data.enemies.values()[0] as EnemyDef
	if _knows(first):
		_show(first)
	else:
		_detail.add_child(UiKit.label(Localization.text("archive.unknown"), 22, Color("bba9a5")))


func _knows(enemy: EnemyDef) -> bool:
	return _profile == null or _profile.seen_enemies.has(enemy.id)


func _show(enemy: EnemyDef) -> void:
	# The chosen one is marked in pink in the list.
	for id: String in _entries:
		var chosen: bool = id == enemy.id
		var style: StyleBoxFlat = UiKit.pill_style(UiKit.PRIMARY if chosen else UiKit.CONTAINER, UiKit.PILL)
		style.content_margin_left = 20
		_entries[id].add_theme_stylebox_override("normal", style)
		_entries[id].add_theme_color_override("font_color", UiKit.ON_PRIMARY if chosen else UiKit.TEXT)
	_selected = enemy.id
	UiKit.clear(_detail)
	# Portrait in a window with a very rounded bottom-left corner.
	var window: PanelContainer = PanelContainer.new()
	window.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var window_style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER_HIGH, 36)
	window_style.corner_radius_bottom_left = 110
	window_style.set_content_margin_all(10)
	window.add_theme_stylebox_override("panel", window_style)
	window.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait = UiKit.art("enemies", enemy.id, UiKit.MUTED, Vector2(340, 372))
	window.add_child(_portrait)
	_detail.add_child(window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_detail.add_child(column)
	var name_label: Label = UiKit.label(Localization.text(enemy.name_key()), 30, Color("ffdad5"))
	name_label.add_theme_font_override("font", UiKit.heavy_font(0.9))
	name_label.add_theme_constant_override("outline_size", 0)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_label)
	var hp: PanelContainer = UiKit.chip("♥ " + Localization.text("archive.hp", {"min": enemy.min_hp, "max": enemy.max_hp}),
			Color("8c2a22"), Color("ffdad5"), 14)
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_child(UiKit.class_chip(enemy))
	chips.add_child(hp)
	column.add_child(chips)
	var text: Label = UiKit.paragraph(UiKit.dossier(enemy).trim_prefix(UiKit.class_name_of(enemy) + "\n\n"), 420, 16, Color("d8c2bf"))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)
	if Fx.animations and not Settings.reduce_motion:
		_detail.modulate.a = 0.0
		window.scale = Vector2(0.94, 0.94)
		window.pivot_offset = Vector2(180, 200)
		var tween: Tween = create_tween().set_parallel()
		tween.tween_property(_detail, "modulate:a", 1.0, 0.2)
		tween.tween_property(window, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
