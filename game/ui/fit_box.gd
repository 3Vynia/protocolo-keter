class_name FitBox
extends Container
## Centres its only child and, if it does not fit, shrinks it just enough to fit (down
## to MIN_SCALE). This way a screen designed for 1280 × 720 works in shorter,
## narrower windows or with large text, without being cut off.

const MIN_SCALE: float = 0.6

## Pinned to the left edge instead of centred (title menu).
var align_left: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	for child: Node in get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		var wanted: Vector2 = control.get_combined_minimum_size()
		var fit: float = 1.0
		if wanted.x > 0.0 and wanted.y > 0.0:
			fit = clampf(minf(size.x / wanted.x, size.y / wanted.y), MIN_SCALE, 1.0)
		var shown: Vector2 = wanted * fit
		var corner: Vector2 = (size - shown) / 2.0
		if align_left:
			corner.x = 0.0
		fit_child_in_rect(control, Rect2(corner, wanted))
		control.pivot_offset = Vector2.ZERO
		control.scale = Vector2.ONE * fit
