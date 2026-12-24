class_name Run
extends RefCounted
## A complete run: map, deck, resources and the current room. It knows nothing
## about the UI, which shows the screen for each phase and calls these methods.

enum Phase { MAP, COMBAT, REWARD, EVENT, EVENT_RESULT, SHOP, REST, WON, LOST }

const REWARD_CARDS: int = 3
const SHOP_CARDS: int = 5
const SHOP_RELICS: int = 2
const PURGE_PRICE: int = 60
const REST_HEAL: float = 0.3
const REST_SANITY: int = 10
const CONTAINED_BONUS: int = 15
## What is recovered when going down to another zone: part of the lost health, and Sanity.
const ZONE_HEAL: float = 0.7
const ZONE_SANITY: int = 25
const REFINE_SCRAP: int = 25
## Chance, in %, that a reward card comes upgraded in each zone.
const UPGRADED_CHANCE: Array[int] = [0, 30, 60]
const RARITY_WEIGHTS: Dictionary[String, int] = {"common": 62, "uncommon": 30, "rare": 8}
const CARD_PRICES: Dictionary[String, int] = {"common": 45, "uncommon": 70, "rare": 120}
const RELIC_PRICES: Dictionary[String, int] = {"common": 110, "uncommon": 140, "rare": 180}
## Threat levels, unlocked one by one by winning at the previous one. Each adds
## to the ones before it: 1 elites and bosses have more HP; 2 so do the rest;
## 3 resting heals less; 4 the run starts with Guilt; 5 enemies start with Strength.
const MAX_THREAT: int = 5
const THREAT_ELITE_HP: float = 1.1
const THREAT_COMMON_HP: float = 1.1
const THREAT_REST_HEAL: float = 0.2
const SUPPLIES: Dictionary[String, Array] = {
	"combat": [14, 20], "elite": [30, 38], "boss": [60, 70]}


class ShopItem extends RefCounted:
	var card: CardDef
	var relic: RelicDef
	var price: int
	var sold: bool = false


class Reward extends RefCounted:
	var supplies: int = 0
	var cards: Array[CardDef] = []
	var relic: RelicDef


var phase: Phase = Phase.MAP
var data: GameData
var rng: SeededRng
var character: CharacterDef
var player: Player
var deck: Array[CardInstance] = []
var relics: Array[RelicDef] = []
var supplies: int = 60
var zone: int = 1
var map: ZoneMap
## Current or last visited room. null when entering a zone.
var room: ZoneMap.Room
var visited: Array[ZoneMap.Room] = []
var contained: Array[EnemyDef] = []
var rooms_cleared: int = 0
var elites_won: int = 0
var bosses_won: int = 0
## Enemies encountered, for the archive.
var enemies_seen: Array[String] = []
## Encounter that ended the run, if it was lost in combat.
var death_cause: String = ""
## Cards and relics not unlocked yet: they are never offered.
var locked: Array[String] = []
## Threat level chosen for this run (0 to MAX_THREAT).
var threat: int = 0

var encounter: EncounterDef
var reward: Reward
var event: EventDef
var event_choice: EventDef.Choice
var event_outcome: EventDef.Outcome
## What changed in the deck or relics during the event:
## {"kind": "gained"|"lost"|"upgraded", "card" o "relic"}.
var event_changes: Array[Dictionary] = []
var shop_items: Array[ShopItem] = []
var purge_available: bool = false

var _seen_events: Array[String] = []
var _last_encounter: String = ""
## Encounter started by an event; when it ends, back to the map.
var _pending_fight: String = ""
var _room_rng: SeededRng
var _chosen_card: CardInstance


func _init(game_data: GameData, character_id: String, seed_text: String,
		locked_ids: Array[String] = [], threat_level: int = 0) -> void:
	data = game_data
	locked = locked_ids.duplicate()
	threat = clampi(threat_level, 0, MAX_THREAT)
	rng = SeededRng.new(seed_text)
	character = data.characters[character_id]
	player = Player.new(character.max_hp)
	deck = data.make_deck(character.starter_deck)
	if threat >= 4 and data.cards.has("guilt"):
		deck.append(CardInstance.new(data.cards["guilt"]))
	if not character.starter_relic.is_empty():
		_gain_relic(data.relics[character.starter_relic])
	_enter_zone(1)


