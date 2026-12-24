class_name CombatScreen
extends Control
## Combat screen. Shows a Combat and passes the player's actions
## to it; it holds no rules. The engine resolves each action at once and
## this screen then replays its events, one by one.

signal finished(won: bool)

const HAND_WIDTH: float = 960.0

var combat: Combat
var enemy_views: Array[CombatantView] = []
var end_turn_button: Button
var continue_button: Button

var _hand: HBoxContainer = HBoxContainer.new()
var _player_view: CombatantView = CombatantView.new()
var _turn_label: Label = UiKit.label("", 20)
var _breach: BreachMeter = BreachMeter.new()
var _energy_label: Label = UiKit.label("", 34, UiKit.GOLD)
var _energy_core: MorphShape
var _draw_label: Label = UiKit.label("", 14, UiKit.MUTED)
var _discard_label: Label = UiKit.label("", 14, UiKit.MUTED)
var _exhausted_label: Label = UiKit.label("", 14, UiKit.MUTED)
var _banner: Label = UiKit.label("", 34, UiKit.BLOOD)
var _banner_tween: Tween
var _allies: VBoxContainer = VBoxContainer.new()
var _enemy_row: HBoxContainer = HBoxContainer.new()
var _background: TextureRect = TextureRect.new()
var _stage: Control = Control.new()
var _overlay: ColorRect = ColorRect.new()
var _overlay_title: Label = UiKit.label("", 52)
var _selected: CardView = null
var _events: Array[Dictionary] = []
var _busy: bool = false
var _cards_shown: Array[CardInstance] = []
var _madness_shown: int = 0


## Prepares the screen and starts the combat. header is the top text.
func setup(new_combat: Combat, data: GameData, character: CharacterDef, header: String,
		scene: String = "zone_1") -> void:
	combat = new_combat
	theme = UiKit.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_background.texture = UiKit.texture("scenes", scene)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.mouse_filter = Control.MOUSE_FILTER_STOP
	_background.set_drag_forwarding(Callable(), _can_drop.bind(null), _drop.bind(null))
	_background.gui_input.connect(_on_background_input)
	_stage.add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_stage.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	column.add_child(_build_top_bar(header))
	# Tall windows have spare height: the figures grow to use it.
	var zoom: ZoomBox = ZoomBox.new()
	zoom.add_child(_build_field(character))
	column.add_child(zoom)
	column.add_child(_build_bottom_bar())
	_build_banner()
	_build_overlay()

	combat.event_emitted.connect(func(event: Dictionary) -> void: _events.append(event))
	combat.start(data)
	_events.clear()
	_madness_shown = combat.player.madness_level()
	Fx.set_madness(_madness_shown)
	_refresh()


func card_views() -> Array[CardView]:
	var views: Array[CardView] = []
	views.assign(_hand.get_children())
	return views


func is_overlay_visible() -> bool:
	return _overlay.visible


func is_busy() -> bool:
	return _busy


# --- Building ---

