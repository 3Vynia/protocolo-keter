class_name ZoomBox
extends Container
## Fits its only child to the available space: if there is spare room (tall or very large windows)
## it enlarges it up to MAX_SCALE; if there is not enough, it shrinks it down to MIN_SCALE.
## The child still fills the whole width; it rests at the bottom.

const MAX_SCALE: float = 1.8
const MIN_SCALE: float = 0.7

## How much extra height the child needs before it starts to grow.
var headroom: float = 1.15


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _get_minimum_size() -> Vector2:
	for child: Node in get_children():
		if child is Control and (child as Control).visible:
			return (child as Control).get_combined_minimum_size() * MIN_SCALE
	return Vector2.ZERO


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	for child: Node in get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		var wanted: Vector2 = control.get_combined_minimum_size()
		var zoom: float = 1.0
		if wanted.x > 0.0 and wanted.y > 0.0:
			var room: float = minf(size.y / wanted.y, size.x / wanted.x)
			zoom = clampf(room / headroom, 1.0, MAX_SCALE) if room >= headroom else clampf(room, MIN_SCALE, 1.0)
		var inner: Vector2 = size / zoom
		fit_child_in_rect(control, Rect2(Vector2(0, size.y - inner.y * zoom), inner))
		control.pivot_offset = Vector2.ZERO
		control.scale = Vector2.ONE * zoom
