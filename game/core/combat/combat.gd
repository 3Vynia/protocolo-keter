class_name Combat
extends RefCounted
## Turn-based combat engine. It knows nothing about the UI: it exposes its state and
## emits event_emitted for every event so the presentation can show it.

signal event_emitted(event: Dictionary)

enum Phase { NOT_STARTED, PLAYER_TURN, ENEMY_TURN, WON, LOST }

const WEAK_FACTOR: float = 0.75
const VULNERABLE_FACTOR: float = 1.5
const BREACH_MAX: int = 8
const MAX_ENEMIES: int = 4
## Madness levels from which reading intents starts to fail.
const HIDDEN_DAMAGE_LEVEL: int = 2
const FALSE_INTENT_LEVEL: int = 3
const ADAPTED_FACTOR: float = 0.5

var phase: Phase = Phase.NOT_STARTED
var turn: int = 0
var energy: int = 0
var energy_per_turn: int
var cards_per_turn: int
var player: Player
var enemies: Array[Enemy] = []
var allies: Array[Ally] = []
var relics: Array[RelicDef] = []
var piles: CardPiles
var breach: int = 0
## Madness cards gained and anomalies contained, for the rest of the run.
var madness_gained: Array[CardDef] = []
var contained: Array[EnemyDef] = []
## Cards created only for this combat.
var cards_created: int = 0
## Card whose effects are being applied. Empty outside play_card.
var _card_in_play: String = ""
## The card being played has Light (it hurts "intangible" enemies).
var _light_in_play: bool = false
var _content: GameData
var _breach_source: Combatant = Combatant.new("breach", 1)
var _enemy_rng: SeededRng
var _target_rng: SeededRng
var _sanity_rng: SeededRng
var _breach_rng: SeededRng


## Threat level adjustments, set by the run before start().
var enemy_hp_scale: float = 1.0
var enemy_strength: int = 0


func _init(rng: SeededRng, player_state: Player, deck: Array[CardInstance],
		enemy_defs: Array[EnemyDef], turn_energy: int = 3, turn_cards: int = 5) -> void:
	player = player_state
	energy_per_turn = turn_energy
	cards_per_turn = turn_cards
	piles = CardPiles.new(deck, rng.stream("shuffle"))
	_enemy_rng = rng.stream("enemies")
	_target_rng = rng.stream("targets")
	_sanity_rng = rng.stream("sanity")
	_breach_rng = rng.stream("breach")
	for def: EnemyDef in enemy_defs:
		_add_enemy(def)


## Starts the combat. content provides the Madness cards, the breaches and their
## reinforcements; without it, those systems do nothing.
func start(content: GameData = null) -> void:
	if phase != Phase.NOT_STARTED:
		return
	_content = content
	for enemy: Enemy in enemies:
		_apply_threat(enemy)
		_choose_move(enemy)
	_start_player_turn()
	_trigger_relics("combat_start")


func has_breach() -> bool:
	return _content != null and not _content.breaches.is_empty()


func is_over() -> bool:
	return phase == Phase.WON or phase == Phase.LOST


func living_enemies() -> Array[Enemy]:
	return enemies.filter(func(enemy: Enemy) -> bool: return enemy.is_alive())


func can_play(card: CardInstance, target: Enemy = null) -> bool:
	if phase != Phase.PLAYER_TURN or not piles.hand.has(card):
		return false
	if card.has_keyword("unplayable") or card.cost() > energy:
		return false
	if card.def.needs_target(player.madness_level()):
		return target != null and enemies.has(target) and target.is_alive()
	return true


## Plays a card from the hand. Returns false, changing nothing, if it cannot.
func play_card(card: CardInstance, target: Enemy = null) -> bool:
	if not can_play(card, target):
		return false
	energy -= card.cost()
	piles.hand.erase(card)
	_emit("card_played", {"card": card.def.id, "target": target.id if target else ""})
	if card.def.sanity_cost > 0:
		_change_sanity(-card.def.sanity_cost)
	_card_in_play = card.def.id
	_light_in_play = card.has_keyword("light")
	_apply_effects(card.def.effects_at(player.madness_level()), player, target)
	_card_in_play = ""
	_light_in_play = false
	_adapt_enemies(card.def.id)
	# Power cards do not return to the deck during the combat.
	if card.has_keyword("exhaust") or card.def.type == "power":
		piles.exhausted.append(card)
		_emit("card_exhausted", {"card": card.def.id})
	else:
		piles.discard_pile.append(card)
	return true