func _build_top_bar(header: String) -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 32)
	bar.add_child(_turn_label)
	bar.add_child(_breach)
	var hint: Label = UiKit.label(Localization.text("combat.hint"), 13, UiKit.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.clip_text = true
	bar.add_child(hint)
	bar.add_child(UiKit.label(header, 14, UiKit.MUTED))
	return bar


func _build_field(character: CharacterDef) -> Control:
	var field: HBoxContainer = HBoxContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_view.setup(combat.player, Localization.text(character.name_key()),
			"characters", character.id)
	_player_view.set_drag_forwarding(Callable(), _can_drop.bind(null), _drop.bind(null))
	_player_view.clicked.connect(_on_target_clicked.bind(null))
	field.add_child(_player_view)
	_allies.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_allies.alignment = BoxContainer.ALIGNMENT_CENTER
	_allies.custom_minimum_size.x = 90
	field.add_child(_allies)

	_enemy_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_row.add_theme_constant_override("separation", 14)
	field.add_child(_enemy_row)
	_add_missing_enemy_views()
	return field


## Reinforcements arrive with the combat already started.
func _add_missing_enemy_views() -> void:
	for i: int in range(enemy_views.size(), combat.enemies.size()):
		var enemy: Enemy = combat.enemies[i]
		var view: CombatantView = CombatantView.new()
		view.setup(enemy, Localization.text(enemy.def.name_key()), "enemies", enemy.def.id,
				combat.enemies.size() == 1)
		view.tooltip_text = UiKit.wrap_lines(UiKit.dossier(enemy.def))
		view.set_drag_forwarding(Callable(), _can_drop.bind(enemy), _drop.bind(enemy))
		view.clicked.connect(_on_target_clicked.bind(enemy))
		enemy_views.append(view)
		_enemy_row.add_child(view)


func _build_bottom_bar() -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.custom_minimum_size.y = CardView.SIZE.y + 6
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size.x = 140
	left.alignment = BoxContainer.ALIGNMENT_END
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Energy, in a golden cookie as in the mockup.
	var core: CardView.CostCookie = CardView.CostCookie.new()
	_energy_core = core
	core.fill = Color("e8c349")
	core.custom_minimum_size = Vector2(92, 92)
	core.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var core_text: VBoxContainer = VBoxContainer.new()
	core_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core_text.alignment = BoxContainer.ALIGNMENT_CENTER
	core_text.add_theme_constant_override("separation", -6)
	core_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	core.add_child(core_text)
	_energy_label.add_theme_color_override("font_color", Color("3c2f00"))
	_energy_label.add_theme_constant_override("outline_size", 0)
	_energy_label.add_theme_font_override("font", UiKit.heavy_font(1.0))
	_energy_label.add_theme_font_size_override("font_size", UiKit.font(30))
	_energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core_text.add_child(_energy_label)
	var core_word: Label = UiKit.label(Localization.text("combat.energy").to_lower(), 12, Color("3c2f00"))
	core_word.add_theme_constant_override("outline_size", 0)
	core_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core_text.add_child(core_word)
	left.add_child(core)
	left.add_child(_pile_tile(_draw_label, "combat.pile_draw"))
	bar.add_child(left)

	_hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand.alignment = BoxContainer.ALIGNMENT_CENTER
	# Dropping a card on the hand returns it without playing it.
	_hand.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.add_child(_hand)

	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = 140
	right.alignment = BoxContainer.ALIGNMENT_END
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 8)
	end_turn_button = UiKit.button(
			Localization.text("combat.end_turn"), _on_end_turn_pressed, Vector2(140, 52))
	UiKit.make_primary(end_turn_button)
	end_turn_button.text = "→  " + end_turn_button.text
	end_turn_button.add_theme_font_override("font", UiKit.heavy_font(0.4))
	end_turn_button.add_theme_font_size_override("font_size", UiKit.font(14))
	end_turn_button.custom_minimum_size.x = 158
	# With large text the label wraps to two lines instead of widening the button.
	end_turn_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(end_turn_button)
	var piles: HBoxContainer = HBoxContainer.new()
	piles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piles.add_theme_constant_override("separation", 6)
	piles.add_child(_pile_tile(_discard_label, "combat.pile_discard"))
	piles.add_child(_pile_tile(_exhausted_label, "combat.pile_exhausted"))
	right.add_child(piles)
	bar.add_child(right)
	return bar


func _build_banner() -> void:
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.z_index = 8
	_banner.modulate.a = 0.0
	add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 60


func _build_overlay() -> void:
	_overlay.color = Color(0, 0, 0, 0.82)
	_overlay.z_index = 10
	_overlay.hide()
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	center.add_child(column)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_overlay_title)
	continue_button = UiKit.button(Localization.text("ui.continue"),
			func() -> void: finished.emit(combat.phase == Combat.Phase.WON))
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(continue_button)


