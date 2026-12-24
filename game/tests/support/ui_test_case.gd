class_name UiTestCase
extends TestCase
## Helpers to drive the UI with real mouse events.


func _frames() -> void:
	for i: int in 2:
		await tree.process_frame


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _button(position: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0 as MouseButtonMask
	event.pressed = pressed
	event.position = position
	event.global_position = position
	tree.root.push_input(event, true)


func _move(from: Vector2, to: Vector2, dragging: bool) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if dragging else 0 as MouseButtonMask
	event.position = to
	event.global_position = to
	event.relative = to - from
	tree.root.push_input(event, true)


func _click(control: Control) -> void:
	var point: Vector2 = _center(control)
	_move(point, point, false)
	_button(point, true)
	_button(point, false)
	await _frames()


func _drag(control: Control, to: Vector2) -> void:
	var from: Vector2 = _center(control)
	_move(from, from, false)
	_button(from, true)
	_move(from, from + Vector2(0, -20), true)
	_move(from + Vector2(0, -20), to, true)
	_button(to, false)
	await _frames()
