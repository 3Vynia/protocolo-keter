class_name CharacterScreen
extends Screen
## Character select before going down: one full-height file per character.
## The chosen one widens and shows its description and the "Go down" button;
## locked ones show as silhouettes with a padlock and their price.

signal chosen(character_id: String)

## "Go down" button of each available character, by id.
var start_buttons: Dictionary[String, Button] = {}
var _selected: String = ""
var _dossiers: Dictionary[String, Button] = {}
var _details: Dictionary[String, Control] = {}
var _locked: Array[String] = []
## Threat level for the run (0 if none is unlocked yet).
var threat: int = 0
## One pill per unlocked threat level, by level.
var threat_buttons: Array[Button] = []
var _threat_text: Label
## Daily descent: the day's seed, the same for everyone.
var daily: bool = false
var daily_button: Button


func setup(data: GameData, profile: Profile) -> void:
	build("title", 0.86)
	_locked = profile.locked_ids(data)
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(header)
	var words: PackedStringArray = Localization.text("ui.choose_character").rsplit(" ", true, 1)
	var heading: Control = UiKit.headline(words[0], words[1] if words.size() > 1 else "", 46)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var points: PanelContainer = UiKit.chip("★ " + Localization.text("ui.clearance", {"points": profile.points}),
			Color("4a3b00"), Color("ffe08b"), 15)
	points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(points)
	var back: Button = UiKit.shaped_button(Localization.text("ui.back"), func() -> void: done.emit(),
			UiKit.CONTAINER_HIGH, Color("d8c2bf"), [999, 999, 999, 999], 40)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(back)
	var cards: HBoxContainer = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 16)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.custom_minimum_size.y = 420
	content.add_child(cards)
	# The different corners go at the top, where there is only the portrait: below
	# there is text and buttons, and a big curve would clip them.
	var shapes: Array = [[40, 40, 40, 40], [40, 90, 40, 40], [90, 40, 40, 40], [40, 90, 40, 40]]
	var i: int = 0
	for character: CharacterDef in data.characters.values():
		if _selected.is_empty() and not _locked.has(character.id):
			_selected = character.id
		var radii: Array[int] = []
		radii.assign(shapes[i % shapes.size()] as Array)
		cards.add_child(_dossier(data, character, radii))
		i += 1
	var options: HBoxContainer = HBoxContainer.new()
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	options.add_theme_constant_override("separation", 24)
	content.add_child(options)
	daily_button = UiKit.shaped_button("", _toggle_daily, UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 38)
	daily_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	daily_button.tooltip_text = Localization.text("daily.hint", {"seed": Main.daily_seed()})
	options.add_child(daily_button)
	_toggle_daily(false)
	if profile.threat_unlocked > 0:
		threat = profile.threat_unlocked
		options.add_child(_threat_row(profile.threat_unlocked))
	_refresh()
	# Entrance: they only fade in; moving them would fight the width layout.
	if Fx.animations:
		for n: int in cards.get_child_count():
			var item: Control = cards.get_child(n)
			item.modulate.a = 0.0
			item.create_tween().tween_property(item, "modulate:a", 1.0, 0.3).set_delay(0.1 + n * 0.07)


func _dossier(data: GameData, character: CharacterDef, radii: Array[int]) -> Button:
	var locked: bool = _locked.has(character.id)
	var dossier: Button = Button.new()
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier.custom_minimum_size.x = 150
	dossier.clip_contents = true
	dossier.set_meta("radii", radii)
	dossier.pressed.connect(func() -> void:
		if not locked:
			Fx.sound("click")
			_selected = character.id
			_refresh())
	_dossiers[character.id] = dossier
	if not locked:
		UiKit.add_hover_motion(dossier, 1.02)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	dossier.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		column.set("offset_" + side, 22 if side == "left" else -22)
	column.offset_top = 20
	column.offset_bottom = -22
	var portrait: Control = UiKit.art("characters", character.id, UiKit.MUTED, Vector2(0, 160))
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if locked:
		portrait.modulate = Color(0.06, 0.05, 0.05)
	column.add_child(portrait)
	if locked:
		# Padlock over the silhouette.
		var lock: PanelContainer = UiKit.chip("🔒", UiKit.CONTAINER_HIGH, UiKit.TEXT, 26)
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(lock)
	var name_label: Label = UiKit.label(Localization.text("character.%s.name" % character.id), 25,
			Color("a08c8a") if locked else Color("ffdad5"))
	name_label.add_theme_font_override("font", UiKit.heavy_font(0.8))
	name_label.add_theme_constant_override("outline_size", 0)
	name_label.clip_text = true
	column.add_child(name_label)
	var chips: HFlowContainer = HFlowContainer.new()
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_child(UiKit.chip("♥ " + Localization.text("character.hp", {"hp": character.max_hp}),
			UiKit.CONTAINER_HIGH if locked else Color("8c2a22"), Color("d8c2bf") if locked else Color("ffdad5"), 13))
	if locked:
		chips.add_child(UiKit.chip("★ %d" % _cost(data, character.id), Color("4a3b00"), Color("ffe08b"), 13))
	column.add_child(chips)
	if not locked:
		var details: VBoxContainer = VBoxContainer.new()
		details.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details.add_theme_constant_override("separation", 12)
		var desc: Label = UiKit.label(Localization.text("character.%s.desc" % character.id), 16, Color("ffdad5"))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_constant_override("outline_size", 0)
		desc.custom_minimum_size.x = 240
		details.add_child(desc)
		var go: Button = UiKit.make_primary(UiKit.button(Localization.text("ui.start_with"),
				func() -> void: chosen.emit(character.id), Vector2(170, 54)))
		go.add_theme_font_override("font", UiKit.heavy_font(0.7))
		go.add_theme_font_size_override("font_size", UiKit.font(19))
		var shape: StyleBoxFlat = go.get_theme_stylebox("normal").duplicate()
		shape.corner_radius_bottom_left = 18
		go.add_theme_stylebox_override("normal", shape)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		details.add_child(go)
		start_buttons[character.id] = go
		_details[character.id] = details
		column.add_child(details)
	return dossier


