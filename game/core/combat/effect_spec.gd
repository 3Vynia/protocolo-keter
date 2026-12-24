class_name EffectSpec
extends RefCounted
## Vocabulary of effects the data can use, and its validation.
## Cards and enemies share the same effects: "opponent" is the enemy
## chosen for a card, and the player for an enemy.

const STATUSES: Array[String] = [
	"poison", "vulnerable", "weak", "strength", "regen", "resolve", "thorns", "fortify", "turret"]
## "all_allies" is the whole side of whoever acts, themselves included.
const TARGETS: Array[String] = [
	"self", "opponent", "all_opponents", "random_opponent", "all_allies"]
## Target of each effect when the data does not say.
const DEFAULT_TARGETS: Dictionary[String, String] = {
	"damage": "opponent",
	"apply_status": "opponent",
	"block": "self",
	"heal": "self",
	"lose_hp": "self",
	"draw": "self",
	"energy": "self",
	"contain": "opponent",
	"lose_sanity": "self",
	"gain_sanity": "self",
	"raise_breach": "self",
	"lower_breach": "self",
	"add_card": "self",
	"summon": "self",
	"raise_dead": "self",
}
## Effects that only make sense for the player.
const PLAYER_ONLY: Array[String] = ["draw", "energy", "contain", "gain_sanity", "lower_breach"]
const ENEMY_ONLY: Array[String] = ["summon", "raise_dead"]
## Effects that refer to the id of other content, and in which field.
const REFERENCES: Dictionary[String, String] = {
	"add_card": "card", "summon": "enemy", "raise_dead": "enemy"}
## "bonus": {"per": "madness", "amount": 4} adds that number per madness level,
## point of own Block, ally, 10 health lost or point of Breach.
## missing_hp counts every 10 points of health lost.
const BONUS_SOURCES: Array[String] = ["madness", "block", "allies", "missing_hp", "breach"]
## Effects on the player or the room, with no target: whoever causes them,
## the Sanity that changes is always the player's.
const UNTARGETED: Array[String] = [
	"draw", "energy", "lose_sanity", "gain_sanity", "raise_breach", "lower_breach",
	"add_card", "summon", "raise_dead"]


static func target_of(effect: Dictionary) -> String:
	var type: String = effect["type"]
	return effect.get("target", DEFAULT_TARGETS[type])


## Name the text uses for the effect's number: {damage}, {poison}...
static func value_key(effect: Dictionary) -> String:
	return effect.get("status", effect["type"])


## Numbers used to fill in a text.
static func text_values(effects: Array[Dictionary]) -> Dictionary:
	var values: Dictionary = {}
	for effect: Dictionary in effects:
		values[value_key(effect)] = effect["amount"]
		if effect.has("times"):
			values["times"] = effect["times"]
		if effect.has("bonus"):
			var bonus: Dictionary = effect["bonus"]
			values["bonus"] = bonus["amount"]
	return values


## Validates a list of effects read from JSON and returns it typed.
static func parse_list(raw: Variant, owner: String, by_player: bool,
		errors: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not raw is Array:
		errors.append("%s: missing effect list" % owner)
		return result
	var list: Array = raw
	for item: Variant in list:
		if not item is Dictionary:
			errors.append("%s: every effect must be an object" % owner)
			continue
		var effect: Dictionary = item
		var problem: String = _problem(effect, by_player)
		if problem.is_empty():
			result.append(effect)
		else:
			errors.append("%s: %s" % [owner, problem])
	return result


static func _problem(effect: Dictionary, by_player: bool) -> String:
	var type: String = str(effect.get("type", ""))
	if not DEFAULT_TARGETS.has(type):
		return "unknown effect '%s'" % type
	if not by_player and PLAYER_ONLY.has(type):
		return "'%s' can only be used by the player" % type
	if by_player and ENEMY_ONLY.has(type):
		return "'%s' can only be used by an enemy" % type
	if REFERENCES.has(type) and not effect.get(REFERENCES[type]) is String:
		return "'%s' needs '%s'" % [type, REFERENCES[type]]
	if effect.has("bonus"):
		var bonus: Dictionary = {}
		if effect["bonus"] is Dictionary:
			bonus = effect["bonus"]
		if type != "damage" or not BONUS_SOURCES.has(str(bonus.get("per", ""))) \
				or not JsonData.is_int_from(bonus.get("amount"), 1):
			return "'bonus' is not valid"
	if not JsonData.is_int_from(effect.get("amount"), 1):
		return "'%s' needs an integer 'amount' of 1 or more" % type
	if effect.has("times") and (type != "damage" or not JsonData.is_int_from(effect["times"], 1)):
		return "'times' must be an integer of 1 or more and only works with 'damage'"
	if type == "apply_status" and not STATUSES.has(str(effect.get("status", ""))):
		return "unknown status '%s'" % effect.get("status", "")
	if type != "apply_status" and effect.has("status"):
		return "'status' only works with 'apply_status'"
	if effect.has("target") and not TARGETS.has(str(effect["target"])):
		return "unknown target '%s'" % effect["target"]
	if UNTARGETED.has(type) and effect.has("target"):
		return "'%s' no admite objetivo" % type
	return ""
