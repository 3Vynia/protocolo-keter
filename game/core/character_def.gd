class_name CharacterDef
extends RefCounted
## Playable character, read from /data/characters.

var id: String
var max_hp: int
var energy: int
var starter_deck: Array[String] = []
## Starting relic. Empty if it has none.
var starter_relic: String = ""


func name_key() -> String:
	return "character.%s.name" % id


static func from_dict(data: Dictionary, errors: Array[String]) -> CharacterDef:
	var count_before: int = errors.size()
	var character: CharacterDef = CharacterDef.new()
	character.id = str(data.get("id", ""))
	if character.id.is_empty():
		errors.append("character without id")
	if JsonData.is_int_from(data.get("max_hp"), 1):
		character.max_hp = data["max_hp"]
	else:
		errors.append("%s: 'max_hp' must be an integer of 1 or more" % character.id)
	if JsonData.is_int_from(data.get("energy"), 1):
		character.energy = data["energy"]
	else:
		errors.append("%s: 'energy' must be an integer of 1 or more" % character.id)
	character.starter_relic = str(data.get("starter_relic", ""))
	var raw_deck: Variant = data.get("starter_deck")
	if raw_deck is Array:
		var list: Array = raw_deck
		for card_id: Variant in list:
			character.starter_deck.append(str(card_id))
	if character.starter_deck.is_empty():
		errors.append("%s: missing starting deck" % character.id)
	return character if errors.size() == count_before else null