## The chosen one widens, changes shape and shows its details.
func _refresh() -> void:
	for id: String in _dossiers:
		var dossier: Button = _dossiers[id]
		var open: bool = id == _selected
		var locked: bool = _locked.has(id)
		var color: Color = UiKit.CONTAINER if locked else (Color("5c1a15") if open else Color("3d2422"))
		var style: StyleBoxFlat = UiKit.pill_style(color, 40)
		var radii: Array = dossier.get_meta("radii")
		if open:
			radii = [56, 140, 40, 40]
		style.corner_radius_top_left = radii[0]
		style.corner_radius_top_right = radii[1]
		style.corner_radius_bottom_right = radii[2]
		style.corner_radius_bottom_left = radii[3]
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var themed: StyleBoxFlat = style.duplicate()
			if state == "hover" and not locked:
				themed.bg_color = color.lightened(0.08)
			dossier.add_theme_stylebox_override(state, themed)
		dossier.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if _details.has(id):
			_details[id].visible = open
		var ratio: float = 2.4 if open else 1.0
		if Fx.animations and not Settings.reduce_motion and dossier.is_inside_tree():
			dossier.create_tween().tween_property(dossier, "size_flags_stretch_ratio", ratio, 0.45) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			dossier.size_flags_stretch_ratio = ratio


func _cost(data: GameData, character_id: String) -> int:
	for unlock: UnlockDef in data.unlocks.values():
		if unlock.characters.has(character_id):
			return unlock.cost
	return 0


## Threat level picker: one pill per unlocked level and what the chosen one adds.
func _threat_row(unlocked: int) -> Control:
	var row_box: HBoxContainer = HBoxContainer.new()
	row_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row_box.add_theme_constant_override("separation", 8)
	row_box.add_child(UiKit.label(Localization.text("threat.label"), 16, UiKit.MUTED))
	for level: int in unlocked + 1:
		var pill: Button = UiKit.shaped_button(str(level), _pick_threat.bind(level),
				UiKit.CONTAINER_HIGH, UiKit.TEXT, [999, 999, 999, 999], 38)
		pill.alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill.custom_minimum_size.x = 46
		threat_buttons.append(pill)
		row_box.add_child(pill)
	_threat_text = UiKit.label("", 15, Color("ffb4a9"))
	_threat_text.custom_minimum_size.x = 420
	row_box.add_child(_threat_text)
	_pick_threat(threat)
	return row_box


func _pick_threat(level: int) -> void:
	threat = level
	for i: int in threat_buttons.size():
		var chosen_one: bool = i == level
		var style: StyleBoxFlat = UiKit.pill_style(Color("ffb4a9") if chosen_one else UiKit.CONTAINER_HIGH)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			threat_buttons[i].add_theme_stylebox_override(state, style)
		threat_buttons[i].add_theme_color_override("font_color", UiKit.ON_PRIMARY if chosen_one else UiKit.TEXT)
	_threat_text.text = Localization.text("threat.%d" % level)


## With no argument it flips the daily descent on or off.
func _toggle_daily(on: Variant = null) -> void:
	daily = not daily if on == null else on == true
	daily_button.text = ("☀ " if daily else "") + Localization.text("daily.label")
	var style: StyleBoxFlat = UiKit.pill_style(Color("ffe08b") if daily else UiKit.CONTAINER_HIGH)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		daily_button.add_theme_stylebox_override(state, style)
	daily_button.add_theme_color_override("font_color", Color("3d3000") if daily else UiKit.TEXT)
