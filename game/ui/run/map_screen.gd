class_name MapScreen
extends Screen
## Zone map. It adapts to the window: on wide screens it progresses from left
## to right; on tall screens, from bottom to top, as in games of the genre.

## Size of a room at the reference spacing (118 px between rooms).
const NODE_BASE: float = 62.0
## Free margin at the top (bar and title) and around the map.
const TOP: float = 132.0
const MARGIN: float = 36.0
const ROOM_COLORS: Dictionary[String, Color] = {
	"combat": Color("a8a39a"), "elite": Color("e05a4e"), "event": Color("c79be0"),
	"shop": Color("f0cc66"), "rest": Color("98d492"), "boss": Color("ff5040"),
}

var buttons: Dictionary[ZoneMap.Room, Button] = {}
var _run: Run
var _board: Control = Control.new()
## Up to which row the paths have been drawn (animated entrance).
var _reveal: float = float(ZoneMap.ROWS)
var _time: float = 0.0
var _leaving: bool = false
## Current layout: usable area, spacing between rows and columns, and orientation.
var _area: Rect2
var _step_row: float = 118.0
var _step_column: float = 118.0
var _vertical: bool = false
var _node: float = NODE_BASE
var _built_once: bool = false
var _built_for: Vector2 = Vector2.ZERO


func setup(run: Run) -> void:
	_run = run
	build("map", 0.0)
	var header: RunHeader = RunHeader.new()
	header.setup(run, self)
	content.add_child(header)
	title(Localization.text("map.title"), content, 24)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.draw.connect(_draw_board)
	if Fx.animations:
		_reveal = 0.0
		create_tween().tween_property(self, "_reveal", float(ZoneMap.ROWS), 1.1 if not Settings.reduce_motion else 0.3) \
				.set_delay(0.15).set_trans(Tween.TRANS_SINE)
	_build_board()
	_board.resized.connect(_build_board)


## Computes the layout for the current size and places the rooms and labels.
func _build_board() -> void:
	if _leaving:
		return
	var view: Vector2 = _board.size if _board.size.x > 10.0 else get_viewport_rect().size
	if view.is_equal_approx(_built_for):
		return
	_built_for = view
	_area = Rect2(Vector2(MARGIN, TOP), view - Vector2(MARGIN * 2.0, TOP + MARGIN))
	_vertical = _area.size.y > _area.size.x * 1.05
	var along: float = _area.size.y if _vertical else _area.size.x
	var across: float = _area.size.x if _vertical else _area.size.y
	# Rows along (plus the boss) and columns across, up to a maximum.
	_step_row = minf(along / (ZoneMap.ROWS + 1.2), 150.0)
	_step_column = minf(across / (ZoneMap.COLUMNS + 0.4), 170.0)
	_node = clampf(minf(_step_row, _step_column) * 0.56, 38.0, 74.0)
	for child: Node in _board.get_children():
		_board.remove_child(child)
		child.queue_free()
	buttons.clear()
	var available: Array[ZoneMap.Room] = _run.available_rooms()
	for map_row: int in _run.map.rows.size():
		for room: ZoneMap.Room in _run.map.rooms_in(map_row):
			_add_room(room, available.has(room))
	for floor_number: int in ZoneMap.FLOORS:
		var label: Label = UiKit.label(
				Localization.text("map.floor", {"floor": floor_number + 1}), 17, UiKit.MUTED)
		_board.add_child(label)
		var first: float = floor_number * ZoneMap.ROWS_PER_FLOOR
		if _vertical:
			label.position = _at(first - 0.45, -0.6) + Vector2(-10, -12)
		else:
			label.position = _at(first + 0.55, -0.6) + Vector2(-30, -14)
	_built_once = true
	_board.queue_redraw()


## Point on the map for a row (progress) and a column (width), as fractions.
func _at(row: float, column: float) -> Vector2:
	var span: float = _step_column * (ZoneMap.COLUMNS + 0.4)
	if _vertical:
		var left: float = _area.position.x + (_area.size.x - span) / 2.0
		return Vector2(left + (column + 0.7) * _step_column, _area.end.y - (row + 0.6) * _step_row)
	var top: float = _area.position.y + (_area.size.y - span) / 2.0
	return Vector2(_area.position.x + (row + 0.6) * _step_row, top + (column + 0.7) * _step_column)


func position_of(room: ZoneMap.Room) -> Vector2:
	if room.type == "boss":
		return _at(room.row + 0.15, (ZoneMap.COLUMNS - 1) / 2.0)
	# A fixed offset per room avoids a grid look.
	var jitter: int = (room.row * 7 + room.column * 13) % 5 - 2
	return _at(room.row, room.column) + Vector2(jitter * 4, jitter * 7) * (_node / NODE_BASE)


