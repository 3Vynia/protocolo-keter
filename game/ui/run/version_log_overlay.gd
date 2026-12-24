class_name VersionLogOverlay
extends PageOverlay
## Version log: the update status on top, then every version as a card that
## folds open. Only the build's own version starts open, so the page stays short.

## Colour of each kind of change.
const KIND_COLORS: Dictionary[String, Color] = {
	"new": Color("a8d59e"), "changed": Color("a3c9ff"), "fixed": Color("ffcf6a")}

## Fold button of each version card, by version.
var toggles: Dictionary[String, Button] = {}
## Bullet list of each version card, by version.
var bodies: Dictionary[String, Control] = {}
var update_label: Label
var update_button: Button
var _checker: UpdateChecker
var _indicator: LoadingIndicator


static func open(parent: Control) -> VersionLogOverlay:
	var page: VersionLogOverlay = VersionLogOverlay.new()
	page.build(parent, Localization.text("versions.first"), Localization.text("versions.second"))
	page._fill()
	return page


func _fill() -> void:
	if UpdateChecker.supported():
		column.add_child(_update_card())
	var errors: Array[String] = []
	var current: String = Changelog.current_version()
	for item: Dictionary in Changelog.load_file(errors).entries:
		column.add_child(_version_card(item, str(item["version"]) == current))


func _update_card() -> Control:
	var panel: PanelContainer = PageOverlay.card(Color("3d3000"), 28)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	panel.add_child(line)
	# A Material loading indicator: it morphs while checking and rests otherwise.
	_indicator = LoadingIndicator.new()
	_indicator.fill = Color("ffe08b")
	_indicator.custom_minimum_size = Vector2(30, 30)
	_indicator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_indicator)
	update_label = UiKit.label("", 16, Color("ffe08b"))
	update_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	update_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	update_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(update_label)
	update_button = UiKit.shaped_button("", _update_action, Color("ffe08b"), Color("3d3000"), [999, 999, 999, 999], 42)
	update_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	update_button.name = "Update"
	line.add_child(update_button)
	_show_update_state()
	return panel


func _version_card(item: Dictionary, current: bool) -> Control:
	var version: String = str(item["version"])
	var groups: Dictionary[String, Array] = Changelog.grouped(item, Localization.current())
	var panel: PanelContainer = PageOverlay.card(UiKit.CONTAINER_HIGH if current else UiKit.CONTAINER,
			36 if current else 26)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	panel.add_child(rows)
	# The whole header is the fold button.
	var header: Button = Button.new()
	header.flat = true
	header.focus_mode = Control.FOCUS_ALL
	header.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	header.custom_minimum_size.y = 40
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		header.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	rows.add_child(header)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var number: PanelContainer = UiKit.chip(version, UiKit.PRIMARY if current else UiKit.SECONDARY,
			UiKit.ON_PRIMARY if current else Color("ffdad5"), 18)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(number)
	if current:
		var tag: PanelContainer = UiKit.chip(Localization.text("versions.current"), Color("1e3a1c"), Color("a8d59e"), 13)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_child(tag)
	var date: Label = UiKit.label(str(item.get("date", "")), 14, UiKit.MUTED)
	date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(date)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	# How many of each kind, as small coloured pills.
	for kind: String in Changelog.KINDS:
		var amount: int = groups[kind].size()
		if amount == 0:
			continue
		var count: PanelContainer = UiKit.chip("%s · %d" % [Localization.text("versions.kind.%s" % kind), amount],
				KIND_COLORS[kind].darkened(0.7), KIND_COLORS[kind], 12)
		count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_child(count)
	var arrow: Label = UiKit.label("▾", 22, UiKit.TEXT)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.pivot_offset = Vector2(8, 14)
	bar.add_child(arrow)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	for kind: String in Changelog.KINDS:
		if groups[kind].is_empty():
			continue
		var heading: Label = UiKit.label(Localization.text("versions.kind.%s" % kind), 15, KIND_COLORS[kind])
		heading.add_theme_font_override("font", UiKit.heavy_font(0.7))
		heading.add_theme_constant_override("outline_size", 0)
		body.add_child(heading)
		for text: Variant in groups[kind]:
			body.add_child(UiKit.bullet(str(text), column.custom_minimum_size.x - 110, Color("d8c2bf"), KIND_COLORS[kind]))
	rows.add_child(body)
	body.visible = current
	arrow.rotation_degrees = 0.0 if current else -90.0
	header.pressed.connect(func() -> void:
		Fx.sound("click")
		body.visible = not body.visible
		var target: float = 0.0 if body.visible else -90.0
		if Fx.animations and not Settings.reduce_motion:
			create_tween().tween_property(arrow, "rotation_degrees", target, 0.2).set_trans(Tween.TRANS_BACK)
			if body.visible:
				body.modulate.a = 0.0
				create_tween().tween_property(body, "modulate:a", 1.0, 0.2)
		else:
			arrow.rotation_degrees = target)
	toggles[version] = header
	bodies[version] = body
	return panel


func _show_update_state() -> void:
	if update_label == null or not is_instance_valid(update_label):
		return
	var key: String = "update.idle"
	var action_key: String = "update.check_now"
	match UpdateChecker.state:
		UpdateChecker.State.CHECKING:
			key = "update.checking"
		UpdateChecker.State.LATEST:
			key = "update.latest"
		UpdateChecker.State.AVAILABLE:
			key = "update.available"
			action_key = "update.download"
		UpdateChecker.State.FAILED:
			key = "update.failed"
	update_label.text = Localization.text(key, {"version": UpdateChecker.latest_version})
	update_button.text = Localization.text(action_key)
	update_button.disabled = UpdateChecker.state == UpdateChecker.State.CHECKING
	if _indicator != null:
		_indicator.set_running(UpdateChecker.state == UpdateChecker.State.CHECKING)


func _update_action() -> void:
	if UpdateChecker.state == UpdateChecker.State.AVAILABLE:
		OS.shell_open(UpdateChecker.download_url)
		return
	if _checker == null:
		_checker = UpdateChecker.new()
		add_child(_checker)
		_checker.finished.connect(_show_update_state)
	_checker.check()
	_show_update_state()
