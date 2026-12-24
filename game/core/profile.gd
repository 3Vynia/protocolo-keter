class_name Profile
extends RefCounted
## What is kept between runs: points, unlocks, history, enemies
## seen and settings. Saved as JSON in the user folder.

const VERSION: int = 1
## Runs remembered in the history.
const HISTORY_SIZE: int = 12

var path: String
var points: int = 0
var unlocked: Array[String] = []
var seen_enemies: Array[String] = []
var runs: int = 0
var wins: int = 0
var best_zone: int = 0
## Highest threat level that can be chosen. Winning at it opens the next one.
var threat_unlocked: int = 0
## Recent runs, newest first:
## {"character", "zone", "won", "cause", "points", "seed"}.
var history: Array[Dictionary] = []
var language: String = ""
var muted: bool = false
## Interface options, as Settings stores them.
var settings: Dictionary = {}


func _init(file_path: String) -> void:
	path = file_path


## Reads the profile. If it does not exist or is damaged, starts a new one; a
## damaged file must not stop anyone from playing.
static func open(file_path: String) -> Profile:
	var profile: Profile = Profile.new(file_path)
	if not FileAccess.file_exists(file_path):
		return profile
	var parsed: Variant = JsonData.parse_quietly(FileAccess.get_file_as_string(file_path))
	if not parsed is Dictionary:
		push_warning("Unreadable profile, starting from scratch: %s" % file_path)
		return profile
	var raw: Dictionary = parsed
	profile.points = JsonData.to_int(raw.get("points", 0))
	profile.runs = JsonData.to_int(raw.get("runs", 0))
	profile.wins = JsonData.to_int(raw.get("wins", 0))
	profile.best_zone = JsonData.to_int(raw.get("best_zone", 0))
	profile.threat_unlocked = clampi(JsonData.to_int(raw.get("threat_unlocked", 0)), 0, Run.MAX_THREAT)
	profile.language = str(raw.get("language", ""))
	profile.muted = raw.get("muted", false) == true
	if raw.get("settings") is Dictionary:
		profile.settings = raw["settings"]
	profile.unlocked = _strings(raw.get("unlocked"))
	profile.seen_enemies = _strings(raw.get("seen_enemies"))
	if raw.get("history") is Array:
		var list: Array = raw["history"]
		for item: Variant in list:
			if item is Dictionary:
				var entry: Dictionary = item
				profile.history.append(entry)
	return profile


func save() -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot save the profile to %s" % path)
		return
	file.store_string(JSON.stringify({
		"version": VERSION, "points": points, "unlocked": unlocked,
		"seen_enemies": seen_enemies, "runs": runs, "wins": wins, "best_zone": best_zone,
		"threat_unlocked": threat_unlocked, "history": history, "language": language, "muted": muted,
		"settings": settings}, "\t"))


func is_unlocked(unlock: UnlockDef) -> bool:
	return unlocked.has(unlock.id)


func can_unlock(unlock: UnlockDef) -> bool:
	return not is_unlocked(unlock) and points >= unlock.cost


func unlock(target: UnlockDef) -> bool:
	if not can_unlock(target):
		return false
	points -= target.cost
	unlocked.append(target.id)
	save()
	return true


## Ids of cards, relics and characters that cannot be used yet.
func locked_ids(data: GameData) -> Array[String]:
	var result: Array[String] = []
	for unlock_def: UnlockDef in data.unlocks.values():
		if not is_unlocked(unlock_def):
			result.append_array(unlock_def.items())
	return result


func is_character_available(data: GameData, character_id: String) -> bool:
	return not locked_ids(data).has(character_id)


## Records a finished run and returns the points it gave.
func record(run: Run) -> int:
	var earned: int = run.score()
	points += earned
	runs += 1
	wins += JsonData.to_int(run.phase == Run.Phase.WON)
	best_zone = maxi(best_zone, run.zone)
	if run.phase == Run.Phase.WON and run.threat >= threat_unlocked:
		threat_unlocked = mini(run.threat + 1, Run.MAX_THREAT)
	for enemy_id: String in run.enemies_seen:
		if not seen_enemies.has(enemy_id):
			seen_enemies.append(enemy_id)
	history.push_front({"character": run.character.id, "zone": run.zone,
		"won": run.phase == Run.Phase.WON, "cause": run.death_cause, "points": earned,
		"threat": run.threat,
		"seed": run.rng.seed_text})
	history.resize(mini(history.size(), HISTORY_SIZE))
	save()
	return earned


static func _strings(raw: Variant) -> Array[String]:
	var result: Array[String] = []
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			result.append(str(item))
	return result