# --- Map ---

func available_rooms() -> Array[ZoneMap.Room]:
	if phase != Phase.MAP:
		return []
	if room == null:
		return map.rooms_in(0)
	var result: Array[ZoneMap.Room] = []
	for next_room: ZoneMap.Room in map.rooms_in(room.row + 1):
		if room.next.has(next_room.column):
			result.append(next_room)
	return result


func enter_room(target: ZoneMap.Room) -> bool:
	if not available_rooms().has(target):
		return false
	room = target
	visited.append(room)
	# Every room has its own randomness: it does not depend on what happened in the others.
	_room_rng = rng.stream("zone_%d/room_%d_%d" % [zone, room.row, room.column])
	match room.type:
		"combat", "elite", "boss":
			_prepare_combat(_pick_encounter(room.type))
		"event":
			_prepare_event()
		"shop":
			_prepare_shop()
		"rest":
			phase = Phase.REST
	return true


# --- Combat and rewards ---

## Creates the room's combat, ready for start(data).
func make_combat() -> Combat:
	var fighter: Player = Player.new(player.max_hp, player.hp, player.sanity)
	var combat: Combat = Combat.new(_room_rng.stream("combat_" + encounter.id), fighter, deck,
			data.make_enemies(encounter), character.energy)
	combat.relics = relics
	if threat >= 1 and encounter.kind != "combat":
		combat.enemy_hp_scale = THREAT_ELITE_HP
	elif threat >= 2:
		combat.enemy_hp_scale = THREAT_COMMON_HP
	if threat >= 5:
		combat.enemy_strength = 1
	for enemy: Enemy in combat.enemies:
		_saw(enemy.def)
	return combat


func finish_combat(combat: Combat) -> void:
	if phase != Phase.COMBAT or not combat.is_over():
		return
	player.hp = combat.player.hp
	player.sanity = combat.player.sanity
	for card: CardDef in combat.madness_gained:
		deck.append(CardInstance.new(card))
	contained.append_array(combat.contained)
	for enemy: Enemy in combat.enemies:
		_saw(enemy.def)
	if combat.phase == Combat.Phase.LOST:
		death_cause = encounter.id
		phase = Phase.LOST
		return
	elites_won += int(encounter.kind == "elite")
	bosses_won += int(encounter.kind == "boss")
	for relic: RelicDef in relics:
		if relic.trigger == "combat_won":
			_apply(relic.effects)
	_prepare_reward(combat.contained.size())


func take_reward_card(card: CardDef) -> void:
	if phase == Phase.REWARD and reward.cards.has(card):
		deck.append(CardInstance.new(card))
		_leave_reward()


func skip_reward_card() -> void:
	if phase == Phase.REWARD:
		_leave_reward()


# --- Event ---

func can_choose(choice: EventDef.Choice) -> bool:
	if choice.required_supplies > supplies:
		return false
	return choice.required_card_type.is_empty() or _has_card_type(choice.required_card_type)


## card is the deck card chosen, if the choice asks for one.
func choose(choice: EventDef.Choice, card: CardInstance = null) -> bool:
	if phase != Phase.EVENT or not event.choices.has(choice) or not can_choose(choice):
		return false
	if choice.needs_card() and not deck.has(card):
		return false
	_chosen_card = card
	event_changes.clear()
	var weights: Dictionary[String, int] = {}
	for i: int in choice.outcomes.size():
		weights[str(i)] = choice.outcomes[i].weight
	event_choice = choice
	event_outcome = choice.outcomes[int(_room_rng.weighted(weights))]
	phase = Phase.EVENT_RESULT
	_apply(event_outcome.effects)
	return true


