class_name RewardScreen
extends Screen
## Loot after a combat: supplies, a relic and a card to choose.

var card_views: Array[CardView] = []
var skip_button: Button
## While the cards are being dealt or one is being chosen, clicks are ignored.
var _choosing: bool = false


func setup(run: Run) -> void:
	build("zone_%d" % run.zone, 0.6)
	var header: RunHeader = RunHeader.new()
	header.setup(run, self)
	content.add_child(header)
	var column: VBoxContainer = centered()
	title(Localization.text("reward.title"), column, 34, UiKit.GOLD)
	var loot: HBoxContainer = row(12)
	loot.add_child(UiKit.icon("supplies", 40))
	var supplies: Label = UiKit.label("+%d" % run.reward.supplies, 24, UiKit.GOLD)
	loot.add_child(supplies)
	var relic_icon: Control = null
	if run.reward.relic != null:
		relic_icon = UiKit.icon(run.reward.relic.id, 56)
		loot.add_child(relic_icon)
		loot.add_child(UiKit.label(UiKit.relic_tooltip(run.reward.relic), 16, UiKit.HEAL))
	column.add_child(loot)
	title(Localization.text("reward.choose"), column, 18, UiKit.MUTED)
	var cards: HBoxContainer = row(34)
	column.add_child(cards)
	for def: CardDef in run.reward.cards:
		var view: CardView = CardView.new()
		view.setup(def, true, UiKit.card_text(def, run.player.madness_level()))
		view.clicked.connect(func(chosen: CardView) -> void:
			if _choosing:
				return
			_choosing = true
			Fx.sound("card")
			run.take_reward_card(chosen.def)
			await _fly_away(chosen)
			done.emit())
		card_views.append(view)
		cards.add_child(view)
	skip_button = UiKit.button(Localization.text("reward.skip"), func() -> void:
		run.skip_reward_card()
		done.emit())
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(skip_button)
	if Fx.animations:
		_animate_loot(supplies, run.reward.supplies, relic_icon)
		_deal_cards()


## Supplies count up from zero and the relic appears with a burst of light.
func _animate_loot(supplies: Label, amount: int, relic_icon: Control) -> void:
	var count: Tween = create_tween()
	count.tween_method(func(value: float) -> void: supplies.text = "+%d" % roundi(value),
			0.0, float(amount), 0.7).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if relic_icon != null and not Settings.reduce_motion:
		relic_icon.pivot_offset = Vector2(28, 28)
		relic_icon.scale = Vector2.ZERO
		var pop: Tween = relic_icon.create_tween()
		pop.tween_property(relic_icon, "scale", Vector2(1.3, 1.3), 0.3).set_delay(0.6).set_trans(Tween.TRANS_BACK)
		pop.tween_property(relic_icon, "scale", Vector2.ONE, 0.2)
		pop.tween_callback(func() -> void:
			Fx.sound("heal", -8.0)
			Fx.splash(self, relic_icon.get_global_rect().get_center(), UiKit.HEAL, 14))


## The cards arrive face down and turn over one by one.
func _deal_cards() -> void:
	_choosing = true
	await get_tree().process_frame
	for i: int in card_views.size():
		var view: CardView = card_views[i]
		view.pivot_offset = view.size / 2
		var back: Panel = Panel.new()
		var style: StyleBoxFlat = UiKit.panel_style(Color("8a6a4a"), 3, 0)
		style.bg_color = Color("1c1214")
		back.add_theme_stylebox_override("panel", style)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(back)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_add_back_mark(back, view.size)
		var flip: Tween = view.create_tween()
		flip.tween_interval(0.35 + i * 0.28)
		flip.tween_callback(Fx.sound.bind("draw", -6.0))
		flip.tween_property(view, "scale:x", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
		flip.tween_callback(back.queue_free)
		flip.tween_property(view, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.35 + card_views.size() * 0.28 + 0.3).timeout
	_choosing = false


func _add_back_mark(back: Panel, card_size: Vector2) -> void:
	var image: Texture2D = UiKit.texture("brand", "scp_logo")
	if image == null:
		return
	var mark: TextureRect = TextureRect.new()
	mark.texture = image
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.modulate = Color(1, 1, 1, 0.55)
	var side: float = card_size.x * 0.6
	mark.size = Vector2(side, side)
	mark.position = (card_size - mark.size) / 2
	back.add_child(mark)


## The chosen card rises towards the deck; the others fall and dim.
func _fly_away(chosen: CardView) -> void:
	if not Fx.animations:
		return
	for view: CardView in card_views:
		view.pivot_offset = view.size / 2
		var tween: Tween = view.create_tween().set_parallel()
		if view == chosen:
			Fx.splash(self, view.get_global_rect().get_center(), UiKit.GOLD, 16)
			tween.tween_property(view, "position:y", view.position.y - 260, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tween.tween_property(view, "scale", Vector2(0.4, 0.4), 0.4)
			tween.tween_property(view, "modulate:a", 0.0, 0.4)
		else:
			tween.tween_property(view, "position:y", view.position.y + 80, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tween.tween_property(view, "modulate:a", 0.0, 0.3)
	await get_tree().create_timer(0.42).timeout
