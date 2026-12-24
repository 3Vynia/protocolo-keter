class_name EncounterDef
extends RefCounted
## Group of enemies that appears together, read from /data/encounters.

const KINDS: Array[String] = ["combat", "elite", "boss"]

var id: String
var zone: int
var kind: String
var enemies: Array[String] = []


static func from_dict(data: Dictionary, errors: Array[String]) -> EncounterDef:
	var count_before: int = errors.size()
	var encounter: EncounterDef = EncounterDef.new()
	encounter.id = str(data.get("id", ""))
	encounter.kind = str(data.get("kind", ""))
	if encounter.id.is_empty():
		errors.append("encounter without id")
	if not KINDS.has(encounter.kind):
		errors.append("%s: unknown kind '%s'" % [encounter.id, encounter.kind])
	if JsonData.is_int_from(data.get("zone"), 1):
		encounter.zone = data["zone"]
	else:
		errors.append("%s: 'zone' must be an integer of 1 or more" % encounter.id)
	if data.get("enemies") is Array:
		var list: Array = data["enemies"]
		for enemy_id: Variant in list:
			encounter.enemies.append(str(enemy_id))
	if encounter.enemies.is_empty():
		errors.append("%s: needs enemies" % encounter.id)
	return encounter if errors.size() == count_before else null
