class_name RelicDef
extends RefCounted
## Passive relic, read from /data/relics: a trigger and its effects.

## Starting relics ("starter") are never offered during a run.
const RARITIES: Array[String] = ["starter", "common", "uncommon", "rare"]
## With these triggers it uses combat effects (EffectSpec).
const COMBAT_TRIGGERS: Array[String] = [
	"combat_start", "turn_start", "enemy_died", "contained", "breach", "madness_gained",
	"self_harm", "watch"]
## "watch" relics never apply their effects: the Energy in them only counts
## towards watching an "observed" enemy (see Combat.energy_to_watch).
## With these it uses run effects (RunEffectSpec).
const RUN_TRIGGERS: Array[String] = ["pickup", "combat_won"]

var id: String
var rarity: String
var trigger: String
var effects: Array[Dictionary] = []


func name_key() -> String:
	return "relic.%s.name" % id


func text_key() -> String:
	return "relic.%s.text" % id


func text_values() -> Dictionary:
	if trigger in COMBAT_TRIGGERS:
		return EffectSpec.text_values(effects)
	return RunEffectSpec.text_values(effects)


static func from_dict(data: Dictionary, errors: Array[String]) -> RelicDef:
	var count_before: int = errors.size()
	var relic: RelicDef = RelicDef.new()
	relic.id = str(data.get("id", ""))
	relic.rarity = str(data.get("rarity", ""))
	relic.trigger = str(data.get("trigger", ""))
	if relic.id.is_empty():
		errors.append("relic without id")
	if not RARITIES.has(relic.rarity):
		errors.append("%s: unknown rarity '%s'" % [relic.id, relic.rarity])
	if relic.trigger in COMBAT_TRIGGERS:
		relic.effects = EffectSpec.parse_list(data.get("effects"), relic.id, true, errors)
		for effect: Dictionary in relic.effects:
			if EffectSpec.target_of(effect) == "opponent":
				errors.append("%s: a relic cannot choose a target" % relic.id)
	elif relic.trigger in RUN_TRIGGERS:
		relic.effects = RunEffectSpec.parse_list(data.get("effects"), relic.id, errors)
	else:
		errors.append("%s: unknown trigger '%s'" % [relic.id, relic.trigger])
	return relic if errors.size() == count_before else null