func end_turn() -> void:
	if phase != Phase.PLAYER_TURN:
		return
	for card: CardInstance in piles.hand.duplicate():
		_apply_effects(card.def.hand_effects, player, null)
	_gain_fortify(player)
	_fire_turret()
	if is_over():
		return
	for card: CardInstance in piles.discard_hand():
		_emit("card_exhausted", {"card": card.def.id})
	_take_ally_turns()
	if is_over():
		return
	for enemy: Enemy in living_enemies():
		enemy.update_watch(energy + watch_help())
	phase = Phase.ENEMY_TURN
	_emit("enemy_turn_started", {})
	# Copy: whoever arrives during the round does not act until the next one.
	for enemy: Enemy in living_enemies():
		if not enemy.is_alive():
			continue
		_take_enemy_turn(enemy)
		if is_over():
			return
	player.end_round()
	for enemy: Enemy in living_enemies():
		enemy.end_round()
	_withdraw_intangibles()
	if is_over():
		return
	if has_breach():
		_change_breach(1)
		if breach >= BREACH_MAX:
			_trigger_breach()
	if not is_over():
		_start_player_turn()


## Final damage of a hit. The UI uses the same calculation as the combat.
func damage_for(base: int, source: Combatant, target: Combatant) -> int:
	var amount: float = base + source.status("strength")
	if source.status("weak") > 0:
		amount *= WEAK_FACTOR
	if target != null and target.status("vulnerable") > 0:
		amount *= VULNERABLE_FACTOR
	return maxi(0, floori(amount))


## Extra damage of an effect that scales with the combat state.
func bonus_of(effect: Dictionary, source: Combatant) -> int:
	if not effect.has("bonus"):
		return 0
	var bonus: Dictionary = effect["bonus"]
	var amount: int = bonus["amount"]
	match str(bonus["per"]):
		"madness":
			return amount * player.madness_level()
		"block":
			return amount * source.block
		"allies":
			return amount * allies.size()
		"missing_hp":
			return amount * floori((source.max_hp - source.hp) / 10.0)
		"breach":
			return amount * breach
	return 0


## An enemy's real intent: {"kinds", "damage", "times"}.
## kinds can include "attack", "defend", "buff", "debuff", "sanity" and "breach".
func intent_of(enemy: Enemy) -> Dictionary:
	return _read_intent(enemy, enemy.next_effects())


## Intent as the player perceives it at their madness level. Adds "madness"
## with the level, and "hidden" if the number cannot be read. It may be false.
func perceived_intent_of(enemy: Enemy) -> Dictionary:
	var level: int = player.madness_level()
	var effects: Array[Dictionary] = enemy.next_effects()
	if level >= FALSE_INTENT_LEVEL and not enemy.imagined_move.is_empty():
		effects = enemy.effects_of(enemy.imagined_move)
	var intent: Dictionary = _read_intent(enemy, effects)
	intent["madness"] = level
	intent["hidden"] = level >= HIDDEN_DAMAGE_LEVEL
	return intent


func _read_intent(enemy: Enemy, effects: Array[Dictionary]) -> Dictionary:
	var kinds: Array[String] = []
	var damage: int = 0
	var times: int = 0
	for effect: Dictionary in effects:
		var kind: String = ""
		match str(effect["type"]):
			"damage":
				kind = "attack"
				var amount: int = effect["amount"]
				damage = damage_for(amount + bonus_of(effect, enemy), enemy, player)
				times = effect.get("times", 1)
			"block", "heal":
				kind = "defend"
			"apply_status":
				var helps: bool = EffectSpec.target_of(effect) in ["self", "all_allies"]
				kind = "buff" if helps else "debuff"
			"lose_sanity":
				kind = "sanity"
			"raise_breach":
				kind = "breach"
			"add_card":
				kind = "debuff"
			"summon", "raise_dead":
				kind = "summon"
		if not kind.is_empty() and not kinds.has(kind):
			kinds.append(kind)
	return {"kinds": kinds, "damage": damage, "times": times}


func _start_player_turn() -> void:
	phase = Phase.PLAYER_TURN
	turn += 1
	energy = energy_per_turn
	player.block = 0
	_emit("player_turn_started", {"turn": turn})
	_tick_poison(player)
	if is_over():
		return
	_tick_regen(player)
	_draw(cards_per_turn)
	_trigger_relics("turn_start")


