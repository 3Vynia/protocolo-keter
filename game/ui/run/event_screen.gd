class_name EventScreen
extends Screen
## Narrative event: illustration, text and choices, and then its outcome.

var buttons: Array[Button] = []
var _run: Run
var _header: RunHeader = RunHeader.new()
var _text: Label
var _options: VBoxContainer
## While the text is being typed, a click anywhere completes it.
var _typing: Tween
var _catcher: Control = Control.new()


func setup(run: Run) -> void:
	_run = run
	build("zone_%d" % run.zone, 0.72)
	_header.setup(run, self)
	content.add_child(_header)
	var column: VBoxContainer = centered()
	column.add_theme_constant_override("separation", 12)
	title(Localization.text(run.event.title_key()), column, 30, UiKit.BLOOD)
	var frame: PanelContainer = UiKit.panel(Color("6a3a34"), 5)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_child(UiKit.art("events", run.event.id, Color("2a1c1c"), Vector2(600, 268) if run.event.choices.size() < 5 else Vector2(380, 170)))
	column.add_child(frame)
	_text = UiKit.paragraph(Localization.text(run.event.text_key()), 900, 18)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)
	_options = VBoxContainer.new()
	# With many choices things must be tightened so they fit.
	_options.add_theme_constant_override("separation", 8 if run.event.choices.size() < 5 else 3)
	column.add_child(_options)
	for choice: EventDef.Choice in run.event.choices:
		var label: String = Localization.text(run.event.choice_key(choice), choice.text_values())
		_add_option(label, _pick.bind(choice), run.can_choose(choice))
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed:
			_finish_typing())
	add_child(_catcher)
	_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catcher.hide()
	_type_text()


## Types the text letter by letter with a soft clicking; then the choices come in.
func _type_text() -> void:
	if not Fx.animations:
		return
	for option: Node in _options.get_children():
		(option as CanvasItem).modulate.a = 0.0
	_catcher.show()
	_text.visible_characters = 0
	var total: int = _text.get_total_character_count()
	var last: Array[int] = [0]
	_typing = create_tween()
	_typing.tween_method(func(shown: float) -> void:
		_text.visible_characters = int(shown)
		if int(shown) - last[0] >= 5:
			last[0] = int(shown)
			Fx.sound("hover", -22.0),
			0.0, float(total), total / 55.0)
	_typing.tween_callback(_finish_typing)


func _finish_typing() -> void:
	if not _catcher.visible:
		return
	_catcher.hide()
	if _typing != null:
		_typing.kill()
	_text.visible_characters = -1
	var options: Array[Node] = _options.get_children()
	for option: Node in options:
		(option as CanvasItem).modulate.a = 1.0
	stagger(options, 0.08, 26.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and _catcher.visible:
		_finish_typing()
		get_viewport().set_input_as_handled()


## "You gain: Guilt", with the explanation on hover.
func _change_line(change: Dictionary) -> Label:
	var item_name: String
	var help: String
	if change.has("card"):
		var card: CardDef = change["card"]
		item_name = UiKit.card_name(card)
		help = UiKit.card_text(card, _run.player.madness_level())
	else:
		var relic: RelicDef = change["relic"]
		item_name = Localization.text(relic.name_key())
		help = UiKit.relic_tooltip(relic)
	var kind: String = change["kind"]
	var line: Label = UiKit.label(Localization.text("event." + kind, {"name": item_name}), 17,
			UiKit.MUTED if kind == "lost" else UiKit.GOLD)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.tooltip_text = UiKit.wrap_lines(help)
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	return line


func _add_option(label: String, action: Callable, enabled: bool = true) -> void:
	var button: Button = UiKit.button(label, action, Vector2(900, 44 if _run.event.choices.size() < 5 else 40))
	button.disabled = not enabled
	buttons.append(button)
	_options.add_child(button)


## Some choices first ask for a card from the deck.
func _pick(choice: EventDef.Choice) -> void:
	if not choice.needs_card():
		_choose(choice, null)
		return
	var picker: CardPicker = CardPicker.open(self, _run, Localization.text("event.card_needed"),
			func(_card: CardInstance) -> bool: return true)
	picker.picked.connect(func(card: CardInstance) -> void: _choose(choice, card))


func _choose(choice: EventDef.Choice, card: CardInstance) -> void:
	var hp: int = _run.player.hp
	var sanity: int = _run.player.sanity
	_run.choose(choice, card)
	if _run.player.hp < hp:
		Fx.sound("hit")
		Fx.flash(Color("b01008"), 0.4, 0.6)
	if _run.player.sanity < sanity:
		Fx.sound("sanity")
		Fx.flash(Color("4a1060"), 0.35, 0.8)
	Fx.set_madness(_run.player.madness_level())
	_header.refresh()
	_text.text = Localization.text(_run.event.outcome_key(choice, _run.event_outcome))
	UiKit.clear(_options)
	buttons.clear()
	for change: Dictionary in _run.event_changes:
		var line: Label = _change_line(change)
		_options.add_child(line)
		if Fx.animations and not Settings.reduce_motion:
			line.pivot_offset = Vector2(450, 12)
			line.scale = Vector2(1.4, 1.4)
			line.create_tween().tween_property(line, "scale", Vector2.ONE, 0.4) \
					.set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not _run.event_changes.is_empty():
		Fx.sound("contain", -8.0)
	_add_option(Localization.text("ui.continue"), func() -> void:
		_run.leave_event()
		done.emit())
	_type_text()
