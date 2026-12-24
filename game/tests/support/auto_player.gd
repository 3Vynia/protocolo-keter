class_name AutoPlayer
extends RefCounted
## Deterministic automatic player for simulating combats. It scores every possible
## play by what it achieves for its cost and picks the best. It plays like a
## person who knows the rules but does not plan the next turn.

const MAX_TURNS: int = 100
## Below this, the card is not worth spending.
const MIN_SCORE: float = 0.5


## Plays until the end, or until MAX_TURNS.
static func play(combat: Combat, data: GameData) -> void:
	combat.start(data)
	while not combat.is_over() and combat.turn <= MAX_TURNS:
		var card: CardInstance = pick(combat)
		if card == null:
			combat.end_turn()
		else:
			combat.play_card(card, target_for(combat))


## Card worth playing now, or null to end the turn.
static func pick(combat: Combat) -> CardInstance:
	var target: Enemy = target_for(combat)
	var exposed: int = incoming(combat) - combat.player.block - combat.player.status("fortify")
	var best: CardInstance = null
	var best_score: float = MIN_SCORE
	for card: CardInstance in combat.piles.hand:
		if not combat.can_play(card, target) or _breaks_watch(card, combat):
			continue
		var score: float = _score(card.def, combat, target, exposed) / (card.cost() + 0.4)
		if score > best_score:
			best = card
			best_score = score
	return best


static func incoming(combat: Combat) -> int:
	var total: int = 0
	for enemy: Enemy in combat.living_enemies():
		var intent: Dictionary = combat.intent_of(enemy)
		var damage: int = intent["damage"]
		var times: int = intent["times"]
		total += damage * times
	return total


## The weakest, leaving for last whoever is better not provoked.
static func target_for(combat: Combat) -> Enemy:
	var result: Enemy = null
	for enemy: Enemy in combat.living_enemies():
		if result == null or _priority(enemy) < _priority(result):
			result = enemy
	return result


static func _priority(enemy: Enemy) -> int:
	return enemy.hp + (1000 if enemy.def.trait_id == "shy" and not enemy.provoked else 0)


static func _score(def: CardDef, combat: Combat, target: Enemy, exposed: int) -> float:
	var total: float = 0.0
	for effect: Dictionary in def.effects_at(combat.player.madness_level()):
		total += _effect_score(effect, def, combat, target, exposed)
	if def.sanity_cost > 0:
		total += _effect_score({"type": "lose_sanity", "amount": def.sanity_cost}, def, combat, target, exposed)
	# Get rid of a card that punishes you for holding it.
	return total + def.hand_effects.size() * 5.0


static func _effect_score(effect: Dictionary, def: CardDef, combat: Combat, target: Enemy,
		exposed: int) -> float:
	var player: Player = combat.player
	var amount: int = effect["amount"]
	var everyone: int = combat.living_enemies().size()
	var hits_all: bool = EffectSpec.target_of(effect) == "all_opponents"
	match str(effect["type"]):
		"damage":
			var times: int = effect.get("times", 1)
			var dealt: float = combat.damage_for(amount + combat.bonus_of(effect, player),
					player, target) * times
			if target.adapted_to == def.id:
				dealt *= Combat.ADAPTED_FACTOR
			if hits_all:
				dealt *= everyone
			elif dealt - target.block >= target.hp:
				dealt += 12.0
			return dealt
		"block":
			var useful: int = clampi(exposed, 0, amount + player.status("resolve"))
			return useful * (1.6 if player.hp < player.max_hp / 2 else 1.15)
		"contain":
			return amount * 1.6 if target.def.containment > 0 else 0.0
		"heal":
			return mini(amount, player.max_hp - player.hp) * 1.2
		"lose_hp":
			return -1000.0 if player.hp <= amount + 5 else -amount * 1.2
		"lose_sanity":
			return -amount * (0.9 if player.madness_level() < Player.SANITY_THRESHOLDS.size() else 0.0)
		"gain_sanity":
			return mini(amount, Player.MAX_SANITY - player.sanity) * 0.6
		"draw":
			return amount * 4.0
		"energy":
			return amount * 5.0 if combat.piles.hand.size() > 3 else 0.0
		"raise_breach":
			return -amount * 2.5
		"lower_breach":
			return mini(amount, combat.breach) * 2.5
		"apply_status":
			return _status_score(str(effect["status"]), amount, combat, target,
					everyone if hits_all else 1)
	return 0.0


static func _status_score(status: String, amount: int, combat: Combat, target: Enemy,
		targets: int) -> float:
	# The longer the combat lasts, the more anything that acts every turn pays off.
	var health: int = 0
	for enemy: Enemy in combat.living_enemies():
		health += enemy.hp
	var turns_left: float = clampf(health / 16.0, 1.0, 8.0)
	match status:
		"poison":
			var turns: float = minf(amount, turns_left)
			return (amount * turns - turns * (turns - 1.0) / 2.0) * 0.8 * targets
		"vulnerable":
			return 7.0 * targets if target.status("vulnerable") == 0 else 1.5
		"weak":
			return incoming(combat) * 0.3 + 2.0 if target.status("weak") == 0 else 1.0
		"strength":
			return amount * 2.2 * turns_left
		"resolve":
			return amount * 1.2 * turns_left
		"turret":
			return amount * 1.1 * turns_left
		"fortify", "thorns":
			return amount * 0.9 * turns_left
		"regen":
			return amount * 2.2
	return 0.0


## Keeps Energy to watch an enemy while it stays cheap.
static func _breaks_watch(card: CardInstance, combat: Combat) -> bool:
	for enemy: Enemy in combat.living_enemies():
		if enemy.def.trait_id == "observed" and combat.energy_to_watch(enemy) <= 2:
			return card.cost() > 0 and combat.energy - card.cost() < combat.energy_to_watch(enemy)
	return false
