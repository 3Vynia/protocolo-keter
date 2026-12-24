class_name UnlockDef
extends RefCounted
## Group of content unlocked with clearance points, read from
## /data/unlocks. Until then it does not appear in runs.

var id: String
var cost: int
var characters: Array[String] = []
var cards: Array[String] = []
var relics: Array[String] = []


func name_key() -> String:
	return "unlock.%s.name" % id


func items() -> Array[String]:
	return characters + cards + relics


static func from_dict(data: Dictionary, errors: Array[String]) -> UnlockDef:
	var count_before: int = errors.size()
	var unlock: UnlockDef = UnlockDef.new()
	unlock.id = str(data.get("id", ""))
	if unlock.id.is_empty():
		errors.append("unlock without id")
	if JsonData.is_int_from(data.get("cost"), 1):
		unlock.cost = data["cost"]
	else:
		errors.append("%s: 'cost' must be an integer of 1 or more" % unlock.id)
	for field: String in ["characters", "cards", "relics"]:
		var list: Array[String] = unlock.get(field)
		if data.get(field) is Array:
			var raw: Array = data[field]
			for item: Variant in raw:
				list.append(str(item))
	if unlock.items().is_empty():
		errors.append("%s: no desbloquea nada" % unlock.id)
	return unlock if errors.size() == count_before else null
