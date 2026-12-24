class_name Localization
extends RefCounted
## Loads /locale/<language>.json into the TranslationServer. English is the
## reference language. To add a language, create its JSON with the
## same keys (including language.name and language.direction); if its
## script needs another typeface, put the file in /assets/fonts and it is
## used automatically as a fallback for the game font. See docs/languages.md.

const DIR: String = "res://locale"
## Language used when the system's is not available.
const FALLBACK: String = "en"
## Optional fallback typefaces for scripts the game font lacks (Arabic, Japanese…).
const FONT_DIR: String = "res://assets/fonts"


## Loads every language and activates the requested one, or the system's if none is given.
static func setup(errors: Array[String], locale: String = "") -> void:
	_install_fonts()
	TranslationServer.clear()
	for code: String in available():
		var translation: Translation = Translation.new()
		translation.locale = code
		var texts: Dictionary[String, String] = read_texts(code, errors)
		for key: String in texts:
			translation.add_message(key, texts[key])
		TranslationServer.add_translation(translation)
	TranslationServer.set_locale(choose(OS.get_locale() if locale.is_empty() else locale))


static func available() -> Array[String]:
	var codes: Array[String] = []
	for file_name: String in DirAccess.get_files_at(DIR):
		if file_name.get_extension() == "json":
			codes.append(file_name.get_basename())
	return codes


## Name of the language in its own tongue ("English", "Español"…).
static func native_name(code: String) -> String:
	var errors: Array[String] = []
	return read_texts(code, errors).get("language.name", code)


## True if the language is written right to left. Only the text changes
## direction (Godot does it on its own); the screen layout stays the same.
static func is_rtl(code: String) -> bool:
	var errors: Array[String] = []
	return read_texts(code, errors).get("language.direction", "ltr") == "rtl"


## Adds every font in /assets/fonts as a fallback for the game font, once.
static func _install_fonts() -> void:
	var base: Font = ThemeDB.fallback_font
	var fallbacks: Array[Font] = base.fallbacks.duplicate()
	var names: Array[String] = []
	if not DirAccess.dir_exists_absolute(FONT_DIR):
		return
	for file_name: String in DirAccess.get_files_at(FONT_DIR):
		var name: String = file_name.trim_suffix(".import")
		if name.get_extension() in ["ttf", "otf"] and not names.has(name):
			names.append(name)
	names.sort()
	for name: String in names:
		var font: Font = load(FONT_DIR.path_join(name))
		if font != null and not fallbacks.has(font):
			fallbacks.append(font)
	base.fallbacks = fallbacks


## The language in use.
static func current() -> String:
	return choose(TranslationServer.get_locale())


## Available language for a code such as "es_MX".
static func choose(locale: String) -> String:
	var language: String = locale.replace("-", "_").get_slice("_", 0).to_lower()
	return language if available().has(language) else FALLBACK


static func read_texts(code: String, errors: Array[String]) -> Dictionary[String, String]:
	var texts: Dictionary[String, String] = {}
	var path: String = DIR.path_join(code + ".json")
	var content: Variant = JsonData.read(path, errors)
	if not content is Dictionary:
		errors.append("%s: expected an object of key-text pairs" % path)
		return texts
	var raw: Dictionary = content
	for key: Variant in raw:
		texts[str(key)] = str(raw[key])
	return texts


static func text(key: String, values: Dictionary = {}) -> String:
	return str(TranslationServer.translate(key)).format(values)