func _take_enemy_turn(enemy: Enemy) -> void:
	enemy.block = 0
	_tick_poison(enemy)
	if is_over() or not enemy.is_alive():
		return
	_tick_regen(enemy)
	if enemy.frozen:
		# Keep the move: it will make it as soon as nobody is watching.
		_emit("frozen", {"target": enemy.id})
		return
	_emit("enemy_moved", {"enemy": enemy.id, "move": enemy.next_move})
	_apply_effects(enemy.next_effects(), enemy, player)
	if not is_over() and enemy.is_alive():
		_gain_fortify(enemy)
		_choose_move(enemy)


## Energy that "watch" relics add when keeping an "observed" enemy in sight.
func watch_help() -> int:
	var help: int = 0
	for relic: RelicDef in relics:
		if relic.trigger != "watch":
			continue
		for effect: Dictionary in relic.effects:
			if effect["type"] == "energy":
				help += effect["amount"] as int
	return help


## Energy the player must keep at the end of the turn to keep watching enemy.
func energy_to_watch(enemy: Enemy) -> int:
	return maxi(0, enemy.watch_cost - watch_help())


func _trigger_relics(trigger: String) -> void:
	for relic: RelicDef in relics:
		if relic.trigger == trigger and not is_over():
			_emit("relic", {"relic": relic.id})
			_apply_effects(relic.effects, player, null)


func _take_ally_turns() -> void:
	for ally: Ally in allies.duplicate():
		_emit("ally_moved", {"ally": ally.def.id})
		_apply_effects(ally.def.ally_effects, ally, null)
		if is_over():
			return
		ally.turns_left -= 1
		if ally.turns_left <= 0:
			allies.erase(ally)
			_emit("ally_left", {"ally": ally.def.id})


func _add_enemy(def: EnemyDef) -> Enemy:
	var hit_points: int = _enemy_rng.range_int(def.min_hp, def.max_hp)
	var enemy: Enemy = Enemy.new("enemy_%d" % enemies.size(), def, hit_points)
	enemies.append(enemy)
	# Enemies summoned mid-combat get the same threat adjustments.
	if phase != Phase.NOT_STARTED:
		_apply_threat(enemy)
	return enemy


## Threat level: tougher enemies (see Run.THREAT_LEVELS).
func _apply_threat(enemy: Enemy) -> void:
	if enemy_hp_scale != 1.0:
		enemy.max_hp = ceili(enemy.max_hp * enemy_hp_scale)
		enemy.hp = enemy.max_hp
	if enemy_strength > 0:
		enemy.add_status("strength", enemy_strength)


func _choose_move(enemy: Enemy) -> void:
	enemy.choose_move(_enemy_rng)
	enemy.imagine(_sanity_rng)


func _change_breach(amount: int) -> void:
	breach = clampi(breach + amount, 0, BREACH_MAX)
	_emit("breach_changed", {"amount": amount, "breach": breach})


## Empties the meter, applies a random breach and brings reinforcements, which do
## not act until the next round.
func _trigger_breach() -> void:
	breach = 0
	var options: Array[BreachDef] = _content.breaches.values()
	var def: BreachDef = options[_breach_rng.range_int(0, options.size() - 1)]
	_emit("breach", {"breach": def.id})
	_apply_effects(def.effects, _breach_source, player)
	if is_over():
		return
	for enemy_id: String in def.reinforcements:
		_reinforce(enemy_id)
	_trigger_relics("breach")


## Adds an enemy to a combat in progress. Returns false if there is no room.
func _reinforce(enemy_id: String) -> bool:
	if _content == null or living_enemies().size() >= MAX_ENEMIES:
		return false
	var enemy: Enemy = _add_enemy(_content.enemies[enemy_id])
	_choose_move(enemy)
	_emit("reinforcement", {"enemy": enemy.id})
	return true


## Raises as enemy_id the fallen that have not been raised yet.
func _raise_dead(enemy_id: String, count: int) -> void:
	for corpse: Enemy in enemies.duplicate():
		if count == 0:
			return
		if corpse.is_alive() or corpse.contained or corpse.raised or corpse.def.id == enemy_id:
			continue
		if not _reinforce(enemy_id):
			return
		corpse.raised = true
		count -= 1


