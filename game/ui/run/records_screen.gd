class_name RecordsScreen
extends Screen
## Clearance, the requisitions it unlocks, and run history.

var _data: GameData
var _profile: Profile
var _body: HBoxContainer
## Button of each requisition still locked, by id.
var unlock_buttons: Dictionary[String, Button] = {}


func setup(data: GameData, profile: Profile) -> void:
	_data = data
	_profile = profile
	build("map", 0.88)
	_body = row(16)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.alignment = BoxContainer.ALIGNMENT_BEGIN
	_fill()


## It is rebuilt whole when something is unlocked, so everything reflects the points.
func _fill() -> void:
	for child: Node in content.get_children():
		content.remove_child(child)
		if child != _body:
			child.queue_free()
	var points: PanelContainer = UiKit.chip("★ " + Localization.text("records.points", {"points": _profile.points}),
			Color("4a3b00"), Color("ffe08b"), 16)
	content.add_child(UiKit.page_header(Localization.text("ui.records_short"), "", func() -> void: done.emit(), points))
	var stats: HBoxContainer = row(12)
	stats.alignment = BoxContainer.ALIGNMENT_BEGIN
	stats.add_child(UiKit.stat_tile(str(_profile.runs), Localization.text("records.runs"), Color("ffb4a9")))
	stats.add_child(UiKit.stat_tile(str(_profile.wins), Localization.text("records.wins"), Color("a8d59e")))
	stats.add_child(UiKit.stat_tile(str(_profile.best_zone), Localization.text("records.zone"), Color("a3c9ff")))
	stats.add_child(UiKit.stat_tile("%d / %d" % [_profile.threat_unlocked, Run.MAX_THREAT],
			Localization.text("records.threat"), Color("ffe08b")))
	content.add_child(stats)
	content.add_child(_body)
	UiKit.clear(_body)
	unlock_buttons.clear()
	_body.add_child(_unlocks())
	_body.add_child(_history())
	stagger(content.get_children(), 0.05, 0.0)


func _unlocks() -> PanelContainer:
	var card: PanelContainer = UiKit.section_card(Localization.text("ui.unlocks"), Color("e8c349"))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.3
	var column: VBoxContainer = card.get_meta("rows")
	var intro: Label = UiKit.paragraph(Localization.text("ui.unlocks.desc"), 520, 14, Color("d8c2bf"))
	column.add_child(intro)
	for unlock: UnlockDef in _data.unlocks.values():
		var line: PanelContainer = PanelContainer.new()
		var line_style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER_HIGH, 22)
		line_style.content_margin_left = 18
		line_style.content_margin_right = 8
		line_style.content_margin_top = 6
		line_style.content_margin_bottom = 6
		line.add_theme_stylebox_override("panel", line_style)
		column.add_child(line)
		var inside: HBoxContainer = HBoxContainer.new()
		inside.add_theme_constant_override("separation", 12)
		line.add_child(inside)
		var texts: VBoxContainer = VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 0)
		texts.mouse_filter = Control.MOUSE_FILTER_PASS
		texts.tooltip_text = _contents(unlock)
		inside.add_child(texts)
		var name_label: Label = UiKit.label(Localization.text(unlock.name_key()), 16, UiKit.TEXT)
		name_label.add_theme_font_override("font", UiKit.heavy_font(0.6))
		name_label.add_theme_constant_override("outline_size", 0)
		texts.add_child(name_label)
		var what: Label = UiKit.label(_contents(unlock), 12, Color("bba9a5"))
		what.add_theme_constant_override("outline_size", 0)
		what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		what.custom_minimum_size.x = 160
		texts.add_child(what)
		if _profile.is_unlocked(unlock):
			var owned: PanelContainer = UiKit.chip("✓  " + Localization.text("ui.unlocked"), Color("21401f"), Color("a8d59e"), 14)
			owned.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			inside.add_child(owned)
			continue
		var affordable: bool = _profile.can_unlock(unlock)
		var buy: Button = UiKit.shaped_button("★ %d" % unlock.cost, _unlock.bind(unlock),
				UiKit.PRIMARY if affordable else UiKit.CONTAINER, UiKit.ON_PRIMARY if affordable else Color("a08c8a"),
				[999, 999, 999, 999], 40)
		buy.alignment = HORIZONTAL_ALIGNMENT_CENTER
		buy.custom_minimum_size.x = 96
		buy.add_theme_font_override("font", UiKit.heavy_font(0.6))
		buy.disabled = not affordable
		buy.tooltip_text = Localization.text("ui.unlock", {"cost": unlock.cost}) + "\n" + _contents(unlock)
		unlock_buttons[unlock.id] = buy
		inside.add_child(buy)
	return card


## List of what a requisition contains, for the tooltip.
func _contents(unlock: UnlockDef) -> String:
	var names: Array[String] = []
	for id: String in unlock.characters:
		names.append(Localization.text("character.%s.name" % id))
	for id: String in unlock.cards:
		names.append(Localization.text("card.%s.name" % id))
	for id: String in unlock.relics:
		names.append(Localization.text("relic.%s.name" % id))
	return ", ".join(names)


func _history() -> PanelContainer:
	var card: PanelContainer = UiKit.section_card(Localization.text("ui.history"), Color("ffb4a9"))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = card.get_meta("rows")
	if _profile.history.is_empty():
		column.add_child(UiKit.label(Localization.text("ui.history.empty"), 15, Color("bba9a5")))
	for entry: Dictionary in _profile.history:
		# Each descent on a row with a green dot (door closed) or a red one.
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var won: bool = entry.get("won", false) == true
		dot.add_theme_stylebox_override("panel", UiKit.pill_style(Color("a8d59e") if won else Color("ff8a7a"), 5))
		line.add_child(dot)
		var text: Label = UiKit.paragraph(_describe(entry), 400, 14, UiKit.TEXT)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)
		column.add_child(line)
	return card


func _describe(entry: Dictionary) -> String:
	var values: Dictionary = {
		"character": Localization.text("character.%s.name" % str(entry.get("character", ""))),
		"zone": JsonData.to_int(entry.get("zone", 1)), "points": JsonData.to_int(entry.get("points", 0))}
	if entry.get("won", false) == true:
		return Localization.text("ui.history.won", values)
	var cause: String = str(entry.get("cause", ""))
	if cause.is_empty() or not _data.encounters.has(cause):
		return Localization.text("ui.history.lost_event", values)
	values["cause"] = _encounter_name(_data.encounters[cause])
	return Localization.text("ui.history.lost", values)


func _encounter_name(encounter: EncounterDef) -> String:
	var names: Array[String] = []
	for enemy_id: String in encounter.enemies:
		var text: String = Localization.text("enemy.%s.name" % enemy_id)
		if not names.has(text):
			names.append(text)
	return ", ".join(names)


func _unlock(unlock: UnlockDef) -> void:
	if _profile.unlock(unlock):
		Fx.sound("win")
		_fill()