func leave_event() -> void:
	if phase != Phase.EVENT_RESULT:
		return
	if _pending_fight.is_empty():
		_return_to_map()
		return
	var fight: EncounterDef = data.encounters[_pending_fight]
	_pending_fight = ""
	_prepare_combat(fight)


# --- Shop ---

func buy(item: ShopItem) -> bool:
	if phase != Phase.SHOP or item.sold or item.price > supplies or not shop_items.has(item):
		return false
	supplies -= item.price
	item.sold = true
	if item.card != null:
		deck.append(CardInstance.new(item.card))
	else:
		_gain_relic(item.relic)
	return true


func buy_purge(card: CardInstance) -> bool:
	if phase != Phase.SHOP or not purge_available or supplies < PURGE_PRICE:
		return false
	if not _remove_card(card):
		return false
	supplies -= PURGE_PRICE
	purge_available = false
	return true


func leave_shop() -> void:
	if phase == Phase.SHOP:
		_return_to_map()


# --- Rest: a single action ---

func rest_heal_amount() -> int:
	return ceili(player.max_hp * (THREAT_REST_HEAL if threat >= 3 else REST_HEAL))


func rest_heal() -> void:
	if phase == Phase.REST:
		player.heal(rest_heal_amount())
		player.change_sanity(REST_SANITY)
		_return_to_map()


func rest_upgrade(card: CardInstance) -> bool:
	if phase != Phase.REST or not deck.has(card) or not card.upgrade():
		return false
	_return_to_map()
	return true


func rest_purge(card: CardInstance) -> bool:
	if phase != Phase.REST or not _remove_card(card):
		return false
	_return_to_map()
	return true


func _saw(enemy: EnemyDef) -> void:
	if not enemies_seen.has(enemy.id):
		enemies_seen.append(enemy.id)


## Clearance points the run gives as it stands.
func score() -> int:
	return rooms_cleared * 4 + elites_won * 20 + bosses_won * 50 + contained.size() * 8 \
			+ (100 + threat * 40 if phase == Phase.WON else 0)


## Cards this character can receive: their own and the shared ones.
func can_offer(card: CardDef) -> bool:
	return (card.character == character.id or card.shared) and not locked.has(card.id)


# --- Internal ---

func _enter_zone(number: int) -> void:
	zone = number
	room = null
	visited.clear()
	map = ZoneMap.generate(rng.stream("map_%d" % zone))
	phase = Phase.MAP


func _return_to_map() -> void:
	if player.is_alive():
		rooms_cleared += 1
		phase = Phase.MAP
	else:
		phase = Phase.LOST


func _leave_reward() -> void:
	if room.type != "boss":
		_return_to_map()
	elif data.has_zone(zone + 1):
		rooms_cleared += 1
		player.heal(ceili((player.max_hp - player.hp) * ZONE_HEAL))
		player.change_sanity(ZONE_SANITY)
		_enter_zone(zone + 1)
	else:
		rooms_cleared += 1
		phase = Phase.WON


func _pick_encounter(kind: String) -> EncounterDef:
	var options: Array[EncounterDef] = data.encounters_for(zone, kind)
	if options.size() > 1:
		options = options.filter(
				func(option: EncounterDef) -> bool: return option.id != _last_encounter)
	return options[_room_rng.range_int(0, options.size() - 1)]


func _prepare_combat(chosen: EncounterDef) -> void:
	encounter = chosen
	_last_encounter = chosen.id
	phase = Phase.COMBAT


func _prepare_reward(contained_count: int) -> void:
	var limits: Array = SUPPLIES[encounter.kind]
	var low: int = limits[0]
	var high: int = limits[1]
	reward = Reward.new()
	reward.supplies = _room_rng.range_int(low, high) + contained_count * CONTAINED_BONUS
	reward.cards = _roll_cards(REWARD_CARDS, encounter.kind)
	var chance: int = UPGRADED_CHANCE[mini(zone, UPGRADED_CHANCE.size()) - 1]
	for i: int in reward.cards.size():
		if _room_rng.range_int(1, 100) <= chance and reward.cards[i].upgraded != null:
			reward.cards[i] = reward.cards[i].upgraded
	supplies += reward.supplies
	if encounter.kind != "combat":
		reward.relic = _roll_relic([])
		if reward.relic != null:
			_gain_relic(reward.relic)
	phase = Phase.REWARD


