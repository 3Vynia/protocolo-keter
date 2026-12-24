extends TestCase
## SCP-specific mechanics and the engine pieces that make them possible.

var _data: GameData


func _init() -> void:
	var errors: Array[String] = []
	_data = GameData.load_all(errors)
	check_eq(errors, [] as Array[String], "datos")


func _card(effects: Array, id: String = "t") -> CardInstance:
	var errors: Array[String] = []
	var def: CardDef = CardDef.from_dict({"id": id, "type": "skill", "rarity": "common",
		"cost": 0, "effects": effects}, errors)
	check_eq(errors, [] as Array[String], "test card")
	return CardInstance.new(def)


func _hit(amount: int, id: String = "t") -> CardInstance:
	return _card([{"type": "damage", "amount": amount}], id)


func _combat(deck: Array[CardInstance], enemy_ids: Array[String], hp: int = 500) -> Combat:
	var defs: Array[EnemyDef] = []
	for id: String in enemy_ids:
		defs.append(_data.enemies[id])
	var combat: Combat = Combat.new(SeededRng.new("SCP"), Player.new(hp), deck, defs)
	combat.start(_data)
	return combat


func _status(name: String, amount: int, target: String = "self") -> Dictionary:
	return {"type": "apply_status", "status": name, "amount": amount, "target": target}


func test_scp_049_raises_each_corpse_once() -> void:
	var kill: CardInstance = _hit(999)
	var combat: Combat = _combat([kill], ["deranged_subject", "scp_049", "deranged_subject"])
	combat.play_card(kill, combat.enemies[0])
	combat.end_turn()
	check_eq(combat.enemies.size(), 3, "diagnoses first")
	var hp: int = combat.player.hp
	combat.end_turn()
	check_eq(combat.enemies.size(), 4, "raises the fallen")
	check_eq(combat.enemies[3].def.id, "scp_049_2", "as SCP-049-2")
	check(combat.enemies[3].is_alive(), "vivo")
	# Only the other subject scratches: 5 damage with Vulnerable.
	check_eq(combat.player.hp, hp - 7, "the newly raised does not act yet")
	combat._raise_dead("scp_049_2", 2)
	check_eq(combat.enemies.size(), 4, "nobody rises twice")
	combat._hit(999, combat.player, combat.enemies[3])
	combat._raise_dead("scp_049_2", 2)
	check_eq(combat.enemies.size(), 4, "a 049-2 does not rise again")


func test_scp_096_only_attacks_whoever_hits_it() -> void:
	var gas: CardInstance = _card([_status("poison", 3, "all_opponents")])
	var shot: CardInstance = _hit(1)
	var combat: Combat = _combat([gas, shot], ["scp_096"])
	var target: Enemy = combat.enemies[0]
	combat.play_card(gas)
	for i: int in 3:
		combat.end_turn()
	check(target.hp < target.max_hp, "poison hurts")
	check(not target.provoked, "but does not provoke it")
	check_eq(combat.player.hp, 500, "docile: does not attack")
	combat.play_card(shot, target)
	check(target.provoked, "attacking it forces you to look at it")
	check_eq(target.next_move, "distress", "grieves first")
	combat.end_turn()
	check_eq(combat.player.hp, 500, "gives one turn of warning")
	combat.end_turn()
	check_eq(combat.player.hp, 500 - 18, "and then attacks: 9 × 2")


func test_scp_682_adapts_to_the_last_card() -> void:
	var first: CardInstance = _hit(20, "a")
	var second: CardInstance = _hit(20, "b")
	var combat: Combat = _combat([first, second], ["scp_682"])
	var target: Enemy = combat.enemies[0]
	for step: Array in [[first, 20], [first, 10], [second, 20], [first, 20], [first, 10]]:
		var card: CardInstance = step[0]
		combat.piles.hand.assign([card])
		var before: int = target.hp
		combat.play_card(card, target)
		check_eq(before - target.hp, step[1], "damage of %s" % card.def.id)


func test_new_statuses() -> void:
	var wait: CardInstance = _card([_status("regen", 4), _status("thorns", 3),
		_status("resolve", 2), _status("fortify", 5), {"type": "block", "amount": 3}])
	var combat: Combat = _combat([wait], ["infected_guard"], 70)
	var guard: Enemy = combat.enemies[0]
	combat.player.hp = 40
	combat.play_card(wait)
	check_eq(combat.player.block, 5, "Resolve adds to Block")
	guard.next_move = "bite"
	var guard_hp: int = guard.hp
	combat.end_turn()
	# 40 - (10 damage - 5 Block - 5 Fortify) + 4 Regeneration.
	check_eq(combat.player.hp, 44, "Fortify blocks and Regeneration heals")
	check_eq(combat.player.status("regen"), 3, "drops by 1")
	check_eq(guard.hp, guard_hp - 3, "Thorns hurts whoever strikes")


