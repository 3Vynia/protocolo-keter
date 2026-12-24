class_name RunEffectSpec
extends RefCounted
## Effects outside combat, used by events and relics.

## Required field of each effect: "amount" is an integer of 1 or more; the
## others are ids that are checked when all the data is loaded.
const FIELDS: Dictionary[String, String] = {
	"heal": "amount",
	"lose_hp": "amount",
	"gain_max_hp": "amount",
	"gain_sanity": "amount",
	"lose_sanity": "amount",
	"gain_supplies": "amount",
	"lose_supplies": "amount",
	"upgrade_random": "amount",
	"remove_type": "card_type",
	"add_card": "card",
	"gain_relic": "",
	"fight": "encounter",
	"gain_card": "rarity",
	# They act on the card the player chooses.
	"refine": "setting",
	"remove_chosen": "",
}

const NEEDS_CARD: Array[String] = ["refine", "remove_chosen"]
## SCP-914 settings.
const REFINE_SETTINGS: Array[String] = ["rough", "coarse", "1:1", "fine", "very_fine"]


static func text_values(effects: Array[Dictionary]) -> Dictionary:
	var values: Dictionary = {}
	for effect: Dictionary in effects:
		if effect.has("amount"):
			values[effect["type"]] = effect["amount"]
	return values


static func parse_list(raw: Variant, owner: String, errors: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not raw is Array:
		errors.append("%s: missing effect list" % owner)
		return result
	var list: Array = raw
	for item: Variant in list:
		var effect: Dictionary = {}
		if item is Dictionary:
			effect = item
		var type: String = str(effect.get("type", ""))
		if not FIELDS.has(type):
			errors.append("%s: unknown run effect '%s'" % [owner, type])
			continue
		var field: String = FIELDS[type]
		if field == "amount" and not JsonData.is_int_from(effect.get("amount"), 1):
			errors.append("%s: '%s' needs an integer 'amount' of 1 or more" % [owner, type])
		elif not field.is_empty() and not effect.has(field):
			errors.append("%s: '%s' needs '%s'" % [owner, type, field])
		elif type == "refine" and not REFINE_SETTINGS.has(str(effect["setting"])):
			errors.append("%s: unknown setting '%s'" % [owner, effect["setting"]])
		elif type == "gain_card" and not effect["rarity"] in ["common", "uncommon", "rare"]:
			errors.append("%s: unknown rarity '%s'" % [owner, effect["rarity"]])
		else:
			result.append(effect)
	return result