func _add_cards(card_id: String, count: int) -> void:
	if _content == null:
		return
	for i: int in count:
		piles.discard_pile.append(CardInstance.new(_content.cards[card_id]))
		cards_created += 1
	_emit("cards_added", {"card": card_id})


## Each threshold crossed downwards adds a Madness card to the deck.
func _change_sanity(amount: int) -> void:
	var level_before: int = player.madness_level()
	var changed: int = player.change_sanity(amount)
	_emit("sanity", {"target": player.id, "amount": changed, "sanity": player.sanity})
	for level: int in range(level_before + 1, player.madness_level() + 1):
		_emit("madness_level", {"level": level})
		_gain_madness(level)


func _gain_madness(level: int) -> void:
	if _content == null:
		return
	var def: CardDef = _content.pick_madness(level, _sanity_rng)
	madness_gained.append(def)
	piles.insert(CardInstance.new(def))
	_emit("madness_gained", {"card": def.id})
	_trigger_relics("madness_gained")


func _contain(target: Combatant, amount: int) -> void:
	var enemy: Enemy = target as Enemy
	if enemy == null or enemy.def.containment == 0:
		_emit("contain_failed", {"target": target.id})
		return
	enemy.containment = maxi(0, enemy.containment - amount)
	_emit("containment", {"target": enemy.id, "amount": amount})
	if enemy.containment > 0:
		return
	enemy.contained = true
	contained.append(enemy.def)
	allies.append(Ally.new("ally_" + enemy.id, enemy.def))
	_emit("contained", {"target": enemy.id})
	_check_victory()
	_trigger_relics("contained")


func _tick_poison(victim: Combatant) -> void:
	var poison: int = victim.status("poison")
	if poison == 0:
		return
	victim.add_status("poison", -1)
	_emit("poison", {"target": victim.id, "lost": victim.lose_hp(poison)})
	_check_death(victim)


func _tick_regen(who: Combatant) -> void:
	var regen: int = who.status("regen")
	if regen == 0:
		return
	who.add_status("regen", -1)
	_emit("heal", {"target": who.id, "amount": who.heal(regen)})


## The turret fires on its own at the end of your turn, at a random enemy.
func _fire_turret() -> void:
	var damage: int = player.status("turret")
	var living: Array[Enemy] = living_enemies()
	if damage == 0 or living.is_empty() or is_over():
		return
	_emit("turret", {})
	_hit(damage, player, living[_target_rng.range_int(0, living.size() - 1)])


func _gain_fortify(who: Combatant) -> void:
	var amount: int = who.status("fortify")
	if amount == 0 or is_over():
		return
	who.block += amount
	_emit("block", {"target": who.id, "amount": amount})


func _draw(count: int) -> void:
	for i: int in count:
		var card: CardInstance = piles.draw()
		if card == null:
			return
		_emit("card_drawn", {"card": card.def.id})


func _apply_effects(effects: Array[Dictionary], source: Combatant, chosen: Combatant) -> void:
	for effect: Dictionary in effects:
		if is_over() or not source.is_alive():
			return
		_apply_effect(effect, source, chosen)


func _apply_effect(effect: Dictionary, source: Combatant, chosen: Combatant) -> void:
	var amount: int = effect["amount"]
	match str(effect["type"]):
		"draw":
			_draw(amount)
		"energy":
			energy += amount
			_emit("energy_gained", {"amount": amount})
		"lose_sanity":
			_change_sanity(-amount)
		"gain_sanity":
			_change_sanity(amount)
		"raise_breach", "lower_breach":
			if has_breach():
				_change_breach(amount if effect["type"] == "raise_breach" else -amount)
		"add_card":
			_add_cards(str(effect["card"]), amount)
		"summon":
			for i: int in amount:
				_reinforce(str(effect["enemy"]))
		"raise_dead":
			_raise_dead(str(effect["enemy"]), amount)
		"damage":
			var times: int = effect.get("times", 1)
			amount += bonus_of(effect, source)
			for i: int in times:
				# The random target is chosen again for every hit.
				for target: Combatant in _targets(effect, source, chosen):
					_hit(amount, source, target)
					if is_over() or not source.is_alive():
						return
		_:
			for target: Combatant in _targets(effect, source, chosen):
				_apply_simple(effect, amount, target)


