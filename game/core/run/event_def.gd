class_name EventDef
extends RefCounted
## Narrative event, read from /data/events.
##
## {"id", "choices": [{"id", "requires": {"supplies": 30, "card_type": "curse"},
##   "outcomes": [{"id", "weight", "effects": [...]}]}]}
## With several outcomes, one is chosen at random by weight.

class Outcome extends RefCounted:
	var id: String
	var weight: int = 1
	var effects: Array[Dictionary] = []


class Choice extends RefCounted:
	var id: String
	var required_supplies: int = 0
	var required_card_type: String = ""
	var outcomes: Array[Outcome] = []

	## Whether a card must be chosen from the deck.
	func needs_card() -> bool:
		return outcomes.any(func(outcome: Outcome) -> bool:
			return outcome.effects.any(func(effect: Dictionary) -> bool:
				return RunEffectSpec.NEEDS_CARD.has(effect["type"])))

	## Numbers of every outcome, for the choice text.
	func text_values() -> Dictionary:
		var values: Dictionary = {"supplies": required_supplies}
		for outcome: Outcome in outcomes:
			values.merge(RunEffectSpec.text_values(outcome.effects))
		return values


var id: String
var choices: Array[Choice] = []
## Zones where it can appear. Empty if any zone works.
var zones: Array[int] = []


func title_key() -> String:
	return "event.%s.title" % id


func text_key() -> String:
	return "event.%s.text" % id


func choice_key(choice: Choice) -> String:
	return "event.%s.%s" % [id, choice.id]


func outcome_key(choice: Choice, outcome: Outcome) -> String:
	return "event.%s.%s.%s" % [id, choice.id, outcome.id]


static func from_dict(data: Dictionary, errors: Array[String]) -> EventDef:
	var count_before: int = errors.size()
	var event: EventDef = EventDef.new()
	event.id = str(data.get("id", ""))
	if event.id.is_empty():
		errors.append("event without id")
	if data.get("zones") is Array:
		var list: Array = data["zones"]
		for zone: Variant in list:
			if JsonData.is_int_from(zone, 1):
				event.zones.append(zone)
			else:
				errors.append("%s: invalid zone '%s'" % [event.id, zone])
	for raw: Dictionary in _dictionaries(data.get("choices")):
		event.choices.append(event._parse_choice(raw, errors))
	if event.choices.size() < 2:
		errors.append("%s: needs at least two choices" % event.id)
	# Makes sure the player can never be left without a way out.
	if not event.choices.any(func(choice: Choice) -> bool:
			return choice.required_supplies == 0 and choice.required_card_type.is_empty()):
		errors.append("%s: needs a choice with no requirements" % event.id)
	return event if errors.size() == count_before else null


func _parse_choice(raw: Dictionary, errors: Array[String]) -> Choice:
	var choice: Choice = Choice.new()
	choice.id = str(raw.get("id", ""))
	var owner: String = "%s.%s" % [id, choice.id]
	if choice.id in ["", "title", "text"]:
		errors.append("%s: choice without a valid id" % id)
	if raw.get("requires") is Dictionary:
		var requires: Dictionary = raw["requires"]
		if JsonData.is_int_from(requires.get("supplies", 0), 0):
			choice.required_supplies = requires.get("supplies", 0)
		else:
			errors.append("%s: 'requires.supplies' is not valid" % owner)
		choice.required_card_type = str(requires.get("card_type", ""))
	for item: Dictionary in _dictionaries(raw.get("outcomes")):
		var outcome: Outcome = Outcome.new()
		outcome.id = str(item.get("id", ""))
		if outcome.id.is_empty():
			errors.append("%s: outcome without id" % owner)
		if JsonData.is_int_from(item.get("weight", 1), 1):
			outcome.weight = item.get("weight", 1)
		else:
			errors.append("%s: the weight must be 1 or more" % owner)
		outcome.effects = RunEffectSpec.parse_list(item.get("effects"), owner, errors)
		choice.outcomes.append(outcome)
	if choice.outcomes.is_empty():
		errors.append("%s: needs outcomes" % owner)
	return choice


static func _dictionaries(raw: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			if item is Dictionary:
				var dict: Dictionary = item
				result.append(dict)
	return result
