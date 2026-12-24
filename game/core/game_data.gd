class_name GameData
extends RefCounted
## All the game content, loaded and validated from /data.

const ROOT: String = "res://data"

var cards: Dictionary[String, CardDef] = {}
var enemies: Dictionary[String, EnemyDef] = {}
var characters: Dictionary[String, CharacterDef] = {}
var encounters: Dictionary[String, EncounterDef] = {}
var breaches: Dictionary[String, BreachDef] = {}
var relics: Dictionary[String, RelicDef] = {}
var events: Dictionary[String, EventDef] = {}
var unlocks: Dictionary[String, UnlockDef] = {}


static func load_all(errors: Array[String], root: String = ROOT) -> GameData:
	var data: GameData = GameData.new()
	for entry: Dictionary in JsonData.read_entries(root.path_join("cards"), errors):
		var card: CardDef = CardDef.from_dict(entry, errors)
		if card != null and _is_new(data.cards, card.id, errors):
			data.cards[card.id] = card
	for entry: Dictionary in JsonData.read_entries(root.path_join("enemies"), errors):
		var enemy: EnemyDef = EnemyDef.from_dict(entry, errors)
		if enemy != null and enemy.object_class.is_empty():
			errors.append("%s: every entity needs a 'class'" % enemy.id)
		elif enemy != null and _is_new(data.enemies, enemy.id, errors):
			data.enemies[enemy.id] = enemy
	for entry: Dictionary in JsonData.read_entries(root.path_join("characters"), errors):
		var character: CharacterDef = CharacterDef.from_dict(entry, errors)
		if character != null and _is_new(data.characters, character.id, errors):
			data.characters[character.id] = character
	for entry: Dictionary in JsonData.read_entries(root.path_join("encounters"), errors):
		var encounter: EncounterDef = EncounterDef.from_dict(entry, errors)
		if encounter != null and _is_new(data.encounters, encounter.id, errors):
			data.encounters[encounter.id] = encounter
	for entry: Dictionary in JsonData.read_entries(root.path_join("breaches"), errors):
		var breach: BreachDef = BreachDef.from_dict(entry, errors)
		if breach != null and _is_new(data.breaches, breach.id, errors):
			data.breaches[breach.id] = breach
	for entry: Dictionary in JsonData.read_entries(root.path_join("relics"), errors):
		var relic: RelicDef = RelicDef.from_dict(entry, errors)
		if relic != null and _is_new(data.relics, relic.id, errors):
			data.relics[relic.id] = relic
	for entry: Dictionary in JsonData.read_entries(root.path_join("events"), errors):
		var event: EventDef = EventDef.from_dict(entry, errors)
		if event != null and _is_new(data.events, event.id, errors):
			data.events[event.id] = event
	for entry: Dictionary in JsonData.read_entries(root.path_join("unlocks"), errors):
		var unlock: UnlockDef = UnlockDef.from_dict(entry, errors)
		if unlock != null and _is_new(data.unlocks, unlock.id, errors):
			data.unlocks[unlock.id] = unlock
	data._check_references(errors)
	return data


func make_deck(card_ids: Array[String]) -> Array[CardInstance]:
	var deck: Array[CardInstance] = []
	for card_id: String in card_ids:
		deck.append(CardInstance.new(cards[card_id]))
	return deck


func make_enemies(encounter: EncounterDef) -> Array[EnemyDef]:
	var defs: Array[EnemyDef] = []
	for enemy_id: String in encounter.enemies:
		defs.append(enemies[enemy_id])
	return defs


func encounters_for(zone: int, kind: String) -> Array[EncounterDef]:
	var result: Array[EncounterDef] = []
	for encounter: EncounterDef in encounters.values():
		if encounter.zone == zone and encounter.kind == kind:
			result.append(encounter)
	return result


## A zone exists if it has a boss.
func has_zone(zone: int) -> bool:
	return not encounters_for(zone, "boss").is_empty()


func pick_madness(level: int, rng: SeededRng) -> CardDef:
	var options: Array[CardDef] = []
	for card: CardDef in cards.values():
		if card.madness_level == level:
			options.append(card)
	return options[rng.range_int(0, options.size() - 1)]


