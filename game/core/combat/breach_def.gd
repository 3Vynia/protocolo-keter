class_name BreachDef
extends RefCounted
## What happens when the Breach meter fills, read from /data/breaches.
## Its effects apply as if an enemy caused them.

var id: String
var effects: Array[Dictionary] = []
var reinforcements: Array[String] = []


func name_key() -> String:
	return "breach.%s.name" % id


static func from_dict(data: Dictionary, errors: Array[String]) -> BreachDef:
	var count_before: int = errors.size()
	var breach: BreachDef = BreachDef.new()
	breach.id = str(data.get("id", ""))
	if breach.id.is_empty():
		errors.append("breach without id")
	breach.effects = EffectSpec.parse_list(data.get("effects"), breach.id, false, errors)
	if data.get("reinforcements") is Array:
		var list: Array = data["reinforcements"]
		for enemy_id: Variant in list:
			breach.reinforcements.append(str(enemy_id))
	if breach.reinforcements.is_empty():
		errors.append("%s: needs reinforcements" % breach.id)
	return breach if errors.size() == count_before else null
