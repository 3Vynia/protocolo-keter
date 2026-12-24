class_name AutoRunner
extends RefCounted
## Plays whole runs without UI with sensible, reproducible decisions.

const MAX_STEPS: int = 800
const CARD_VALUE: Dictionary[String, int] = {
	"starter": 0, "common": 10, "uncommon": 16, "rare": 24, "special": -20}
## With more cards than this, only the best are worth taking.
const FULL_DECK: int = 20


static func play(run: Run) -> void:
	var rng: SeededRng = run.rng.stream("auto_runner")
	for i: int in MAX_STEPS:
		if run.phase == Run.Phase.WON or run.phase == Run.Phase.LOST:
			return
		step(run, rng)


static func step(run: Run, rng: SeededRng) -> void:
	match run.phase:
		Run.Phase.MAP:
			run.enter_room(_best_room(run, rng))
		Run.Phase.COMBAT:
			var combat: Combat = run.make_combat()
			AutoPlayer.play(combat, run.data)
			run.finish_combat(combat)
		Run.Phase.REWARD:
			var card: CardDef = _best_card(run)
			if card == null:
				run.skip_reward_card()
			else:
				run.take_reward_card(card)
		Run.Phase.EVENT:
			var choices: Array[EventDef.Choice] = run.event.choices.filter(
					func(choice: EventDef.Choice) -> bool:
						return run.can_choose(choice) and _is_safe(choice, run))
			if choices.is_empty():
				choices = run.event.choices.filter(run.can_choose)
			run.choose(choices[rng.range_int(0, choices.size() - 1)], _worst_card(run))
		Run.Phase.EVENT_RESULT:
			run.leave_event()
		Run.Phase.SHOP:
			_shop(run)
		Run.Phase.REST:
			_rest(run)


## With low health it looks for rest; with plenty, for relics.
static func _best_room(run: Run, rng: SeededRng) -> ZoneMap.Room:
	var health: float = float(run.player.hp) / run.player.max_hp
	var appeal: Dictionary[String, int] = {
		"boss": 0, "combat": 4 if health > 0.6 else 1, "event": 4,
		"elite": 6 if health > 0.75 else -10, "rest": 3 if health > 0.7 else 8,
		"shop": 6 if run.supplies > 120 else 2}
	var rooms: Array[ZoneMap.Room] = run.available_rooms()
	var best: ZoneMap.Room = rooms[rng.range_int(0, rooms.size() - 1)]
	for room: ZoneMap.Room in rooms:
		if appeal[room.type] > appeal[best.type]:
			best = room
	return best


static func _value(def: CardDef) -> int:
	return CARD_VALUE[def.rarity] + (8 if def.is_upgraded else 0)


## The best card of the reward, without hoarding copies or filling the deck with filler.
static func _best_card(run: Run) -> CardDef:
	var best: CardDef = null
	var best_value: int = 8 if run.deck.size() < FULL_DECK else 15
	for card: CardDef in run.reward.cards:
		var copies: int = run.deck.filter(
				func(owned: CardInstance) -> bool: return owned.def.id == card.id).size()
		var value: int = _value(card) - copies * 5 + (3 if card.type in ["attack", "power"] else 0)
		if value > best_value:
			best = card
			best_value = value
	return best


static func _worst_card(run: Run) -> CardInstance:
	var worst: CardInstance = run.deck[0]
	for card: CardInstance in run.deck:
		if _value(card.def) < _value(worst.def):
			worst = card
	return worst


static func _is_safe(choice: EventDef.Choice, run: Run) -> bool:
	for outcome: EventDef.Outcome in choice.outcomes:
		for effect: Dictionary in outcome.effects:
			if effect["type"] == "lose_hp" and effect["amount"] > run.player.hp * 0.4:
				return false
	return true


static func _shop(run: Run) -> void:
	for item: Run.ShopItem in run.shop_items:
		if item.relic != null:
			run.buy(item)
	run.buy_purge(_worst_card(run))
	for item: Run.ShopItem in run.shop_items:
		if item.card != null and _value(item.card) >= 16:
			run.buy(item)
	run.leave_shop()


static func _rest(run: Run) -> void:
	if run.player.hp < run.player.max_hp * 0.6:
		run.rest_heal()
		return
	var best: CardInstance = null
	for card: CardInstance in run.deck:
		if card.can_upgrade() and (best == null or _value(card.def) > _value(best.def)):
			best = card
	if best == null or not run.rest_upgrade(best):
		run.rest_heal()
