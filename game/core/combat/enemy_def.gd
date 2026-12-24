class_name EnemyDef
extends RefCounted
## Immutable definition of an enemy, read from /data/enemies.
##
## "pattern" decides its moves:
##   {"type": "sequence", "moves": ["a", "b"]}  repeats them in order
##   {"type": "random", "weights": {"a": 60, "b": 40}, "max_repeat": 2}

## Special mechanics that cannot be expressed with effects alone.
## observed: does not act if the player ends the turn with Energy to watch it.
## shy: does not attack until the player hits it; then it follows "provoked".
## adaptive: the last card that wounded it deals half damage to it.
## intangible: only cards with "light" hurt it; after "withdraws" rounds
## it withdraws to its pocket dimension and the combat ends without containing it.
const TRAITS: Array[String] = ["observed", "shy", "adaptive", "intangible"]
## Object classes. SCPs use the one on their article; "euclid_keter" is
## SCP-457's "Euclid/Potential Keter".
const CLASSES: Array[String] = ["safe", "euclid", "keter", "euclid_keter"]

var id: String
var trait_id: String = ""
## Object class, one of CLASSES.
var object_class: String = ""
## True for the game's own creatures: a class the Foundation has not confirmed.
var provisional: bool = false
var min_hp: int
var max_hp: int
## Effects of each move, by id.
var moves: Dictionary[String, Array] = {}
var sequence: Array[String] = []
## Moves after being provoked, in order. Only for "shy".
var provoked: Array[String] = []
var weights: Dictionary[String, int] = {}
var max_repeat: int = 0
## Starting Containment. 0 if it cannot be contained.
var containment: int = 0
## Rounds an "intangible" enemy lasts before withdrawing. 0: it does not withdraw.
var withdraws: int = 0
## What it does each turn as an ally, and for how many turns.
var ally_turns: int = 0
var ally_effects: Array[Dictionary] = []


func name_key() -> String:
	return "enemy.%s.name" % id


static func from_dict(data: Dictionary, errors: Array[String]) -> EnemyDef:
	var count_before: int = errors.size()
	var enemy: EnemyDef = EnemyDef.new()
	enemy.id = str(data.get("id", ""))
	if enemy.id.is_empty():
		errors.append("enemy without id")
	enemy._parse_hp(data.get("hp"), errors)
	enemy._parse_moves(data.get("moves"), errors)
	enemy._parse_pattern(data.get("pattern"), errors)
	enemy.object_class = str(data.get("class", ""))
	if data.has("class") and not CLASSES.has(enemy.object_class):
		errors.append("%s: 'class' must be one of %s" % [enemy.id, ", ".join(CLASSES)])
	enemy.provisional = data.get("provisional", false) == true
	enemy.trait_id = str(data.get("trait", ""))
	if not enemy.trait_id.is_empty() and not TRAITS.has(enemy.trait_id):
		errors.append("%s: unknown trait '%s'" % [enemy.id, enemy.trait_id])
	if enemy.trait_id == "shy":
		enemy._parse_provoked(data.get("provoked"), errors)
	if enemy.trait_id == "intangible":
		if JsonData.is_int_from(data.get("withdraws"), 1):
			enemy.withdraws = data["withdraws"]
		else:
			errors.append("%s: 'intangible' needs an integer 'withdraws' of 1 or more" % enemy.id)
	if data.has("containment"):
		enemy._parse_containment(data, errors)
	return enemy if errors.size() == count_before else null


func _parse_hp(raw: Variant, errors: Array[String]) -> void:
	if raw is Array:
		var limits: Array = raw
		if limits.size() == 2 and JsonData.is_int_from(limits[0], 1):
			min_hp = limits[0]
			if JsonData.is_int_from(limits[1], min_hp):
				max_hp = limits[1]
				return
	errors.append("%s: 'hp' must be [minimum, maximum]" % id)


func _parse_moves(raw: Variant, errors: Array[String]) -> void:
	if raw is Dictionary:
		var table: Dictionary = raw
		for key: Variant in table:
			moves[str(key)] = EffectSpec.parse_list(
					table[key], "%s.%s" % [id, key], false, errors)
	if moves.is_empty():
		errors.append("%s: needs at least one move" % id)


func _parse_provoked(raw: Variant, errors: Array[String]) -> void:
	if raw is Array:
		var names: Array = raw
		for move: Variant in names:
			provoked.append(str(move))
	if provoked.is_empty() or not provoked.all(
			func(move: String) -> bool: return moves.has(move)):
		errors.append("%s: 'provoked' needs existing moves" % id)


func _parse_containment(data: Dictionary, errors: Array[String]) -> void:
	if JsonData.is_int_from(data["containment"], 1):
		containment = data["containment"]
	else:
		errors.append("%s: 'containment' must be an integer of 1 or more" % id)
	var ally: Dictionary = {}
	if data.get("ally") is Dictionary:
		ally = data["ally"]
	if JsonData.is_int_from(ally.get("turns"), 1):
		ally_turns = ally["turns"]
	else:
		errors.append("%s: 'ally.turns' must be an integer of 1 or more" % id)
	ally_effects = EffectSpec.parse_list(ally.get("effects"), id + ".ally", true, errors)
	for effect: Dictionary in ally_effects:
		if EffectSpec.target_of(effect) == "opponent":
			errors.append("%s: an ally does not choose a target, use 'random_opponent'" % id)


func _parse_pattern(raw: Variant, errors: Array[String]) -> void:
	var pattern: Dictionary = {}
	if raw is Dictionary:
		pattern = raw
	var names: Array = []
	match str(pattern.get("type", "")):
		"sequence":
			if pattern.get("moves") is Array:
				names = pattern["moves"]
			for move: Variant in names:
				sequence.append(str(move))
		"random":
			var table: Dictionary = {}
			if pattern.get("weights") is Dictionary:
				table = pattern["weights"]
			names = table.keys()
			for move: Variant in names:
				if JsonData.is_int_from(table[move], 1):
					weights[str(move)] = table[move]
				else:
					errors.append("%s: the weight of '%s' must be 1 or more" % [id, move])
			if pattern.has("max_repeat"):
				if JsonData.is_int_from(pattern["max_repeat"], 1) and names.size() > 1:
					max_repeat = pattern["max_repeat"]
				else:
					errors.append("%s: 'max_repeat' needs 1 or more and several moves" % id)
	if names.is_empty():
		errors.append("%s: the pattern has no moves" % id)
	for move: Variant in names:
		if not moves.has(str(move)):
			errors.append("%s: the pattern uses an unknown move '%s'" % [id, move])