## Checks the ids that some files refer to in others.
func _check_references(errors: Array[String]) -> void:
	for breach: BreachDef in breaches.values():
		for enemy_id: String in breach.reinforcements:
			if not enemies.has(enemy_id):
				errors.append("%s: missing reinforcement '%s'" % [breach.id, enemy_id])
	_check_combat_references(errors)
	for level: int in range(1, Player.SANITY_THRESHOLDS.size() + 1):
		if not cards.values().any(
				func(card: CardDef) -> bool: return card.madness_level == level):
			errors.append("missing a Madness card of level %d" % level)
	for encounter: EncounterDef in encounters.values():
		for enemy_id: String in encounter.enemies:
			if not enemies.has(enemy_id):
				errors.append("%s: missing enemy '%s'" % [encounter.id, enemy_id])
	for character: CharacterDef in characters.values():
		if not character.starter_relic.is_empty() and not relics.has(character.starter_relic):
			errors.append("%s: missing relic '%s'" % [character.id, character.starter_relic])
		for card_id: String in character.starter_deck:
			if not cards.has(card_id):
				errors.append("%s: missing starting card '%s'" % [character.id, card_id])
	var zone: int = 1
	while has_zone(zone):
		for kind: String in EncounterDef.KINDS:
			if encounters_for(zone, kind).is_empty():
				errors.append("zone %d: missing an encounter of kind '%s'" % [zone, kind])
		zone += 1
	var unlockable: Array[String] = []
	for unlock: UnlockDef in unlocks.values():
		for id: String in unlock.items():
			if unlockable.has(id):
				errors.append("%s: '%s' is already unlocked by another group" % [unlock.id, id])
			unlockable.append(id)
		for id: String in unlock.characters:
			if not characters.has(id):
				errors.append("%s: missing character '%s'" % [unlock.id, id])
		for id: String in unlock.cards:
			if not cards.has(id):
				errors.append("%s: missing card '%s'" % [unlock.id, id])
		for id: String in unlock.relics:
			if not relics.has(id):
				errors.append("%s: missing relic '%s'" % [unlock.id, id])
	for event: EventDef in events.values():
		for choice: EventDef.Choice in event.choices:
			for outcome: EventDef.Outcome in choice.outcomes:
				_check_run_effects(event.id, outcome.effects, errors)
	for relic: RelicDef in relics.values():
		if relic.trigger in RelicDef.RUN_TRIGGERS:
			_check_run_effects(relic.id, relic.effects, errors)


## Cards and enemies referred to by combat effects.
func _check_combat_references(errors: Array[String]) -> void:
	var lists: Dictionary[String, Array] = {}
	for card: CardDef in cards.values():
		lists[card.id] = card.effects + card.hand_effects + card.insane_effects
		if card.upgraded != null:
			lists[card.id + "+"] = card.upgraded.effects + card.upgraded.insane_effects
	for enemy: EnemyDef in enemies.values():
		lists[enemy.id] = enemy.ally_effects.duplicate()
		for move: Array in enemy.moves.values():
			lists[enemy.id].append_array(move)
	for breach: BreachDef in breaches.values():
		lists[breach.id] = breach.effects
	for relic: RelicDef in relics.values():
		if relic.trigger in RelicDef.COMBAT_TRIGGERS:
			lists[relic.id] = relic.effects
	for owner: String in lists:
		for effect: Dictionary in lists[owner]:
			if not EffectSpec.REFERENCES.has(effect["type"]):
				continue
			var field: String = EffectSpec.REFERENCES[effect["type"]]
			var known: bool = cards.has(effect[field]) if field == "card" else enemies.has(effect[field])
			if not known:
				errors.append("%s: missing %s '%s'" % [owner, field, effect[field]])


func _check_run_effects(owner: String, effects: Array[Dictionary], errors: Array[String]) -> void:
	for effect: Dictionary in effects:
		if effect.has("card") and not cards.has(effect["card"]):
			errors.append("%s: missing card '%s'" % [owner, effect["card"]])
		if effect.has("relic") and not relics.has(effect["relic"]):
			errors.append("%s: missing relic '%s'" % [owner, effect["relic"]])
		if effect.has("encounter") and not encounters.has(effect["encounter"]):
			errors.append("%s: missing encounter '%s'" % [owner, effect["encounter"]])


static func _is_new(table: Dictionary, id: String, errors: Array[String]) -> bool:
	if table.has(id):
		errors.append("repeated id '%s'" % id)
		return false
	return true
