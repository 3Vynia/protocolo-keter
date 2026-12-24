extends TestCase
## Combat rules, one by one, with cards and enemies made to measure.


func _card(effects: Array, extra: Dictionary = {}) -> CardInstance:
	var data: Dictionary = {"id": "t", "type": "skill", "rarity": "common", "cost": 1,
		"effects": effects}
	data.merge(extra, true)
	var errors: Array[String] = []
	var def: CardDef = CardDef.from_dict(data, errors)
	check_eq(errors, [] as Array[String], "test card")
	return CardInstance.new(def)


func _enemy(moves: Array, hp: int = 50) -> EnemyDef:
	var table: Dictionary = {}
	var names: Array = []
	for i: int in moves.size():
		table["m%d" % i] = moves[i]
		names.append("m%d" % i)
	var errors: Array[String] = []
	var def: EnemyDef = EnemyDef.from_dict({"id": "e", "hp": [hp, hp], "moves": table,
		"pattern": {"type": "sequence", "moves": names}}, errors)
	check_eq(errors, [] as Array[String], "test enemy")
	return def


func _combat(deck: Array[CardInstance], enemies: Array[EnemyDef]) -> Combat:
	var combat: Combat = Combat.new(SeededRng.new("T"), Player.new(50), deck, enemies)
	combat.start()
	return combat


func _hit(amount: int) -> Dictionary:
	return {"type": "damage", "amount": amount}


func _status(status: String, amount: int, target: String = "opponent") -> Dictionary:
	return {"type": "apply_status", "status": status, "amount": amount, "target": target}


func test_turn_start_and_costs() -> void:
	var deck: Array[CardInstance] = []
	for i: int in 7:
		deck.append(_card([_hit(5)], {"cost": 2}))
	var combat: Combat = _combat(deck, [_enemy([[_hit(1)]])])
	check_eq(combat.piles.hand.size(), 5, "mano")
	check_eq(combat.energy, 3, "Energy")
	check(not combat.play_card(combat.piles.hand[0]), "requires a target")
	check(combat.play_card(combat.piles.hand[0], combat.enemies[0]), "is played")
	check_eq(combat.energy, 1, "spends Energy")
	check_eq(combat.enemies[0].hp, 45, "damage")
	check_eq(combat.piles.discard_pile.size(), 1, "goes to the discard pile")
	check(not combat.play_card(combat.piles.hand[0], combat.enemies[0]), "without Energy")
	check_eq(combat.enemies[0].hp, 45, "no cambia nada")
	check(not combat.play_card(_card([_hit(5)]), combat.enemies[0]), "not in hand")


func test_discard_is_reshuffled() -> void:
	var deck: Array[CardInstance] = []
	for i: int in 7:
		deck.append(_card([_hit(1)]))
	var combat: Combat = _combat(deck, [_enemy([[_hit(1)]])])
	combat.end_turn()
	check_eq(combat.piles.hand.size(), 5, "draws by shuffling the discard pile")
	check_eq(combat.piles.draw_pile.size(), 2, "left in the draw pile")
	check_eq(combat.piles.discard_pile.size(), 0, "empty discard pile")
	check_eq(combat.piles.total(), 7, "no cards are lost")


func test_hand_limit() -> void:
	var deck: Array[CardInstance] = []
	for i: int in 20:
		deck.append(_card([{"type": "draw", "amount": 9}], {"cost": 0}))
	var combat: Combat = _combat(deck, [_enemy([[_hit(1)]])])
	combat.play_card(combat.piles.hand[0])
	check_eq(combat.piles.hand.size(), CardPiles.MAX_HAND, "maximum hand size")
	check_eq(combat.piles.total(), 20, "no cards are lost")


func test_block_absorbs_and_expires() -> void:
	var deck: Array[CardInstance] = [_card([{"type": "block", "amount": 6}])]
	var combat: Combat = _combat(deck, [_enemy([[_hit(10)], [{"type": "block", "amount": 3}]])])
	combat.play_card(deck[0])
	check_eq(combat.player.block, 6, "bloqueo")
	combat.end_turn()
	check_eq(combat.player.hp, 46, "only the excess goes through")
	check_eq(combat.player.block, 0, "caduca")
	combat.play_card(deck[0])
	combat.end_turn()
	check_eq(combat.player.block, 0, "expires even if unused")
	check_eq(combat.enemies[0].block, 3, "the enemy keeps its own during your turn")


func test_damage_modifiers() -> void:
	var combat: Combat = _combat([_card([_hit(1)])], [_enemy([[_hit(10)]])])
	var enemy: Enemy = combat.enemies[0]
	check_eq(combat.damage_for(10, enemy, combat.player), 10, "base")
	enemy.add_status("strength", 3)
	check_eq(combat.damage_for(10, enemy, combat.player), 13, "fuerza")
	enemy.add_status("weak", 1)
	check_eq(combat.damage_for(10, enemy, combat.player), 9, "weak: 9.75 rounded down")
	combat.player.add_status("vulnerable", 1)
	check_eq(combat.damage_for(10, enemy, combat.player), 14, "vulnerable: 14.6 rounded down")
	check_eq(combat.intent_of(enemy)["damage"], 14, "the intent shows the real damage")
	combat.end_turn()
	check_eq(combat.player.hp, 36, "and it is what you take")