func _prepare_event() -> void:
	var options: Array[EventDef] = []
	var repeated: Array[EventDef] = []
	for candidate: EventDef in data.events.values():
		if candidate.zones.is_empty() or candidate.zones.has(zone):
			repeated.append(candidate)
			if not _seen_events.has(candidate.id):
				options.append(candidate)
	if options.is_empty():
		options = repeated
	event = options[_room_rng.range_int(0, options.size() - 1)]
	_seen_events.append(event.id)
	event_choice = null
	event_outcome = null
	event_changes.clear()
	phase = Phase.EVENT


func _prepare_shop() -> void:
	shop_items.clear()
	for card: CardDef in _roll_cards(SHOP_CARDS):
		var item: ShopItem = ShopItem.new()
		item.card = card
		item.price = _vary_price(CARD_PRICES[card.rarity])
		shop_items.append(item)
	var offered: Array[RelicDef] = []
	for i: int in SHOP_RELICS:
		var relic: RelicDef = _roll_relic(offered)
		if relic == null:
			break
		offered.append(relic)
		var item: ShopItem = ShopItem.new()
		item.relic = relic
		item.price = _vary_price(RELIC_PRICES[relic.rarity])
		shop_items.append(item)
	purge_available = true
	phase = Phase.SHOP


func _vary_price(base: int) -> int:
	return roundi(base * _room_rng.range_int(90, 110) / 100.0)


## Distinct cards, with the rarity decided first. Bosses only give rares, and
## elites give no commons.
func _roll_cards(count: int, source: String = "combat") -> Array[CardDef]:
	var result: Array[CardDef] = []
	for i: int in count:
		var by_rarity: Dictionary[String, Array] = {}
		for card: CardDef in data.cards.values():
			if source == "boss" and card.rarity != "rare" \
					or source == "elite" and card.rarity == "common":
				continue
			if RARITY_WEIGHTS.has(card.rarity) and not result.has(card) and can_offer(card):
				if not by_rarity.has(card.rarity):
					by_rarity[card.rarity] = []
				by_rarity[card.rarity].append(card)
		var weights: Dictionary[String, int] = {}
		for rarity: String in by_rarity:
			weights[rarity] = RARITY_WEIGHTS[rarity]
		if weights.is_empty():
			break
		var options: Array = by_rarity[_room_rng.weighted(weights)]
		var picked: CardDef = options[_room_rng.range_int(0, options.size() - 1)]
		result.append(picked)
	return result


## A relic not owned yet, or null if none are left.
func _roll_relic(excluded: Array[RelicDef]) -> RelicDef:
	var options: Array[RelicDef] = []
	for relic: RelicDef in data.relics.values():
		if not relics.has(relic) and not excluded.has(relic) and not locked.has(relic.id) \
				and relic.rarity != "starter":
			options.append(relic)
	if options.is_empty():
		return null
	return options[_room_rng.range_int(0, options.size() - 1)]


func _gain_relic(relic: RelicDef) -> void:
	relics.append(relic)
	event_changes.append({"kind": "gained", "relic": relic})
	if relic.trigger == "pickup":
		_apply(relic.effects)


func _has_card_type(type: String) -> bool:
	return deck.any(func(card: CardInstance) -> bool: return card.def.type == type)


func _remove_card(card: CardInstance) -> bool:
	if deck.size() <= 1 or not deck.has(card):
		return false
	deck.erase(card)
	event_changes.append({"kind": "lost", "card": card.def})
	return true


func _change_sanity(amount: int) -> void:
	var level_before: int = player.madness_level()
	player.change_sanity(amount)
	for level: int in range(level_before + 1, player.madness_level() + 1):
		_add_card(data.pick_madness(level, _room_rng))


