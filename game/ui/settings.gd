class_name Settings
extends RefCounted
## Accessibility, sound and display options. They are saved in the profile and
## apply to the whole UI.

const TEXT_SIZES: Array[float] = [1.0, 1.15, 1.3]
## How much the combat animation waits are shortened.
const COMBAT_SPEEDS: Array[float] = [1.0, 1.7, 3.0]
const VOLUME_STEPS: int = 10

static var text_size: int = 0
static var colorblind: bool = false
static var reduce_motion: bool = false
static var effects_volume: int = 8
static var ambient_volume: int = 6
static var combat_speed: int = 0
static var fullscreen: bool = false
## Ask GitHub for a newer version when the game opens.
static var check_updates: bool = true
## Last version whose "what's new" the player has seen.
static var seen_version: String = ""


static func text_scale() -> float:
	return TEXT_SIZES[clampi(text_size, 0, TEXT_SIZES.size() - 1)]


static func speed() -> float:
	return COMBAT_SPEEDS[clampi(combat_speed, 0, COMBAT_SPEEDS.size() - 1)]


## Volume in decibels for a value from 0 to VOLUME_STEPS.
static func volume_db(steps: int) -> float:
	return -80.0 if steps <= 0 else linear_to_db(float(steps) / VOLUME_STEPS)


static func load_from(profile: Profile) -> void:
	var raw: Dictionary = profile.settings
	text_size = clampi(JsonData.to_int(raw.get("text_size", 0)), 0, TEXT_SIZES.size() - 1)
	colorblind = raw.get("colorblind", false) == true
	reduce_motion = raw.get("reduce_motion", false) == true
	effects_volume = clampi(JsonData.to_int(raw.get("effects_volume", 8), 8), 0, VOLUME_STEPS)
	ambient_volume = clampi(JsonData.to_int(raw.get("ambient_volume", 6), 6), 0, VOLUME_STEPS)
	combat_speed = clampi(JsonData.to_int(raw.get("combat_speed", 0)), 0, COMBAT_SPEEDS.size() - 1)
	fullscreen = raw.get("fullscreen", false) == true
	check_updates = raw.get("check_updates", true) != false
	seen_version = str(raw.get("seen_version", ""))
	apply()


static func save_to(profile: Profile) -> void:
	profile.settings = {"text_size": text_size, "colorblind": colorblind,
		"reduce_motion": reduce_motion, "effects_volume": effects_volume,
		"ambient_volume": ambient_volume, "combat_speed": combat_speed, "fullscreen": fullscreen,
		"check_updates": check_updates, "seen_version": seen_version}
	profile.save()


static func apply() -> void:
	UiKit.set_palette(colorblind)
	Fx.apply_settings()
	# On the web and in windowless tests the screen mode is left alone.
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		var wanted: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN \
				if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != wanted:
			DisplayServer.window_set_mode(wanted)
