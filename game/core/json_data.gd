class_name JsonData
extends RefCounted
## Reads the content JSON. It collects errors instead of stopping,
## so they can all be shown together.


static func is_whole_number(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		var number: float = value
		return is_finite(number) and number == floorf(number)
	return false


## Whether value is an integer equal to or greater than minimum.
## Reads JSON text without logging errors: null if it is not valid. For
## player files, which may be damaged without it being a bug in the game.
static func parse_quietly(text: String) -> Variant:
	var parser: JSON = JSON.new()
	return parser.data if parser.parse(text) == OK else null


## Number read from JSON as an integer; fallback if it is not a number.
static func to_int(value: Variant, fallback: int = 0) -> int:
	if value is int or value is float:
		var number: float = value
		return roundi(number)
	return fallback


static func is_int_from(value: Variant, minimum: int) -> bool:
	if not is_whole_number(value):
		return false
	var number: int = value
	return number >= minimum


## Returns the file contents, or null if it cannot be read.
static func read(path: String, errors: Array[String]) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("%s: cannot be opened" % path)
		return null
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK:
		errors.append("%s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return _normalize(json.data)


## Gathers the objects of every JSON file in a folder, each one a list.
static func read_entries(dir_path: String, errors: Array[String]) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(dir_path):
		errors.append("%s: the folder does not exist" % dir_path)
		return entries
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() != "json":
			continue
		var path: String = dir_path.path_join(file_name)
		var content: Variant = read(path, errors)
		if content == null:
			continue
		if not content is Array:
			errors.append("%s: expected a list" % path)
			continue
		var list: Array = content
		for entry: Variant in list:
			if entry is Dictionary:
				var data: Dictionary = entry
				entries.append(data)
			else:
				errors.append("%s: every item must be an object" % path)
	return entries


## JSON only has decimal numbers: turns the whole ones into int.
static func _normalize(value: Variant) -> Variant:
	if value is float and is_whole_number(value):
		var number: float = value
		return int(number)
	if value is Array:
		var list: Array = value
		for i: int in list.size():
			list[i] = _normalize(list[i])
	elif value is Dictionary:
		var dict: Dictionary = value
		for key: Variant in dict:
			dict[key] = _normalize(dict[key])
	return value