func test_enemy_debuff_lasts_through_next_round() -> void:
	var combat: Combat = _combat([_card([_hit(1)])],
		[_enemy([[_status("vulnerable", 1)], [_hit(10)], [_hit(10)]])])
	combat.end_turn()
	check_eq(combat.player.status("vulnerable"), 1, "still active")
	combat.end_turn()
	check_eq(combat.player.hp, 35, "affects the next attack")
	check_eq(combat.player.status("vulnerable"), 0, "caduca")
	combat.end_turn()
	check_eq(combat.player.hp, 25, "no longer affects it")


func test_player_debuff_decays_each_round() -> void:
	var deck: Array[CardInstance] = [_card([_status("weak", 2)])]
	var combat: Combat = _combat(deck, [_enemy([[_hit(4)]])])
	combat.play_card(deck[0], combat.enemies[0])
	combat.end_turn()
	check_eq(combat.player.hp, 47, "debilitado")
	check_eq(combat.enemies[0].status("weak"), 1, "loses a stack")
	combat.end_turn()
	combat.end_turn()
	check_eq(combat.player.hp, 40, "third attack in full")


func test_poison_ignores_block_and_decays() -> void:
	var deck: Array[CardInstance] = [_card([_status("poison", 3)])]
	var combat: Combat = _combat(deck, [_enemy([[{"type": "block", "amount": 20}]], 5)])
	combat.play_card(deck[0], combat.enemies[0])
	combat.end_turn()
	check_eq(combat.enemies[0].hp, 2, "first tick")
	check_eq(combat.enemies[0].status("poison"), 2, "loses a stack")
	combat.end_turn()
	check_eq(combat.phase, Combat.Phase.WON, "poison kills and wins the combat")


func test_poison_can_kill_player() -> void:
	var combat: Combat = _combat([_card([_hit(1)])], [_enemy([[_status("poison", 60)]])])
	combat.end_turn()
	check_eq(combat.phase, Combat.Phase.LOST, "derrota")
	check_eq(combat.piles.hand.size(), 0, "no sigue robando")


func test_exhaust_ethereal_unplayable_and_power() -> void:
	var once: CardInstance = _card([{"type": "block", "amount": 1}], {"keywords": ["exhaust"]})
	var ghost: CardInstance = _card([], {"keywords": ["ethereal", "unplayable"], "cost": 0})
	var power: CardInstance = _card([_status("strength", 1, "self")], {"type": "power"})
	var combat: Combat = _combat([once, ghost, power], [_enemy([[_hit(1)]])])
	check(not combat.play_card(ghost), "injugable")
	combat.play_card(once)
	combat.play_card(power)
	check_eq(combat.piles.exhausted.size(), 2, "exhausted and power")
	combat.end_turn()
	check(combat.piles.exhausted.has(ghost), "ethereal exhausted")
	check_eq(combat.piles.hand.size(), 0, "nothing left to draw")
	check_eq(combat.player.status("strength"), 1, "Strength does not expire")


func test_area_and_multi_hit() -> void:
	var area: CardInstance = _card([{"type": "damage", "amount": 4, "target": "all_opponents"}])
	var multi: CardInstance = _card([{"type": "damage", "amount": 3, "times": 3}])
	var combat: Combat = _combat([area, multi],
		[_enemy([[_hit(1)]], 10), _enemy([[_hit(1)]], 10)])
	check(combat.play_card(area), "area cards need no target")
	check_eq(combat.enemies[1].hp, 6, "hits everyone")
	combat.play_card(multi, combat.enemies[0])
	check_eq(combat.enemies[0].hp, 0, "several hits")
	check_eq(combat.phase, Combat.Phase.PLAYER_TURN, "one enemy is left")
	check(not combat.can_play(area, combat.enemies[0]), "card already played")
	combat.end_turn()
	check_eq(combat.player.hp, 49, "the dead do not attack")


func test_random_target_skips_dead() -> void:
	var card: CardInstance = _card(
		[{"type": "damage", "amount": 5, "times": 2, "target": "random_opponent"}])
	var combat: Combat = _combat([card], [_enemy([[_hit(1)]], 5), _enemy([[_hit(1)]], 5)])
	combat.play_card(card)
	check_eq(combat.phase, Combat.Phase.WON, "every hit picks a living one")


func test_combat_stops_on_death() -> void:
	var suicidal: CardInstance = _card([{"type": "lose_hp", "amount": 99}, _hit(99)])
	var combat: Combat = _combat([suicidal], [_enemy([[_hit(1)]], 5)])
	combat.play_card(suicidal, combat.enemies[0])
	check_eq(combat.phase, Combat.Phase.LOST, "derrota")
	check_eq(combat.enemies[0].hp, 5, "the other effects do not apply")
	combat.end_turn()
	check_eq(combat.turn, 1, "does not continue")


func test_random_pattern_respects_max_repeat() -> void:
	var errors: Array[String] = []
	var def: EnemyDef = EnemyDef.from_dict({"id": "e", "hp": [1, 1],
		"moves": {"a": [_hit(1)], "b": [_hit(1)]},
		"pattern": {"type": "random", "weights": {"a": 95, "b": 5}, "max_repeat": 2}}, errors)
	var enemy: Enemy = Enemy.new("enemy_0", def, 1)
	var rng: SeededRng = SeededRng.new("P")
	var run: int = 0
	var longest: int = 0
	var previous: String = ""
	for i: int in 500:
		enemy.choose_move(rng)
		run = run + 1 if enemy.next_move == previous else 1
		previous = enemy.next_move
		longest = maxi(longest, run)
	check_eq(longest, 2, "maximum repeats")
