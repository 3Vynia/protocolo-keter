class_name BreachMeter
extends HBoxContainer
## Segmented Breach meter. It blinks when a breach is imminent.

var _cells: Array[Panel] = []
var _value: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = UiKit.wrap_lines(Localization.text("help.breach"))
	add_theme_constant_override("separation", 3)
	add_child(UiKit.icon("breach", 26))
	add_child(UiKit.label(Localization.text("combat.breach"), 15, UiKit.ALARM))
	for i: int in Combat.BREACH_MAX:
		# Pill segments: the first and last are rounder on the outside.
		var cell: Panel = Panel.new()
		cell.custom_minimum_size = Vector2(22, 16)
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cells.append(cell)
		add_child(cell)
	show_value(0)


func show_value(value: int) -> void:
	_value = value
	for i: int in _cells.size():
		var filled: Color = UiKit.ALARM.lerp(Color("e03020"), float(i) / _cells.size())
		var style: StyleBoxFlat = UiKit.pill_style(filled if i < value else UiKit.CONTAINER_HIGH, 4)
		if i == 0:
			style.corner_radius_top_left = 8
			style.corner_radius_bottom_left = 8
		if i == _cells.size() - 1:
			style.corner_radius_top_right = 8
			style.corner_radius_bottom_right = 8
		_cells[i].add_theme_stylebox_override("panel", style)


func _process(_delta: float) -> void:
	var urgent: bool = _value >= Combat.BREACH_MAX - 2
	modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.009) if urgent else 1.0
