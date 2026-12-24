class_name UpdateChecker
extends Node
## Asks GitHub whether a newer release exists. If so, it also fetches that
## version's changelog from the repository, so "what's new" shows in the
## player's language, and picks the download for this platform.
## The web build is always up to date and never checks.

signal finished

const REPO: String = "3Vynia/protocolo-keter"
const LATEST_API: String = "https://api.github.com/repos/%s/releases/latest" % REPO
const RELEASES_PAGE: String = "https://github.com/%s/releases/latest" % REPO
const CHANGELOG_RAW: String = "https://raw.githubusercontent.com/%s/%s/game/data/changelog/changelog.json"
const HEADERS: PackedStringArray = ["User-Agent: KeterProtocol-Game", "Accept: application/vnd.github+json"]

enum State { IDLE, CHECKING, LATEST, AVAILABLE, FAILED }

## Shared by every screen: the last result.
static var state: State = State.IDLE
static var latest_version: String = ""
static var download_url: String = ""
## The newer version's changes in the player's language (may be empty).
static var news: Array[String] = []

var _http: HTTPRequest
var _tag: String = ""
## Bullet points of the release notes, used when the changelog is missing.
var _notes: Array[String] = []


static func supported() -> bool:
	return not OS.has_feature("web")


func check() -> void:
	if not supported() or state == State.CHECKING:
		return
	state = State.CHECKING
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 12.0
		add_child(_http)
	_request(LATEST_API, _on_release)


func _request(url: String, handler: Callable) -> void:
	for connection: Dictionary in _http.request_completed.get_connections():
		_http.request_completed.disconnect(connection["callable"] as Callable)
	_http.request_completed.connect(handler, CONNECT_ONE_SHOT)
	if _http.request(url, HEADERS) != OK:
		_finish(State.FAILED)


func _on_release(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_finish(State.FAILED)
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary:
		_finish(State.FAILED)
		return
	var release: Dictionary = data
	_tag = str(release.get("tag_name", ""))
	latest_version = _tag.trim_prefix("v")
	if not Changelog.is_newer(latest_version, Changelog.current_version()):
		_finish(State.LATEST)
		return
	download_url = pick_asset(release.get("assets", []), OS.get_name())
	_notes = note_points(str(release.get("body", "")))
	_request(CHANGELOG_RAW % [REPO, _tag], _on_changelog)


func _on_changelog(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	news.clear()
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var errors: Array[String] = []
		for item: Dictionary in Changelog.parse(JSON.parse_string(body.get_string_from_utf8()), errors):
			if item["version"] == latest_version:
				news = Changelog.changes(item, Localization.current())
	if news.is_empty():
		news = _notes
	_finish(State.AVAILABLE)


## The "- " points of a release's notes, without Markdown emphasis.
static func note_points(body: String) -> Array[String]:
	var result: Array[String] = []
	for line: String in body.split("\n"):
		var text: String = line.strip_edges()
		if text.begins_with("- "):
			result.append(text.trim_prefix("- ").replace("**", "").replace("`", ""))
	return result


func _finish(new_state: State) -> void:
	state = new_state
	finished.emit()


## The release file for an operating system, or the releases page.
static func pick_asset(assets: Variant, os_name: String) -> String:
	var wanted: String = {"Android": ".apk", "Windows": "windows.zip", "Linux": "linux.zip",
		"macOS": "macos.zip"}.get(os_name, "")
	if assets is Array and not wanted.is_empty():
		for asset: Variant in assets:
			if asset is Dictionary and str((asset as Dictionary).get("name", "")).ends_with(wanted):
				return str((asset as Dictionary).get("browser_download_url", RELEASES_PAGE))
	return RELEASES_PAGE