func _add_room(room: ZoneMap.Room, available: bool) -> void:
	var extent: float = _node * (1.7 if room.type == "boss" else 1.0)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(extent, extent)
	button.size = button.custom_minimum_size
	button.position = position_of(room) - button.size / 2.0
	button.pivot_offset = button.size / 2.0
	button.disabled = not available
	button.tooltip_text = UiKit.wrap_lines("%s\n%s" % [
		Localization.text("room.%s" % room.type), Localization.text("room.%s.desc" % room.type)])
	var color: Color = ROOM_COLORS[room.type]
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = UiKit.panel_style(color if available else color.darkened(0.45), 3, 0)
		style.set_corner_radius_all(int(extent / 2.0))
		style.bg_color = Color("1b1416") if state != "hover" else Color("47211c")
		if available:
			style.shadow_color = Color(color, 0.4)
			style.shadow_size = 12
		button.add_theme_stylebox_override(state, style)
	var icon: Control = UiKit.icon(room.type, extent * 0.62)
	button.add_child(icon)
	icon.position = Vector2.ONE * extent * 0.19
	icon.size = Vector2.ONE * extent * 0.62
	if not available:
		icon.modulate = Color(1, 1, 1, 0.45)
	if _run.visited.has(room):
		icon.modulate = Color(1, 0.3, 0.25, 0.8)
	button.pressed.connect(_choose.bind(room, button))
	_board.add_child(button)
	buttons[room] = button
	if available:
		UiKit.add_hover_motion(button, 1.16)
	if Fx.animations and not Settings.reduce_motion and not _built_once:
		# It appears when the drawing reaches its row.
		button.scale = Vector2.ZERO
		button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.32) \
				.set_delay(0.15 + room.row * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Choosing a room: it lights up, the rest dim and then it is entered.
func _choose(room: ZoneMap.Room, button: Button) -> void:
	if _leaving:
		return
	Fx.sound("click")
	if not Fx.animations:
		_run.enter_room(room)
		done.emit()
		return
	_leaving = true
	for other: Button in buttons.values():
		other.disabled = true
		if other != button:
			other.create_tween().tween_property(other, "modulate:a", 0.25, 0.25)
	var tween: Tween = button.create_tween().set_parallel()
	tween.tween_property(button, "scale", Vector2.ONE * 1.45, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "modulate", Color(1.6, 1.4, 1.2), 0.3)
	Fx.splash(self, button.get_global_rect().get_center(), ROOM_COLORS[room.type], 16)
	tween.chain().tween_callback(func() -> void:
		_run.enter_room(room)
		done.emit()).set_delay(0.12)


func _process(delta: float) -> void:
	if not Fx.animations:
		return
	_time += delta
	_board.queue_redraw()


func _draw_board() -> void:
	for map_row: int in ZoneMap.ROWS:
		if map_row > 0 and map_row % ZoneMap.ROWS_PER_FLOOR == 0:
			_board.draw_dashed_line(_at(map_row - 0.5, -0.6), _at(map_row - 0.5, ZoneMap.COLUMNS - 0.4),
					Color("5c6f78", 0.5), 2.0, 10.0)
		for room: ZoneMap.Room in _run.map.rooms_in(map_row):
			for column: int in room.next:
				var next_room: ZoneMap.Room = _run.map.room(map_row + 1, column)
				var walked: bool = _run.visited.has(room) and _run.visited.has(next_room)
				var open: bool = _run.room == room and _run.available_rooms().has(next_room)
				var color: Color = Color("6f8894", 0.5)
				if walked:
					color = Color("d03a2c")
				elif open:
					color = UiKit.GOLD
				var from: Vector2 = position_of(room)
				var to: Vector2 = position_of(next_room)
				var trim: Vector2 = from.direction_to(to) * _node * 0.56
				# Entrance: each path is drawn when its turn comes.
				var drawn: float = clampf(_reveal - map_row, 0.0, 1.0)
				if drawn <= 0.0:
					continue
				var start: Vector2 = from + trim
				var end: Vector2 = start.lerp(to - trim, drawn)
				_dashes(start, end, color, 4.0 if walked or open else 2.5, _time * 26.0 if open else 0.0)
	_draw_life()


## Dashed line whose dashes move (offset) for open paths.
func _dashes(from: Vector2, to: Vector2, color: Color, width: float, offset: float) -> void:
	var length: float = from.distance_to(to)
	if length <= 0.0:
		return
	var direction: Vector2 = from.direction_to(to)
	var period: float = 18.0
	var start: float = fposmod(offset, period) - period
	while start < length:
		var a: float = maxf(start, 0.0)
		var b: float = minf(start + period / 2.0, length)
		if b > a:
			_board.draw_line(from + direction * a, from + direction * b, color, width)
		start += period


## Ripples on available rooms, a heartbeat on the current one and a scan line.
func _draw_life() -> void:
	if not Fx.animations:
		return
	var calm: bool = Settings.reduce_motion
	for room: ZoneMap.Room in _run.available_rooms():
		var center: Vector2 = position_of(room)
		var base: float = _node * (0.85 if room.type == "boss" else 0.5)
		for k: int in 2:
			var phase: float = fposmod(_time / 1.6 + k * 0.5, 1.0)
			var radius: float = base + phase * (10.0 if calm else 26.0)
			var color: Color = Color(ROOM_COLORS[room.type], (1.0 - phase) * 0.55)
			_board.draw_arc(center, radius, 0.0, TAU, 48, color, 2.0)
	if _run.room != null:
		var here: Vector2 = position_of(_run.room)
		var beat: float = 0.5 + 0.5 * sin(_time * 4.0)
		_board.draw_circle(here, _node * 0.62 + beat * 4.0, Color(0.85, 0.15, 0.1, 0.12 + beat * 0.12))
	if not calm:
		# Scanner sweep along the direction of progress.
		var sweep: float = fposmod(_time * 1.2, ZoneMap.ROWS + 4.0) - 2.0
		for i: int in 6:
			var row: float = sweep - i * 0.05
			_board.draw_line(_at(row, -0.7), _at(row, ZoneMap.COLUMNS - 0.3),
					Color(0.55, 0.85, 0.9, 0.09 - i * 0.014), 6.0)