func _apply_simple(effect: Dictionary, amount: int, target: Combatant) -> void:
	match str(effect["type"]):
		"contain":
			_contain(target, amount)
		"block":
			amount += target.status("resolve")
			target.block += amount
			_emit("block", {"target": target.id, "amount": amount})
		"heal":
			_emit("heal", {"target": target.id, "amount": target.heal(amount)})
		"lose_hp":
			_emit("hp_lost", {"target": target.id, "lost": target.lose_hp(amount)})
			_check_death(target)
			if target == player and not _card_in_play.is_empty():
				_trigger_relics("self_harm")
		"apply_status":
			var status_name: String = effect["status"]
			var fresh: bool = phase == Phase.ENEMY_TURN
			target.add_status(status_name, amount, fresh)
			_emit("status", {"target": target.id, "status": status_name, "amount": amount})


func _hit(base: int, source: Combatant, target: Combatant) -> void:
	var amount: int = damage_for(base, source, target)
	var enemy: Enemy = target as Enemy
	if enemy != null and enemy.def.trait_id == "adaptive" and not _card_in_play.is_empty() \
			and enemy.adapted_to == _card_in_play:
		amount = floori(amount * ADAPTED_FACTOR)
	if enemy != null and enemy.def.trait_id == "intangible" and not _light_in_play:
		# Direct physical damage does nothing to it; only Light does.
		_emit("phased", {"target": enemy.id})
		return
	var lost: int = target.take_hit(amount)
	_emit("hit", {"source": source.id, "target": target.id, "amount": amount, "lost": lost})
	if enemy != null and source == player:
		if lost > 0:
			enemy.wounded_by = _card_in_play
		if enemy.is_alive() and not _card_in_play.is_empty() and enemy.provoke():
			_choose_move(enemy)
			_emit("provoked", {"target": enemy.id})
	_check_death(target)
	var thorns: int = target.status("thorns")
	if thorns > 0 and _find(source.id) == source and source.is_alive() and not is_over():
		_emit("hp_lost", {"target": source.id, "lost": source.lose_hp(thorns)})
		_check_death(source)


func _adapt_enemies(card_id: String) -> void:
	for enemy: Enemy in living_enemies():
		if enemy.def.trait_id == "adaptive" and enemy.wounded_by == card_id \
				and enemy.adapted_to != card_id:
			enemy.adapted_to = card_id
			_emit("adapted", {"target": enemy.id, "card": card_id})


## Living targets of an effect right now.
func _targets(effect: Dictionary, source: Combatant, chosen: Combatant) -> Array[Combatant]:
	var opponents: Array[Combatant] = []
	var own_side: Array[Combatant] = []
	if source == player or source is Ally:
		opponents.assign(living_enemies())
		own_side.append(player)
	else:
		opponents.append(player)
		own_side.assign(living_enemies())
	match EffectSpec.target_of(effect):
		"self":
			# Allies have no health of their own: they protect the player.
			return [player] if source is Ally else [source]
		"all_allies":
			return own_side
		"all_opponents":
			return opponents
		"random_opponent":
			if opponents.is_empty():
				return opponents
			return [opponents[_target_rng.range_int(0, opponents.size() - 1)]]
	var single: Array[Combatant] = []
	if chosen != null and chosen.is_alive():
		single.append(chosen)
	return single


func _check_death(victim: Combatant) -> void:
	if victim.is_alive() or is_over():
		return
	_emit("died", {"target": victim.id})
	if victim == player:
		phase = Phase.LOST
		_emit("combat_lost", {})
	else:
		_check_victory()
		_trigger_relics("enemy_died")


## "intangible" enemies withdraw to their pocket dimension after their rounds.
func _withdraw_intangibles() -> void:
	for enemy: Enemy in living_enemies():
		if enemy.def.trait_id == "intangible" and turn >= enemy.def.withdraws:
			enemy.withdrawn = true
			_emit("withdrew", {"target": enemy.id})
	_check_victory()


func _check_victory() -> void:
	if not is_over() and living_enemies().is_empty():
		phase = Phase.WON
		_emit("combat_won", {})


func _find(id: String) -> Combatant:
	if id == player.id:
		return player
	for enemy: Enemy in enemies:
		if enemy.id == id:
			return enemy
	return null


func _emit(type: String, details: Dictionary) -> void:
	details["type"] = type
	# The presentation animates events after they happen: it needs the
	# values at that moment, not those at the end of the turn.
	if details.has("target"):
		var target: Combatant = _find(str(details["target"]))
		if target != null:
			details["hp"] = target.hp
			details["block"] = target.block
	event_emitted.emit(details)
