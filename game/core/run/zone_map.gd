class_name ZoneMap
extends RefCounted
## Branching map of a zone: 3 floors of 3 rooms and the boss at the end.

const FLOORS: int = 3
const ROWS_PER_FLOOR: int = 3
const ROWS: int = FLOORS * ROWS_PER_FLOOR
const COLUMNS: int = 4
const PATHS: int = 4
## Elites and rests appear from the second floor on.
const FIRST_HARD_ROW: int = ROWS_PER_FLOOR
const WEIGHTS: Dictionary[String, int] = {
	"combat": 45, "event": 25, "elite": 12, "shop": 9, "rest": 9}
## Kinds that cannot appear in two rooms in a row.
const NO_REPEAT: Array[String] = ["elite", "shop", "rest"]


class Room extends RefCounted:
	var row: int
	var column: int
	var type: String = ""
	## Columns of the next row that can be reached.
	var next: Array[int] = []


## Rooms of each row, by column. The last row only has the boss.
var rows: Array[Dictionary] = []


static func generate(rng: SeededRng) -> ZoneMap:
	var map: ZoneMap = ZoneMap.new()
	for i: int in ROWS + 1:
		map.rows.append({})
	var starts: Array = rng.shuffled(range(COLUMNS))
	for path: int in PATHS:
		# At least two different entrances.
		var column: int = starts[path] if path < 2 else rng.range_int(0, COLUMNS - 1)
		for row: int in ROWS - 1:
			var room: Room = map._room_at(row, column)
			column = map._next_column(room, rng)
			if not room.next.has(column):
				room.next.append(column)
			map._room_at(row + 1, column)
	var boss: Room = map._room_at(ROWS, 0)
	boss.type = "boss"
	for room: Room in map.rooms_in(ROWS - 1):
		room.next.append(0)
	map._assign_types(rng)
	return map


func rooms_in(row: int) -> Array[Room]:
	var result: Array[Room] = []
	result.assign(rows[row].values())
	result.sort_custom(func(a: Room, b: Room) -> bool: return a.column < b.column)
	return result


func room(row: int, column: int) -> Room:
	return rows[row].get(column)


func _room_at(row: int, column: int) -> Room:
	if not rows[row].has(column):
		var created: Room = Room.new()
		created.row = row
		created.column = column
		rows[row][column] = created
	return rows[row][column]


## Adjacent column that does not cross a path already drawn.
func _next_column(from: Room, rng: SeededRng) -> int:
	var options: Array[int] = []
	for column: int in range(from.column - 1, from.column + 2):
		if column < 0 or column >= COLUMNS:
			continue
		var neighbour: Room = room(from.row, column)
		if column != from.column and neighbour != null and neighbour.next.has(from.column):
			continue
		options.append(column)
	return options[rng.range_int(0, options.size() - 1)]


func _assign_types(rng: SeededRng) -> void:
	for row: int in ROWS:
		for current: Room in rooms_in(row):
			if row == 0:
				current.type = "combat"
			elif row == ROWS - 1:
				current.type = "rest"
			else:
				current.type = _roll_type(current, rng)
	for type: String in ["shop", "elite"]:
		_guarantee(type, rng)


func _roll_type(current: Room, rng: SeededRng) -> String:
	var options: Dictionary[String, int] = WEIGHTS.duplicate()
	if current.row < FIRST_HARD_ROW:
		options.erase("elite")
		options.erase("rest")
	if current.row == ROWS - 2:
		options.erase("rest")
	for previous: Room in rooms_in(current.row - 1):
		if previous.next.has(current.column) and NO_REPEAT.has(previous.type):
			options.erase(previous.type)
	return rng.weighted(options)


## Converts an ordinary room if the zone has none of that kind.
func _guarantee(type: String, rng: SeededRng) -> void:
	var candidates: Array[Room] = []
	for row: int in ROWS - 1:
		for current: Room in rooms_in(row):
			if current.type == type:
				return
			if row >= FIRST_HARD_ROW and current.type in ["combat", "event"]:
				candidates.append(current)
	if not candidates.is_empty():
		candidates[rng.range_int(0, candidates.size() - 1)].type = type
