class_name RestScreen
extends Screen
## Rest: heal, upgrade a card or purge one.

var heal_button: Button
var upgrade_button: Button
var purge_button: Button
var _run: Run
var _header: RunHeader = RunHeader.new()
var _busy: bool = false


func setup(run: Run) -> void:
	_run = run
	build("rest", 0.3)
	_header.setup(run, self)
	content.add_child(_header)
	var column: VBoxContainer = centered(true)
	title(Localization.text("rest.title"), column, 34, UiKit.HEAL)
	var text: Label = UiKit.paragraph(Localization.text("rest.text"), 720, 18)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(text)
	heal_button = _add(column, Localization.text("rest.heal", {
		"hp": run.rest_heal_amount(), "sanity": Run.REST_SANITY}), _heal)
	upgrade_button = _add(column, Localization.text("rest.upgrade"), _pick_upgrade)
	upgrade_button.disabled = not run.deck.any(
			func(card: CardInstance) -> bool: return card.can_upgrade())
	purge_button = _add(column, Localization.text("rest.purge"), _pick_purge)
	stagger([heal_button, upgrade_button, purge_button], 0.1, 30.0)


## Heal: green pulse, health and Sanity rise in the bar and then it moves on.
func _heal() -> void:
	if _busy:
		return
	_busy = true
	_run.rest_heal()
	Fx.sound("heal")
	Fx.set_madness(_run.player.madness_level())
	if not Fx.animations:
		done.emit()
		return
	_header.refresh()
	Fx.flash(Color(0.35, 0.9, 0.45), 0.35, 0.9)
	Fx.splash(self, heal_button.get_global_rect().get_center(), UiKit.HEAL, 26)
	for button: Button in [heal_button, upgrade_button, purge_button]:
		button.disabled = true
	await get_tree().create_timer(1.0).timeout
	done.emit()


## Upgrade: the card appears large, glows and gives off sparks before moving on.
func _show_upgraded(card: CardInstance) -> void:
	if not Fx.animations:
		done.emit()
		return
	_busy = true
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.create_tween().tween_property(shade, "color:a", 0.7, 0.25)
	var view: CardView = CardView.new()
	view.setup(card.def, true, UiKit.card_text(card.def, _run.player.madness_level()))
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(view)
	await get_tree().process_frame
	view.pivot_offset = view.size / 2
	view.position = (size - view.size) / 2
	view.scale = Vector2(0.6, 0.6)
	view.modulate = Color(2.2, 2.0, 1.4)
	var tween: Tween = view.create_tween().set_parallel()
	tween.tween_property(view, "scale", Vector2(1.6, 1.6), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "modulate", Color.WHITE, 0.8)
	Fx.splash(self, get_global_rect().get_center(), UiKit.GOLD, 34)
	Fx.flash(Color(1.0, 0.9, 0.6), 0.25, 0.5)
	await get_tree().create_timer(1.3).timeout
	done.emit()


func _add(column: VBoxContainer, label: String, action: Callable) -> Button:
	var button: Button = UiKit.button(label, action, Vector2(560, 56))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	return button


## Shows the cards already upgraded, to see what is gained.
func _pick_upgrade() -> void:
	var picker: CardPicker = CardPicker.open(self, _run, Localization.text("rest.upgrade_pick"),
			func(card: CardInstance) -> bool: return card.can_upgrade(), true)
	picker.picked.connect(func(card: CardInstance) -> void:
		_run.rest_upgrade(card)
		Fx.sound("contain")
		_show_upgraded(card))


func _pick_purge() -> void:
	var picker: CardPicker = CardPicker.open(self, _run, Localization.text("shop.purge_pick"),
			func(_card: CardInstance) -> bool: return true)
	picker.picked.connect(func(card: CardInstance) -> void:
		_run.rest_purge(card)
		Fx.sound("death")
		done.emit())