func _add_card(def: CardDef) -> void:
	deck.append(CardInstance.new(def))
	event_changes.append({"kind": "gained", "card": def})


func _upgrade(card: CardInstance) -> void:
	if card.upgrade():
		event_changes.append({"kind": "upgraded", "card": card.def})


func _random_card(options: Array) -> CardDef:
	return options[_room_rng.range_int(0, options.size() - 1)]


func _cards_of(rarity: String, excluded: CardDef = null) -> Array[CardDef]:
	return data.cards.values().filter(func(card: CardDef) -> bool:
		return card.rarity == rarity and (excluded == null or card.id != excluded.id) \
				and (rarity == "special" or can_offer(card)))


## SCP-914. Rough destroys, Coarse takes apart, 1:1 swaps for something equivalent,
## Fine upgrades, and Very Fine gives something extraordinary or something horrible.
func _refine(card: CardInstance, setting: String) -> void:
	var def: CardDef = card.def
	# The machine only replaces: the deck can never be left empty.
	if setting in ["rough", "coarse"] and not _remove_card(card):
		return
	match setting:
		"rough":
			supplies += REFINE_SCRAP
		"coarse":
			for i: int in 2:
				_add_card(_random_card(_cards_of("common", def)))
		"1:1":
			var same: Array[CardDef] = _cards_of(
					"common" if def.rarity == "starter" else def.rarity, def)
			if def.rarity == "special":
				same = same.filter(func(other: CardDef) -> bool: return other.type == def.type)
			_replace_card(card, _random_card(same))
		"fine":
			if card.can_upgrade():
				_upgrade(card)
			else:
				_replace_card(card, _random_card(
						_cards_of("uncommon" if def.rarity in ["starter", "common", "special"] else "rare", def)))
		"very_fine":
			if _room_rng.range_int(0, 1) == 1:
				_replace_card(card, _random_card(_cards_of("rare", def)).upgraded)
			else:
				_replace_card(card, data.cards["brass_splinter"])


func _replace_card(card: CardInstance, def: CardDef) -> void:
	deck.erase(card)
	event_changes.append({"kind": "lost", "card": card.def})
	_add_card(def)


func _apply(effects: Array[Dictionary]) -> void:
	for effect: Dictionary in effects:
		var amount: int = effect.get("amount", 0)
		match str(effect["type"]):
			"heal":
				player.heal(amount)
			"lose_hp":
				player.lose_hp(amount)
			"gain_max_hp":
				player.max_hp += amount
				player.hp += amount
			"gain_sanity":
				_change_sanity(amount)
			"lose_sanity":
				_change_sanity(-amount)
			"gain_supplies":
				supplies += amount
			"lose_supplies":
				supplies = maxi(0, supplies - amount)
			"upgrade_random":
				_upgrade_random(amount)
			"remove_type":
				_remove_type(str(effect["card_type"]))
			"add_card":
				_add_card(data.cards[effect["card"]])
			"gain_card":
				_add_card(_random_card(_cards_of(str(effect["rarity"]))))
			"remove_chosen":
				_remove_card(_chosen_card)
			"refine":
				_refine(_chosen_card, str(effect["setting"]))
			"gain_relic":
				# With "relic" it is a specific one (if not owned yet); otherwise a random one.
				var relic: RelicDef = _roll_relic([])
				if effect.has("relic"):
					var wanted: RelicDef = data.relics[effect["relic"]]
					relic = null if relics.has(wanted) else wanted
				if relic != null:
					_gain_relic(relic)
			"fight":
				_pending_fight = effect["encounter"]


func _upgrade_random(count: int) -> void:
	var options: Array = _room_rng.shuffled(deck.filter(
			func(card: CardInstance) -> bool: return card.can_upgrade()))
	for i: int in mini(count, options.size()):
		var card: CardInstance = options[i]
		_upgrade(card)


func _remove_type(type: String) -> void:
	for card: CardInstance in deck:
		if card.def.type == type:
			_remove_card(card)
			return
