class_name ShopScreen
extends Screen
## Shop: cards, relics and a purge.

var leave_button: Button
var buy_buttons: Array[Button] = []
var purge_button: Button
var _run: Run
var _header: RunHeader = RunHeader.new()
## What is shown of each item (card or relic), to animate it when bought.
var _shown: Dictionary[Run.ShopItem, Control] = {}
var _flicker: ColorRect = ColorRect.new()
var _time: float = 0.0


func setup(run: Run) -> void:
	_run = run
	build("shop", 0.35)
	_header.setup(run, self)
	content.add_child(_header)
	var column: VBoxContainer = centered(true)
	column.add_theme_constant_override("separation", 14)
	title(Localization.text("shop.title"), column, 30, UiKit.GOLD)
	title(Localization.text("shop.text"), column, 16, UiKit.MUTED)
	var cards: HBoxContainer = row(22)
	var relics: HBoxContainer = row(22)
	column.add_child(cards)
	column.add_child(relics)
	for item: Run.ShopItem in run.shop_items:
		var stand: VBoxContainer = VBoxContainer.new()
		stand.add_theme_constant_override("separation", 8)
		if item.card != null:
			var view: CardView = CardView.new()
			view.setup(item.card, true, UiKit.card_text(item.card))
			view.clicked.connect(func(_view: CardView) -> void: _buy(item))
			stand.add_child(view)
			_shown[item] = view
			cards.add_child(stand)
		else:
			var line: HBoxContainer = row(10)
			var relic_icon: Control = UiKit.icon(item.relic.id, 52)
			line.add_child(relic_icon)
			UiKit.add_hover_motion(relic_icon, 1.15)
			_shown[item] = line
			line.add_child(UiKit.paragraph(UiKit.relic_tooltip(item.relic), 230, 14))
			stand.add_child(line)
			relics.add_child(stand)
		var button: Button = UiKit.button("", _buy.bind(item), Vector2(140, 38))
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		buy_buttons.append(button)
		stand.add_child(button)
	var actions: HBoxContainer = row()
	column.add_child(actions)
	purge_button = UiKit.button("", _pick_purge, Vector2(330, 46))
	actions.add_child(purge_button)
	leave_button = UiKit.button(Localization.text("ui.leave"), func() -> void:
		run.leave_shop()
		done.emit())
	actions.add_child(leave_button)
	_refresh()
	# The shop light fails now and then.
	_flicker.color = Color(0, 0, 0, 0)
	_flicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flicker)
	move_child(_flicker, 2)
	_flicker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stands: Array[Node] = cards.get_children()
	stands.append_array(relics.get_children())
	stands.append(actions)
	stagger(stands, 0.07, 0.0)


func _process(delta: float) -> void:
	if not Fx.animations or Settings.reduce_motion:
		return
	_time += delta
	var dip: float = maxf(0.0, sin(_time * 1.7) * sin(_time * 7.3) * sin(_time * 0.37))
	_flicker.color.a = dip * 0.35


func _buy(item: Run.ShopItem) -> void:
	if item.sold:
		return
	var shown: Control = _shown.get(item) as Control
	if not _run.buy(item):
		# Not enough: the item shakes.
		Fx.sound("status", -10.0)
		if shown != null and Fx.animations and not Settings.reduce_motion:
			shown.pivot_offset = shown.size / 2
			var wiggle: Tween = shown.create_tween()
			for angle: float in [0.06, -0.05, 0.035, -0.02, 0.0]:
				wiggle.tween_property(shown, "rotation", angle, 0.05)
		return
	Fx.sound("contain")
	if shown != null and Fx.animations:
		# The bought item rises towards the bar and fades; then it stays dimmed in its place.
		Fx.splash(self, shown.get_global_rect().get_center(), UiKit.GOLD, 18)
		shown.pivot_offset = shown.size / 2
		var start: Vector2 = shown.position
		var fly: Tween = shown.create_tween().set_parallel()
		fly.tween_property(shown, "position", start + Vector2(0, -140), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		fly.tween_property(shown, "scale", Vector2(0.5, 0.5), 0.45)
		fly.tween_property(shown, "modulate:a", 0.0, 0.45)
		fly.chain().tween_callback(func() -> void:
			shown.position = start
			shown.scale = Vector2.ONE)
		fly.chain().tween_property(shown, "modulate:a", 0.3, 0.3)
	elif shown != null:
		shown.modulate.a = 0.3
	_refresh()


func _pick_purge() -> void:
	var picker: CardPicker = CardPicker.open(self, _run, Localization.text("shop.purge_pick"),
			func(_card: CardInstance) -> bool: return true)
	picker.picked.connect(func(card: CardInstance) -> void:
		_run.buy_purge(card)
		Fx.sound("death")
		Fx.splash(self, purge_button.get_global_rect().get_center(), Color("8c1913"), 30)
		Fx.flash(Color(0.55, 0.05, 0.05), 0.25, 0.3)
		_refresh())


func _refresh() -> void:
	_header.refresh()
	for i: int in buy_buttons.size():
		var item: Run.ShopItem = _run.shop_items[i]
		buy_buttons[i].text = Localization.text("shop.sold") if item.sold else \
				Localization.text("shop.price", {"price": item.price})
		buy_buttons[i].disabled = item.sold or item.price > _run.supplies
	purge_button.text = Localization.text("shop.purge", {"price": Run.PURGE_PRICE})
	purge_button.disabled = not _run.purge_available or _run.supplies < Run.PURGE_PRICE