## Rounded tile with a pile's number above its name.
func _pile_tile(number: Label, name_key: String) -> Control:
	var tile: PanelContainer = PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = UiKit.pill_style(UiKit.CONTAINER_HIGH, 16)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 5
	tile.add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", -4)
	number.add_theme_color_override("font_color", UiKit.TEXT)
	number.add_theme_font_override("font", UiKit.heavy_font(0.8))
	number.add_theme_font_size_override("font_size", UiKit.font(19))
	number.add_theme_constant_override("outline_size", 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(number)
	var label: Label = UiKit.label(Localization.text(name_key), 11, Color("d8c2bf"))
	label.add_theme_constant_override("outline_size", 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	tile.add_child(column)
	return tile


# --- On-screen state ---

func _refresh() -> void:
	_turn_label.text = Localization.text("combat.turn", {"turn": combat.turn})
	var energy_text: String = "%d / %d" % [combat.energy, combat.energy_per_turn]
	if energy_text != _energy_label.text and not _energy_label.text.is_empty() and _energy_core != null:
		# Spending or regaining energy squashes the cookie and turns it briefly into a burst.
		_energy_core.pulse()
		_energy_core.morph_to(MorphShape.Shape.SUNNY, PI / 6)
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if is_instance_valid(_energy_core):
				_energy_core.morph_to(MorphShape.Shape.COOKIE_9, PI / 6))
	_energy_label.text = energy_text
	_draw_label.text = str(combat.piles.draw_pile.size())
	_discard_label.text = str(combat.piles.discard_pile.size())
	_exhausted_label.text = str(combat.piles.exhausted.size())
	end_turn_button.disabled = combat.phase != Combat.Phase.PLAYER_TURN
	_breach.visible = combat.has_breach()
	_breach.show_value(combat.breach)
	_player_view.refresh(_sanity_text(combat.player.sanity))
	_refresh_allies()
	_refresh_enemies()
	_refresh_hand()
	if combat.is_over() and not _overlay.visible:
		_show_result()


func _sanity_text(sanity: int) -> String:
	return Localization.text("combat.sanity", {"sanity": sanity, "max": Player.MAX_SANITY})


func _show_result() -> void:
	var won: bool = combat.phase == Combat.Phase.WON
	Fx.sound("win" if won else "lose")
	_overlay_title.text = Localization.text("combat.won" if won else "combat.lost")
	_overlay_title.add_theme_color_override("font_color", UiKit.HEAL if won else UiKit.BLOOD)
	_overlay.show()
	if not Fx.animations:
		return
	_overlay.modulate.a = 0.0
	create_tween().tween_property(_overlay, "modulate:a", 1.0, 0.5)
	continue_button.modulate.a = 0.0
	create_tween().tween_property(continue_button, "modulate:a", 1.0, 0.4).set_delay(1.0)
	_overlay_title.pivot_offset = _overlay_title.size / 2
	if won:
		# A boss or a large anomaly: a bigger flash and more slow motion.
		var big: bool = combat.enemies.any(func(enemy: Enemy) -> bool: return enemy.def.max_hp >= 100)
		Fx.triumph(big)
		Fx.splash(self, get_global_rect().get_center(), UiKit.GOLD, 40 if big else 20)
		if not Settings.reduce_motion:
			_overlay_title.scale = Vector2(2.4, 2.4)
			create_tween().tween_property(_overlay_title, "scale", Vector2.ONE, 0.45) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	# Defeat: the camera loses its signal and the text shakes among interference.
	Fx.signal_lost()
	if Settings.reduce_motion:
		return
	await get_tree().process_frame
	var origin: Vector2 = _overlay_title.position
	var jitter: Tween = create_tween()
	for i: int in 14:
		var offset: Vector2 = Vector2(randf_range(-14, 14), randf_range(-3, 3)) * (1.0 - i / 14.0)
		jitter.tween_property(_overlay_title, "position", origin + offset, 0.05)
		jitter.parallel().tween_property(_overlay_title, "modulate:a", randf_range(0.3, 1.0), 0.05)
	jitter.tween_property(_overlay_title, "modulate:a", 1.0, 0.1)
	jitter.parallel().tween_property(_overlay_title, "position", origin, 0.1)


func _refresh_allies() -> void:
	UiKit.clear(_allies)
	for ally: Ally in combat.allies:
		var portrait: Control = UiKit.art("enemies", ally.def.id, UiKit.HEAL, Vector2(80, 88))
		portrait.mouse_filter = Control.MOUSE_FILTER_PASS
		portrait.tooltip_text = Localization.text("combat.ally", {
			"name": Localization.text(ally.def.name_key()), "turns": ally.turns_left})
		_allies.add_child(portrait)
		var turns: Label = UiKit.label("× %d" % ally.turns_left, 15, UiKit.HEAL)
		turns.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_allies.add_child(turns)


func _refresh_enemies() -> void:
	_add_missing_enemy_views()
	for i: int in enemy_views.size():
		var enemy: Enemy = combat.enemies[i]
		var extra: String = ""
		if enemy.def.containment > 0:
			extra = Localization.text("combat.containment", {"amount": enemy.containment})
		elif enemy.def.trait_id == "observed":
			extra = Localization.text("combat.watch", {"cost": combat.energy_to_watch(enemy)})
		elif enemy.def.trait_id == "intangible":
			extra = Localization.text("combat.intangible", {
				"turns": maxi(1, enemy.def.withdraws - combat.turn + 1)})
		elif not enemy.adapted_to.is_empty():
			extra = Localization.text("combat.adapted", {
				"card": Localization.text("card.%s.name" % enemy.adapted_to)})
		if enemy.def.trait_id == "shy" and not enemy.provoked:
			extra = Localization.text("combat.docile") + " · " + extra
		enemy_views[i].refresh(extra, combat.perceived_intent_of(enemy))
		enemy_views[i].set_frozen(enemy.def.trait_id == "observed")
		# Makes room for reinforcements; the last one to fall stays in view.
		enemy_views[i].visible = enemy.is_alive() or combat.is_over()


func _refresh_hand() -> void:
	_select(null)
	UiKit.clear(_hand)
	var count: int = combat.piles.hand.size()
	var gap: float = 8.0
	if count > 1:
		gap = minf(gap, (HAND_WIDTH - CardView.SIZE.x * count) / (count - 1))
	_hand.add_theme_constant_override("separation", floori(gap))
	var delay: float = 0.0
	for card: CardInstance in combat.piles.hand:
		var view: CardView = CardView.new()
		view.setup(card.def, _is_playable(card), _card_text(card.def))
		view.card = card
		view.draggable = true
		view.size_flags_vertical = Control.SIZE_SHRINK_END
		view.clicked.connect(_on_card_clicked)
		if _hand.get_child_count() < 9:
			view.set_hotkey(_hand.get_child_count() + 1)
		_hand.add_child(view)
		if not _cards_shown.has(card):
			_animate_draw(view, delay)
			delay += 0.06
	_cards_shown = combat.piles.hand.duplicate()


## The new card spins in from the deck.
func _animate_draw(view: CardView, delay: float) -> void:
	if not Fx.animations:
		return
	var final_alpha: float = view.modulate.a
	view.modulate.a = 0.0
	view.scale = Vector2(0.4, 0.4)
	view.rotation = -0.5
	var tween: Tween = view.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void: Fx.sound("draw", -10.0))
	tween.tween_property(view, "modulate:a", final_alpha, 0.1)
	tween.parallel().tween_property(view, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(view, "rotation", 0.0, 0.2)


func _card_text(def: CardDef) -> String:
	var madness: int = combat.player.madness_level()
	var values: Dictionary = def.text_values_at(madness)
	if values.has("damage"):
		var base: int = values["damage"]
		for effect: Dictionary in def.effects_at(madness):
			if effect["type"] == "damage":
				base += combat.bonus_of(effect, combat.player)
		values["damage"] = combat.damage_for(base, combat.player, null)
	if values.has("block"):
		var block: int = values["block"]
		values["block"] = block + combat.player.status("resolve")
	return Localization.text(def.text_key_at(madness), values)


# --- Player actions ---

## Whether the card can be played on any target.
func _is_playable(card: CardInstance) -> bool:
	var living: Array[Enemy] = combat.living_enemies()
	return not living.is_empty() and combat.can_play(card, living[0])


func _needs_target(card: CardInstance) -> bool:
	return card.def.needs_target(combat.player.madness_level())


## Actual target: with a single living enemy there is no need to aim.
func _resolve_target(card: CardInstance, chosen: Enemy) -> Enemy:
	if not _needs_target(card):
		return null
	var living: Array[Enemy] = combat.living_enemies()
	if chosen == null and living.size() == 1:
		return living[0]
	return chosen


func _can_drop(_at_position: Vector2, data: Variant, chosen: Enemy) -> bool:
	if _busy or not data is CardView:
		return false
	var view: CardView = data
	return view.card != null and combat.can_play(view.card, _resolve_target(view.card, chosen))


func _drop(_at_position: Vector2, data: Variant, chosen: Enemy) -> void:
	var view: CardView = data
	_play(view.card, chosen)


func _play(card: CardInstance, chosen: Enemy) -> void:
	if _busy:
		return
	var target: Enemy = _resolve_target(card, chosen)
	if not combat.play_card(card, target):
		return
	_select(null)
	_throw_card(card, target)
	await _play_events()
	_refresh()


func _on_end_turn_pressed() -> void:
	if _busy:
		return
	_select(null)
	_discard_hand()
	combat.end_turn()
	await _play_events()
	_refresh()


func _select(view: CardView) -> void:
	if _selected != null:
		_selected.set_selected(false)
	_selected = view
	if view != null:
		Fx.sound("card", -10.0)
		view.set_selected(true)
	for enemy_view: CombatantView in enemy_views:
		enemy_view.set_highlighted(view != null and _needs_target(view.card)
				and enemy_view.combatant.is_alive())


func _on_card_clicked(view: CardView) -> void:
	if not _busy:
		_select(null if view == _selected else view)


func _on_target_clicked(chosen: Enemy) -> void:
	if _selected != null:
		_play(_selected.card, chosen)


## Keyboard: 1-9 picks a card and then a target; Enter or E ends the turn;
## Esc cancels the choice or opens the options.
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _busy or is_overlay_visible():
		return
	var number: int = key.keycode - KEY_1
	if number >= 0 and number < 9:
		get_viewport().set_input_as_handled()
		_on_number(number)
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		_on_end_turn_pressed()
	elif key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _selected != null:
			_select(null)
		elif get_parent() is Main:
			(get_parent() as Main).open_options()


func _on_number(index: int) -> void:
	var views: Array[CardView] = card_views()
	if _selected == null or not _needs_target(_selected.card):
		# Pressing the same card twice plays it when it needs no target.
		if _selected != null and index < views.size() and views[index] == _selected:
			_on_target_clicked(null)
		elif index < views.size():
			_select(views[index])
		return
	var living: Array[Enemy] = combat.living_enemies()
	if index < living.size():
		_on_target_clicked(living[index])


func _on_background_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		_on_target_clicked(null)


# --- Animating events ---

## Throws the played card towards its target.
func _throw_card(card: CardInstance, target: Enemy) -> void:
	Fx.sound("card")
	if not Fx.animations:
		return
	for view: CardView in card_views():
		if view.card != card:
			continue
		var start: Vector2 = view.global_position
		_hand.remove_child(view)
		_stage.add_child(view)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.global_position = start
		view.z_index = 6
		var goal: Vector2 = (_view_of(target.id) if target != null else _player_view).center()
		var tween: Tween = view.create_tween().set_parallel()
		tween.tween_property(view, "global_position",
				goal - Vector2(CardView.SIZE.x / 2.0, CardView.SIZE.y), 0.2).set_ease(Tween.EASE_IN)
		tween.tween_property(view, "scale", Vector2(0.45, 0.45), 0.2)
		tween.tween_property(view, "modulate:a", 0.0, 0.12).set_delay(0.12)
		tween.chain().tween_callback(view.queue_free)


func _discard_hand() -> void:
	if not Fx.animations:
		return
	for view: CardView in card_views():
		var tween: Tween = view.create_tween().set_parallel()
		tween.tween_property(view, "modulate:a", 0.0, 0.2)
		tween.tween_property(view, "scale", Vector2(0.5, 0.5), 0.2)


func _play_events() -> void:
	_busy = true
	end_turn_button.disabled = true
	if Fx.animations:
		await get_tree().create_timer(0.16 / Settings.speed()).timeout
	while not _events.is_empty():
		var event: Dictionary = _events.pop_front()
		var wait: float = _show_event(event)
		if Fx.animations and wait > 0.0:
			await get_tree().create_timer(wait / Settings.speed()).timeout
	_busy = false


## Shows an event and returns how long to wait before the next one.
func _show_event(event: Dictionary) -> float:
	var view: CombatantView = _view_of(str(event.get("target", "")))
	if event.has("hp"):
		var hp: int = event["hp"]
		var block: int = event["block"]
		view.show_values(hp, block)
	match str(event["type"]):
		"hit":
			return _show_hit(event, view)
		"poison", "hp_lost":
			var color: Color = Color("a8d05a") if event["type"] == "poison" else UiKit.BLOOD
			_float_text(view, "-%d" % event["lost"], color)
			view.play_pulse(color)
			Fx.sound("status")
			return 0.3
		"block":
			_float_text(view, "+%d" % event["amount"], UiKit.BLOCK)
			view.play_pulse(UiKit.BLOCK)
			Fx.sound("block")
			return 0.22
		"heal":
			_float_text(view, "+%d" % event["amount"], UiKit.HEAL)
			view.play_pulse(UiKit.HEAL)
			Fx.sound("heal")
			return 0.25
		"status":
			_float_text(view, "%s +%d" % [Localization.text("status.%s" % event["status"]),
				event["amount"]], UiKit.GOLD)
			Fx.sound("status", -8.0)
			return 0.25
		"sanity":
			return _show_sanity(event)
		"turret":
			_float_text(_view_of(combat.player.id), Localization.text("status.turret"), UiKit.GOLD)
			Fx.sound("card", -6.0)
			return 0.2
		"madness_gained":
			_show_banner(Localization.text("combat.madness_gained", {
				"card": Localization.text("card.%s.name" % event["card"])}), UiKit.MIND)
			return 0.9
		"provoked":
			Fx.sound("breach")
			Fx.flash(Color("f0e8e0"), 0.6, 0.7)
			Fx.shake(_stage, 14.0)
			_show_banner(Localization.text("combat.provoked"), UiKit.BLOOD)
			return 1.2
		"adapted":
			_float_text(view, Localization.text("combat.adapted", {
				"card": Localization.text("card.%s.name" % event["card"])}), UiKit.ALARM)
			view.play_pulse(UiKit.ALARM)
			return 0.4
		"containment":
			_float_text(view, "-%d" % event["amount"], UiKit.MIND)
			view.play_pulse(UiKit.MIND)
			Fx.sound("contain", -8.0)
			return 0.3
		"contain_failed":
			_float_text(view, Localization.text("combat.contain_failed"), UiKit.MUTED)
			return 0.4
		"contained":
			view.play_contained()
			Fx.sound("contain")
			_show_banner(Localization.text("combat.contained"), UiKit.HEAL)
			return 0.8
		"phased":
			_float_text(view, Localization.text("combat.phased"), UiKit.MUTED)
			view.play_pulse(Color("3a3020"))
			return 0.35
		"withdrew":
			Fx.sound("death", -6.0)
			_show_banner(Localization.text("combat.withdrew"), UiKit.MUTED)
			if Fx.animations:
				var sink: Tween = view.create_tween().set_parallel()
				sink.tween_property(view, "modulate", Color(0.1, 0.07, 0.04, 0.0), 1.0)
				sink.tween_property(view, "position:y", view.position.y + 60, 1.0)
			return 1.1
		"died":
			view.play_death()
			Fx.sound("death")
			return 0.65
		_:
			return _show_room_event(event)


## Events of the room or of an enemy that do not affect a target.
func _show_room_event(event: Dictionary) -> float:
	match str(event["type"]):
		"enemy_moved":
			var enemy: Enemy = _view_of(str(event["enemy"])).combatant as Enemy
			var attacks: bool = enemy.effects_of(str(event["move"])).any(
					func(effect: Dictionary) -> bool: return effect["type"] == "damage")
			if enemy.def.trait_id == "observed":
				Fx.blink()
				_show_banner(Localization.text("combat.blinked"), UiKit.BLOOD)
				_lunge_later(enemy.id, 0.3 if attacks else -1.0)
				return 0.5
			if attacks:
				_lunge_later(enemy.id, 0.0)
				return 0.19
			_view_of(enemy.id).play_pulse(UiKit.GOLD)
			return 0.15
		"frozen":
			_float_text(_view_of(str(event["target"])), Localization.text("combat.frozen"), UiKit.BLOCK)
			return 0.5
		"breach_changed":
			var breach: int = event["breach"]
			_breach.show_value(breach)
		"breach":
			Fx.sound("breach")
			Fx.flash(Color("d01808"), 0.5, 1.0)
			Fx.shake(_stage, 12.0)
			_show_banner(Localization.text("breach.%s.name" % event["breach"]), UiKit.ALARM)
			return 1.1
		"reinforcement":
			_add_missing_enemy_views()
			_view_of(str(event["enemy"])).play_arrival()
			return 0.4
		"cards_added":
			_show_banner(Localization.text("combat.cards_added", {
				"card": Localization.text("card.%s.name" % event["card"])}), UiKit.MIND)
			return 0.7
		"ally_moved":
			return 0.2
	return 0.0


func _lunge_later(enemy_id: String, delay: float) -> void:
	if delay < 0.0 or not Fx.animations:
		return
	if delay > 0.0:
		await get_tree().create_timer(delay / Settings.speed()).timeout
	_view_of(enemy_id).play_lunge()


func _show_hit(event: Dictionary, view: CombatantView) -> float:
	var lost: int = event["lost"]
	if event["source"] == combat.player.id:
		_player_view.play_lunge()
	if lost > 0:
		_float_text(view, "-%d" % lost, UiKit.BLOOD)
		Fx.splash(_stage, view.center(), Color("9c1c14"), clampi(10 + lost * 2, 12, 50))
		Fx.sound("hit")
	else:
		_float_text(view, Localization.text("combat.blocked"), UiKit.BLOCK)
		Fx.sound("block")
	view.play_hit(lost * 2.0)
	if view == _player_view and lost > 0:
		Fx.flash(Color("b01008"), clampf(lost / 45.0, 0.12, 0.5))
		Fx.shake(_stage, clampf(lost * 0.8, 3.0, 18.0))
	return 0.27


func _show_sanity(event: Dictionary) -> float:
	var sanity: int = event["sanity"]
	_float_text(_player_view, "%+d" % event["amount"], UiKit.MIND)
	_player_view.refresh(_sanity_text(sanity))
	if event["amount"] < 0:
		Fx.sound("sanity")
		Fx.flash(Color("4a1060"), 0.3, 0.6)
	else:
		Fx.sound("heal")
	if _madness_shown != combat.player.madness_level():
		_madness_shown = combat.player.madness_level()
		Fx.set_madness(_madness_shown)
	return 0.35


func _view_of(id: String) -> CombatantView:
	for view: CombatantView in enemy_views:
		if view.combatant.id == id:
			return view
	return _player_view


func _show_banner(content: String, color: Color) -> void:
	_banner.text = content
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 1.0
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(1.1)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


## Text that rises and fades over a figure.
func _float_text(origin: CombatantView, content: String, color: Color) -> void:
	if not Fx.animations:
		return
	var popup: Label = UiKit.label(content, 30, color)
	popup.add_theme_constant_override("outline_size", 10)
	popup.z_index = 7
	add_child(popup)
	popup.global_position = origin.center() - popup.get_minimum_size() / 2.0 \
			+ Vector2(randf_range(-18, 18), -30)
	popup.pivot_offset = popup.get_minimum_size() / 2.0
	popup.scale = Vector2(1.6, 1.6)
	var tween: Tween = popup.create_tween()
	tween.tween_property(popup, "scale", Vector2.ONE, 0.14)
	tween.tween_property(popup, "position:y", -70.0, 0.75).as_relative()
	tween.parallel().tween_property(popup, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN) \
			.set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(popup.queue_free)