func test_damage_bonus() -> void:
	var card: CardInstance = _card([{"type": "damage", "amount": 2,
		"bonus": {"per": "block", "amount": 1}}])
	var mad: CardInstance = _card([{"type": "damage", "amount": 2,
		"bonus": {"per": "madness", "amount": 4}}])
	var combat: Combat = _combat([card, mad], ["scp_049"])
	var target: Enemy = combat.enemies[0]
	combat.player.block = 7
	combat.play_card(card, target)
	check_eq(target.hp, target.max_hp - 9, "based on Block")
	combat.player.sanity = 50
	combat.play_card(mad, target)
	check_eq(target.hp, target.max_hp - 19, "based on madness")


func test_enemies_can_add_cards_and_summon() -> void:
	var combat: Combat = _combat([_card([])], ["site_director"])
	combat.end_turn()
	check_eq(combat.cards_created, 1, "adds a card")
	check_eq(combat.piles.total(), 2, "only during the combat")
	check_eq(combat.madness_gained.size(), 0, "does not stay in the deck")
	combat.end_turn()
	combat.end_turn()
	check_eq(combat.enemies.size(), 2, "calls a guard")


func test_invalid_new_effects_are_reported() -> void:
	for effect: Dictionary in [
			{"type": "summon", "amount": 1, "enemy": "infected_guard"},
			{"type": "add_card", "amount": 1},
			{"type": "block", "amount": 1, "bonus": {"per": "block", "amount": 1}},
			{"type": "damage", "amount": 1, "bonus": {"per": "luna", "amount": 1}}]:
		var errors: Array[String] = []
		EffectSpec.parse_list([effect], "x", true, errors)
		check_eq(errors.size(), 1, "rejects %s" % effect)
	var enemy_errors: Array[String] = []
	EnemyDef.from_dict({"id": "x", "hp": [1, 1], "moves": {"a": []}, "trait": "shy",
		"provoked": ["b"], "pattern": {"type": "sequence", "moves": ["a"]}}, enemy_errors)
	check_eq(enemy_errors.size(), 1, "'shy' needs moves that exist")


func _machine(seed_text: String) -> Run:
	var run: Run = Run.new(_data, "field_agent", seed_text)
	var entrance: ZoneMap.Room = run.available_rooms()[0]
	entrance.type = "event"
	run.enter_room(entrance)
	run.event = _data.events["scp_914"]
	return run


func _refine(run: Run, choice_id: String, card: CardInstance) -> void:
	for choice: EventDef.Choice in run.event.choices:
		if choice.id == choice_id:
			check(not run.choose(choice), "asks for a card")
			check(run.choose(choice, card), "accepts %s" % choice_id)


func test_scp_914_settings() -> void:
	var rough: Run = _machine("R")
	_refine(rough, "rough", rough.deck[0])
	check_eq([rough.deck.size(), rough.supplies], [9, 60 + Run.REFINE_SCRAP], "Rough")
	var coarse: Run = _machine("C")
	_refine(coarse, "coarse", coarse.deck[0])
	check_eq(coarse.deck.size(), 11, "Coarse: one for two")
	var same: Run = _machine("S")
	_refine(same, "one_to_one", same.deck[0])
	check_eq([same.deck.size(), same.deck[-1].def.rarity], [10, "common"], "1:1")
	var fine: Run = _machine("F")
	_refine(fine, "fine", fine.deck[0])
	check(fine.deck[0].def.is_upgraded, "Fine upgrades")
	var cursed: Run = _machine("F2")
	cursed.deck.append(CardInstance.new(_data.cards["guilt"]))
	_refine(cursed, "fine", cursed.deck[-1])
	check_eq(cursed.deck[-1].def.rarity, "uncommon", "Fine with something that cannot be upgraded")
	var results: Dictionary[String, bool] = {}
	for i: int in 20:
		var very: Run = _machine("V%d" % i)
		_refine(very, "very_fine", very.deck[0])
		results[very.deck[-1].def.rarity] = true
		check(very.deck[-1].def.is_upgraded or very.deck[-1].def.id == "brass_splinter", "Very Fine")
		check_eq(very.event_changes.size(), 2, "reports what changed")
	check_eq(results.size(), 2, "both outcomes happen")


func test_minimum_content() -> void:
	var count: Dictionary[String, int] = {}
	for card: CardDef in _data.cards.values():
		var group: String = "bad" if card.type in ["madness", "curse"] else card.character
		count[group] = count.get(group, 0) + 1
	check(count["field_agent"] >= 40 and count["bad"] >= 15, "cartas")
	for character: String in ["investigator", "d_class", "technician"]:
		check(count[character] >= 13, "cards of %s" % character)
	var found: int = _data.relics.values().filter(
			func(relic: RelicDef) -> bool: return relic.rarity != "starter").size()
	check(found >= 15 and _data.events.size() >= 20, "relics found in runs, and events")
	for zone: int in [1, 2, 3]:
		check(_data.has_zone(zone), "zone %d" % zone)
		check(_data.encounters_for(zone, "combat").size() >= 5, "varied combats")
	for id: String in ["scp_173", "scp_049", "scp_096", "scp_682", "scp_106", "scp_939"]:
		check(_data.enemies.has(id), id)
	check(_data.events.has("scp_914"), "scp_914")
