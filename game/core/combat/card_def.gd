class_name CardDef
extends RefCounted
## Immutable definition of a card, read from /data/cards.

const TYPES: Array[String] = ["attack", "defense", "skill", "power", "madness", "curse"]
const RARITIES: Array[String] = ["starter", "common", "uncommon", "rare", "special"]
## exhaust: leaves the combat when played. ethereal: leaves if the turn ends with it in
## hand. unplayable: cannot be played.
## light: direct, sudden light. The only thing that hurts an "intangible" enemy.
const KEYWORDS: Array[String] = ["exhaust", "ethereal", "unplayable", "light"]

var id: String
var type: String
var rarity: String
var cost: int
var effects: Array[Dictionary] = []
var keywords: Array[String] = []
## Effects when the turn ends with the card in hand.
var hand_effects: Array[Dictionary] = []
## From this madness level on, insane_effects apply. 0 if it never changes.
var insane_level: int = 0
var insane_effects: Array[Dictionary] = []
## Sanity threshold at which this Madness card enters the deck, from 1 to 4.
var madness_level: int = 0
## Character it belongs to. Empty for Madness and curses.
var character: String = ""
## Can be offered as a reward to any character.
var shared: bool = false
## Sanity it costs to play, on top of Energy.
var sanity_cost: int = 0
## Upgraded version, or null if it cannot be upgraded.
var upgraded: CardDef
var is_upgraded: bool = false


func name_key() -> String:
	return "card.%s.name" % id


func text_key() -> String:
	return "card.%s.text" % id


## Text key for the player's madness level.
func text_key_at(madness: int) -> String:
	return "card.%s.insane_text" % id if is_altered_at(madness) else text_key()


## Numbers that fill in the card text: {damage}, {block}, {poison}...
func text_values_at(madness: int) -> Dictionary:
	var values: Dictionary = EffectSpec.text_values(hand_effects)
	if sanity_cost > 0:
		values["sanity_cost"] = sanity_cost
	values.merge(EffectSpec.text_values(effects_at(madness)), true)
	return values


## Whether madness changes what the card does.
func is_altered_at(madness: int) -> bool:
	return insane_level > 0 and madness >= insane_level


func effects_at(madness: int) -> Array[Dictionary]:
	return insane_effects if is_altered_at(madness) else effects


## Whether an enemy must be chosen when playing it.
func needs_target(madness: int) -> bool:
	for effect: Dictionary in effects_at(madness):
		if EffectSpec.target_of(effect) == "opponent":
			return true
	return false


## Builds the card and adds any problems to errors. Returns null if there are any.
static func from_dict(data: Dictionary, errors: Array[String]) -> CardDef:
	var count_before: int = errors.size()
	var card: CardDef = CardDef.new()
	card.id = str(data.get("id", ""))
	card.type = str(data.get("type", ""))
	card.rarity = str(data.get("rarity", ""))
	if card.id.is_empty():
		errors.append("card without id")
	if not TYPES.has(card.type):
		errors.append("%s: unknown type '%s'" % [card.id, card.type])
	if not RARITIES.has(card.rarity):
		errors.append("%s: unknown rarity '%s'" % [card.id, card.rarity])
	if JsonData.is_int_from(data.get("cost"), 0):
		card.cost = data["cost"]
	else:
		errors.append("%s: cost must be an integer of 0 or more" % card.id)
	card.character = str(data.get("character", ""))
	card.shared = data.get("shared", false) == true
	if data.has("sanity_cost"):
		if JsonData.is_int_from(data["sanity_cost"], 1):
			card.sanity_cost = data["sanity_cost"]
		else:
			errors.append("%s: 'sanity_cost' must be an integer of 1 or more" % card.id)
	var raw_keywords: Variant = data.get("keywords", [])
	if raw_keywords is Array:
		var list: Array = raw_keywords
		for keyword: Variant in list:
			if KEYWORDS.has(str(keyword)):
				card.keywords.append(str(keyword))
			else:
				errors.append("%s: unknown keyword '%s'" % [card.id, keyword])
	else:
		errors.append("%s: 'keywords' must be a list" % card.id)
	card.effects = EffectSpec.parse_list(data.get("effects"), card.id, true, errors)
	if data.has("hand_effects"):
		card.hand_effects = EffectSpec.parse_list(data["hand_effects"], card.id, true, errors)
		for effect: Dictionary in card.hand_effects:
			if EffectSpec.target_of(effect) == "opponent":
				errors.append("%s: 'hand_effects' no puede elegir objetivo" % card.id)
	if data.has("insane"):
		card._parse_insane(data["insane"], errors)
	if card.type == "madness":
		if _is_madness_level(data.get("madness_level")):
			card.madness_level = data["madness_level"]
		else:
			errors.append("%s: 'madness_level' must be from 1 to 4" % card.id)
	# The upgrade only lists the fields that change.
	if data.get("upgrade") is Dictionary:
		var changes: Dictionary = data["upgrade"]
		var better: Dictionary = data.merged(changes, true)
		better.erase("upgrade")
		card.upgraded = CardDef.from_dict(better, errors)
		if card.upgraded != null:
			card.upgraded.is_upgraded = true
	return card if errors.size() == count_before else null


## "insane": {"level": 2, "effects": [...]}
func _parse_insane(raw: Variant, errors: Array[String]) -> void:
	var insane: Dictionary = {}
	if raw is Dictionary:
		insane = raw
	if _is_madness_level(insane.get("level")):
		insane_level = insane["level"]
	else:
		errors.append("%s: 'insane.level' must be from 1 to 4" % id)
	insane_effects = EffectSpec.parse_list(insane.get("effects"), id + ".insane", true, errors)


static func _is_madness_level(value: Variant) -> bool:
	return JsonData.is_int_from(value, 1) and int(str(value)) <= Player.SANITY_THRESHOLDS.size()
