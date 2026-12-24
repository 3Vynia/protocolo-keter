class_name RunSave
extends RefCounted
## Saves and restores a run between rooms. The map and each room's randomness
## come from the seed, so it is enough to save the decisions and the
## state. A combat in progress starts again exactly the same, with the same seed.

const VERSION: int = 1


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


static func delete(path: String) -> void:
	if exists(path):
		DirAccess.remove_absolute(path)


static func write(run: Run, path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot save the run to %s" % path)
		return
	file.store_string(JSON.stringify(to_dict(run), "\t"))


## Returns null if there is no run or it cannot be restored.
static func read(data: GameData, path: String) -> Run:
	if not exists(path):
		return null
	var parsed: Variant = JsonData.parse_quietly(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_warning("Unreadable saved run: %s" % path)
		return null
	var errors: Array[String] = []
	var raw: Dictionary = parsed
	var run: Run = from_dict(data, raw, errors)
	for message: String in errors:
		push_warning("Invalid saved run: %s" % message)
	return run if errors.is_empty() else null


static func to_dict(run: Run) -> Dictionary:
	var result: Dictionary = {
		"version": VERSION, "seed": run.rng.seed_text, "character": run.character.id,
		"locked": run.locked, "threat": run.threat, "phase": Run.Phase.keys()[run.phase], "zone": run.zone,
		"hp": run.player.hp, "max_hp": run.player.max_hp, "sanity": run.player.sanity,
		"supplies": run.supplies, "deck": run.deck.map(_card_id),
		"relics": run.relics.map(func(relic: RelicDef) -> String: return relic.id),
		"contained": run.contained.map(func(enemy: EnemyDef) -> String: return enemy.id),
		"rooms_cleared": run.rooms_cleared, "elites_won": run.elites_won,
		"bosses_won": run.bosses_won, "enemies_seen": run.enemies_seen,
		"visited": run.visited.map(func(room: ZoneMap.Room) -> Array: return [room.row, room.column]),
		"seen_events": run._seen_events, "last_encounter": run._last_encounter,
		"pending_fight": run._pending_fight, "purge_available": run.purge_available,
		# The state of a 64-bit generator does not fit in a JSON number.
		"room_rng": str(run._room_rng.get_state()) if run._room_rng != null else "",
		"room_rng_seed": run._room_rng.seed_text if run._room_rng != null else "",
	}
	if run.encounter != null:
		result["encounter"] = run.encounter.id
	if run.reward != null:
		result["reward"] = {"supplies": run.reward.supplies,
			"cards": run.reward.cards.map(func(card: CardDef) -> String: return _def_id(card)),
			"relic": run.reward.relic.id if run.reward.relic != null else ""}
	if run.event != null:
		result["event"] = run.event.id
		if run.event_choice != null:
			result["event_choice"] = run.event_choice.id
			result["event_outcome"] = run.event_outcome.id
	result["shop"] = run.shop_items.map(func(item: Run.ShopItem) -> Dictionary: return {
		"card": _def_id(item.card) if item.card != null else "",
		"relic": item.relic.id if item.relic != null else "",
		"price": item.price, "sold": item.sold})
	return result


static func from_dict(data: GameData, raw: Dictionary, errors: Array[String]) -> Run:
	if JsonData.to_int(raw.get("version", 0)) != VERSION:
		errors.append("different version")
		return null
	var character_id: String = str(raw.get("character", ""))
	if not data.characters.has(character_id):
		errors.append("unknown character '%s'" % character_id)
		return null
	var run: Run = Run.new(data, character_id, str(raw.get("seed", "")), _strings(raw.get("locked")),
			JsonData.to_int(raw.get("threat", 0)))
	var zone: int = JsonData.to_int(raw.get("zone", 1))
	if zone != 1:
		run._enter_zone(zone)
	run.player = Player.new(JsonData.to_int(raw.get("max_hp", 1)), JsonData.to_int(raw.get("hp", 1)), JsonData.to_int(raw.get("sanity", 0)))
	run.supplies = JsonData.to_int(raw.get("supplies", 0))
	run.deck.clear()
	for id: String in _strings(raw.get("deck")):
		var card: CardDef = _card(data, id, errors)
		if card != null:
			run.deck.append(CardInstance.new(card))
	run.relics.clear()
	for id: String in _strings(raw.get("relics")):
		if data.relics.has(id):
			run.relics.append(data.relics[id])
		else:
			errors.append("unknown relic '%s'" % id)
	for id: String in _strings(raw.get("contained")):
		if data.enemies.has(id):
			run.contained.append(data.enemies[id])
	run.rooms_cleared = JsonData.to_int(raw.get("rooms_cleared", 0))
	run.elites_won = JsonData.to_int(raw.get("elites_won", 0))
	run.bosses_won = JsonData.to_int(raw.get("bosses_won", 0))
	run.enemies_seen = _strings(raw.get("enemies_seen"))
	run._seen_events = _strings(raw.get("seen_events"))
	run._last_encounter = str(raw.get("last_encounter", ""))
	run._pending_fight = str(raw.get("pending_fight", ""))
	run.purge_available = raw.get("purge_available", false) == true
	_restore_rooms(run, raw, errors)
	_restore_phase(run, data, raw, errors)
	return run


static func _restore_rooms(run: Run, raw: Dictionary, errors: Array[String]) -> void:
	if not raw.get("visited") is Array:
		return
	var visited: Array = raw["visited"]
	for item: Variant in visited:
		var position: Array = item if item is Array else [-1, -1]
		var room: ZoneMap.Room = null
		if position.size() == 2 and JsonData.to_int(position[0]) >= 0 and JsonData.to_int(position[0]) < run.map.rows.size():
			room = run.map.room(JsonData.to_int(position[0]), JsonData.to_int(position[1]))
		if room == null:
			errors.append("missing room %s" % [position])
			return
		run.visited.append(room)
		run.room = room
	# At the start of a zone there is no room yet, but the previous randomness lives on.
	var rng_seed: String = str(raw.get("room_rng_seed", ""))
	var state: String = str(raw.get("room_rng", ""))
	if not rng_seed.is_empty() and state.is_valid_int():
		run._room_rng = SeededRng.new(rng_seed)
		run._room_rng.set_state(state.to_int())


static func _restore_phase(run: Run, data: GameData, raw: Dictionary, errors: Array[String]) -> void:
	var phase: String = str(raw.get("phase", ""))
	if not Run.Phase.has(phase):
		errors.append("unknown phase '%s'" % phase)
		return
	run.phase = Run.Phase[phase]
	var encounter_id: String = str(raw.get("encounter", ""))
	if data.encounters.has(encounter_id):
		run.encounter = data.encounters[encounter_id]
	elif run.phase in [Run.Phase.COMBAT, Run.Phase.REWARD]:
		errors.append("missing encounter")
	if raw.get("reward") is Dictionary:
		var reward_raw: Dictionary = raw["reward"]
		run.reward = Run.Reward.new()
		run.reward.supplies = JsonData.to_int(reward_raw.get("supplies", 0))
		for id: String in _strings(reward_raw.get("cards")):
			var card: CardDef = _card(data, id, errors)
			if card != null:
				run.reward.cards.append(card)
		run.reward.relic = data.relics.get(str(reward_raw.get("relic", "")))
	var event_id: String = str(raw.get("event", ""))
	if data.events.has(event_id):
		run.event = data.events[event_id]
		for choice: EventDef.Choice in run.event.choices:
			if choice.id == str(raw.get("event_choice", "")):
				run.event_choice = choice
				for outcome: EventDef.Outcome in choice.outcomes:
					if outcome.id == str(raw.get("event_outcome", "")):
						run.event_outcome = outcome
	if run.phase in [Run.Phase.EVENT, Run.Phase.EVENT_RESULT] and run.event == null:
		errors.append("missing event")
	if run.phase == Run.Phase.EVENT_RESULT and run.event_outcome == null:
		errors.append("missing event outcome")
	if raw.get("shop") is Array:
		var items: Array = raw["shop"]
		for item_raw: Variant in items:
			if not item_raw is Dictionary:
				continue
			var entry: Dictionary = item_raw
			var item: Run.ShopItem = Run.ShopItem.new()
			item.price = JsonData.to_int(entry.get("price", 0))
			item.sold = entry.get("sold", false) == true
			if not str(entry.get("card", "")).is_empty():
				item.card = _card(data, str(entry["card"]), errors)
			item.relic = data.relics.get(str(entry.get("relic", "")))
			if item.card != null or item.relic != null:
				run.shop_items.append(item)


static func _card_id(card: CardInstance) -> String:
	return _def_id(card.def)


## An upgraded card is saved with "+": "baton_strike+".
static func _def_id(def: CardDef) -> String:
	return def.id + ("+" if def.is_upgraded else "")


static func _card(data: GameData, id: String, errors: Array[String]) -> CardDef:
	var base: String = id.trim_suffix("+")
	if not data.cards.has(base):
		errors.append("unknown card '%s'" % id)
		return null
	var def: CardDef = data.cards[base]
	if id.ends_with("+"):
		return def.upgraded if def.upgraded != null else def
	return def


static func _strings(raw: Variant) -> Array[String]:
	var result: Array[String] = []
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			result.append(str(item))
	return result
