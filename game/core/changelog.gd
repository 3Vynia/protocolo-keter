class_name Changelog
extends RefCounted
## Every version's changes, read from /data/changelog, newest first.
## Each entry: {"version", "date", "changes": {"en": [...], "es": [...]}}.

const PATH: String = "res://data/changelog/changelog.json"

## Entries as read, newest first.
var entries: Array[Dictionary] = []


static func load_file(errors: Array[String], path: String = PATH) -> Changelog:
	var log: Changelog = Changelog.new()
	log.entries = parse(JsonData.read(path, errors), errors)
	return log


## Checks and keeps the valid entries of a parsed changelog.
static func parse(raw: Variant, errors: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not raw is Array:
		errors.append("changelog: expected a list")
		return result
	for item: Variant in raw:
		if item is Dictionary and str((item as Dictionary).get("version", "")).count(".") == 2 \
				and (item as Dictionary).get("changes") is Dictionary:
			result.append(item)
		else:
			errors.append("changelog: invalid entry %s" % [item])
	return result


## The entry of a version, or an empty dictionary.
func entry(version: String) -> Dictionary:
	for item: Dictionary in entries:
		if item["version"] == version:
			return item
	return {}


## An entry's changes in the given language, falling back to English.
static func changes(item: Dictionary, language: String) -> Array[String]:
	var table: Dictionary = item.get("changes", {})
	var lines: Variant = table.get(language, table.get("en", []))
	var result: Array[String] = []
	if lines is Array:
		for line: Variant in lines:
			result.append(str(line))
	return result


## True if version a is newer than version b ("1.10.0" > "1.9.2").
static func is_newer(a: String, b: String) -> bool:
	var left: PackedStringArray = a.trim_prefix("v").split(".")
	var right: PackedStringArray = b.trim_prefix("v").split(".")
	for i: int in maxi(left.size(), right.size()):
		var x: int = left[i].to_int() if i < left.size() else 0
		var y: int = right[i].to_int() if i < right.size() else 0
		if x != y:
			return x > y
	return false


## This build's version, from the project settings.
static func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
