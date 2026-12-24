extends TestCase


func test_changelog_starts_with_this_version() -> void:
	var errors: Array[String] = []
	var log: Changelog = Changelog.load_file(errors)
	check_eq(errors, [] as Array[String], "errors")
	check(not log.entries.is_empty(), "there are entries")
	check_eq(log.entries[0]["version"], Changelog.current_version(), "the newest entry is this build's version")


func test_every_version_has_english_and_spanish() -> void:
	var errors: Array[String] = []
	var previous: String = ""
	for item: Dictionary in Changelog.load_file(errors).entries:
		var version: String = str(item["version"])
		var en: Array[String] = Changelog.changes(item, "en")
		var es: Array[String] = Changelog.changes(item, "es")
		check(not en.is_empty(), "%s has changes" % version)
		check_eq(es.size(), en.size(), "%s has every change in Spanish" % version)
		var kinds: Array = item.get("kinds", [])
		check_eq(kinds.size(), en.size(), "%s gives every change a kind" % version)
		check(kinds.all(func(kind: Variant) -> bool: return Changelog.KINDS.has(str(kind))), "%s uses known kinds" % version)
		if not previous.is_empty():
			check(Changelog.is_newer(previous, version), "%s comes after %s" % [previous, version])
		previous = version


func test_versions_compare_by_number() -> void:
	check(Changelog.is_newer("1.10.0", "1.9.2"), "1.10.0 is newer than 1.9.2")
	check(Changelog.is_newer("v2.0.0", "1.7.0"), "a leading v is ignored")
	check(not Changelog.is_newer("1.7.0", "1.7.0"), "the same version is not newer")
	check(not Changelog.is_newer("1.6.9", "1.7.0"), "an older version is not newer")


func test_changes_are_grouped_by_kind() -> void:
	var item: Dictionary = {"version": "1.0.0", "changes": {"en": ["A", "B", "C"]}, "kinds": ["fixed", "new", "fixed"]}
	var groups: Dictionary[String, Array] = Changelog.grouped(item, "en")
	check_eq(groups["new"], ["B"], "new")
	check_eq(groups["fixed"], ["A", "C"], "fixed, in order")
	check_eq(groups["changed"], [], "changed")


func test_unknown_language_falls_back_to_english() -> void:
	var item: Dictionary = {"version": "1.0.0", "changes": {"en": ["A"], "es": ["B"]}}
	check_eq(Changelog.changes(item, "fr"), ["A"] as Array[String], "English when the language is missing")


func test_release_notes_give_their_points() -> void:
	var body: String = "Intro\n\n## What's new\n\n- **New boss**: SCP-372.\n- Fix `x`.\n\nOutro"
	check_eq(UpdateChecker.note_points(body), ["New boss: SCP-372.", "Fix x."] as Array[String], "points without Markdown")


func test_download_matches_the_platform() -> void:
	var assets: Array = [
		{"name": "protocolo-keter-android.apk", "browser_download_url": "apk"},
		{"name": "protocolo-keter-linux.zip", "browser_download_url": "linux"},
		{"name": "protocolo-keter-windows.zip", "browser_download_url": "windows"},
		{"name": "protocolo-keter-macos.zip", "browser_download_url": "mac"}]
	check_eq(UpdateChecker.pick_asset(assets, "Android"), "apk", "Android gets the APK")
	check_eq(UpdateChecker.pick_asset(assets, "Windows"), "windows", "Windows gets its zip")
	check_eq(UpdateChecker.pick_asset(assets, "macOS"), "mac", "macOS gets its zip")
	check_eq(UpdateChecker.pick_asset([], "Linux"), UpdateChecker.RELEASES_PAGE, "no file: the releases page")
