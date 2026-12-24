extends TestCase
## Sanity, Breach and Containment.

var _data: GameData


func _init() -> void:
	var errors: Array[String] = []
	_data = GameData.load_all(errors)


func _card(effects: Array, extra: Dictionary = {}) -> CardInstance:
	var raw: Dictionary = {"id": "t", "type": "skill", "rarity": "common", "cost": 0,
		"effects": effects}
	raw.merge(extra, true)
	var errors: Array[String] = []
	var def: CardDef = CardDef.from_dict(raw, errors)
	check_eq(errors, [] as Array[String], "test card")
	return CardInstance.new(def)


func _enemy(moves: Array, extra: Dictionary = {}) -> EnemyDef:
	var table: Dictionary = {}
	for i: int in moves.size():
		table["m%d" % i] = moves[i]
	var raw: Dictionary = {"id": "e", "hp": [50, 50], "moves": table,
		"pattern": {"type": "sequence", "moves": table.keys()}}
	raw.merge(extra, true)
	var errors: Array[String] = []
	var def: EnemyDef = EnemyDef.from_dict(raw, errors)
	check_eq(errors, [] as Array[String], "test enemy")
	return def


func _combat(deck: Array[CardInstance], enemies: Array[EnemyDef], sanity: int = 100,
		hp: int = 70) -> Combat:
	var combat: Combat = Combat.new(
		SeededRng.new("T"), Player.new(hp, hp, sanity), deck, enemies)
	combat.start(_data)
	return combat


const WAIT: Array = [{"type": "block", "amount": 1}]


func test_madness_levels() -> void:
	var expected: Dictionary[int, int] = {
		100: 0, 76: 0, 75: 1, 51: 1, 50: 2, 26: 2, 25: 3, 1: 3, 0: 4}
	for sanity: int in expected:
		check_eq(Player.new(10, 10, sanity).madness_level(), expected[sanity], "at %d" % sanity)
	var player: Player = Player.new(10, 10, 5)
	check_eq(player.change_sanity(-20), -5, "does not go below 0")
	check_eq(player.change_sanity(500), 100, "does not go above 100")


func test_each_threshold_adds_its_madness_card() -> void:
	var fall: CardInstance = _card([{"type": "lose_sanity", "amount": 25}])
	var plunge: CardInstance = _card([{"type": "lose_sanity", "amount": 60}])
	var combat: Combat = _combat([fall, plunge], [_enemy([WAIT])])
	combat.play_card(fall)
	check_eq(combat.madness_gained.size(), 1, "first threshold")
	check_eq(combat.madness_gained[0].madness_level, 1, "card of its level")
	check_eq(combat.piles.total(), 3, "enters the deck")
	combat.play_card(plunge)
	check_eq(combat.player.sanity, 15, "cordura")
	var levels: Array[int] = []
	for card: CardDef in combat.madness_gained:
		levels.append(card.madness_level)
	check_eq(levels, [1, 2, 3] as Array[int], "one card per threshold crossed")


func test_recovering_does_not_add_madness() -> void:
	var rest: CardInstance = _card([{"type": "gain_sanity", "amount": 30}])
	var combat: Combat = _combat([rest], [_enemy([WAIT])], 40)
	combat.play_card(rest)
	check_eq(combat.player.sanity, 70, "recupera")
	check_eq(combat.madness_gained.size(), 0, "no new cards")


func test_madness_changes_perceived_intents() -> void:
	var attack: Array = [{"type": "damage", "amount": 9}]
	var combat: Combat = _combat([_card([])], [_enemy([attack, WAIT])])
	var enemy: Enemy = combat.enemies[0]
	enemy.imagined_move = "m1"
	combat.player.sanity = 100
	var sane: Dictionary = combat.perceived_intent_of(enemy)
	check_eq([sane["damage"], sane["madness"], sane["hidden"]], [9, 0, false], "cuerdo")
	combat.player.sanity = 75
	check_eq(combat.perceived_intent_of(enemy)["madness"], 1, "altered text")
	check_eq(combat.perceived_intent_of(enemy)["hidden"], false, "number visible")
	combat.player.sanity = 50
	check_eq(combat.perceived_intent_of(enemy)["hidden"], true, "number hidden")
	check_eq(combat.perceived_intent_of(enemy)["damage"], 9, "but true")
	combat.player.sanity = 25
	check_eq(combat.perceived_intent_of(enemy)["kinds"], ["defend"] as Array[String], "false intent")
	check_eq(combat.intent_of(enemy)["damage"], 9, "the real one does not change")
	combat.end_turn()
	check_eq(combat.player.hp, 61, "the enemy does what it was going to do")


func test_card_changes_with_madness() -> void:
	var card: CardInstance = _card([{"type": "damage", "amount": 5}], {"insane": {"level": 2,
		"effects": [{"type": "damage", "amount": 8, "target": "all_opponents"}]}})
	var combat: Combat = _combat([card], [_enemy([WAIT])], 51)
	check(not combat.can_play(card), "sane: asks for a target")
	combat.player.sanity = 50
	check(combat.play_card(card), "insane: it no longer asks for it")
	check_eq(combat.enemies[0].hp, 42, "altered effect")


func test_hand_effects_at_end_of_turn() -> void:
	var curse: CardInstance = _card([], {"hand_effects": [{"type": "lose_hp", "amount": 4}]})
	var combat: Combat = _combat([curse], [_enemy([WAIT])])
	combat.end_turn()
	check_eq(combat.player.hp, 66, "hurts if still in hand")
	combat.play_card(curse)
	combat.end_turn()
	check_eq(combat.player.hp, 66, "playing it avoids it")
	var fatal: Combat = _combat([curse], [_enemy([WAIT])], 100, 3)
	fatal.end_turn()
	check_eq(fatal.phase, Combat.Phase.LOST, "can kill")


func test_breach_fills_triggers_and_resets() -> void:
	var combat: Combat = _combat([_card([])], [_enemy([WAIT])])
	var events: Array[String] = []
	combat.event_emitted.connect(
		func(event: Dictionary) -> void: events.append(str(event["type"])))
	for i: int in Combat.BREACH_MAX - 1:
		combat.end_turn()
	check_eq(combat.breach, Combat.BREACH_MAX - 1, "rises one per turn")
	check_eq(combat.enemies.size(), 1, "no reinforcements yet")
	combat.end_turn()
	check(events.has("breach"), "there is a breach")
	check_eq(combat.breach, 0, "empties")
	check_eq(combat.enemies.size(), 2, "reinforcements arrive")
	check(not combat.enemies[1].next_move.is_empty(), "the reinforcement announces its intent")
	check(combat.player.sanity < 100, "damages Sanity")


func test_breach_can_be_delayed() -> void:
	var seal: CardInstance = _card([{"type": "lower_breach", "amount": 2}])
	var combat: Combat = _combat([seal], [_enemy([WAIT])])
	combat.play_card(seal)
	check_eq(combat.breach, 0, "does not go below 0")
	for i: int in 3:
		combat.end_turn()
	combat.play_card(seal)
	check_eq(combat.breach, 1, "retrocede")


func test_reinforcements_respect_enemy_limit() -> void:
	var wall: EnemyDef = _enemy([WAIT])
	var combat: Combat = _combat([_card([])], [wall, wall, wall, wall])
	for i: int in Combat.BREACH_MAX:
		combat.end_turn()
	check_eq(combat.enemies.size(), Combat.MAX_ENEMIES, "no room for more")


func test_containment_turns_enemy_into_ally() -> void:
	var net: CardInstance = _card([{"type": "contain", "amount": 6}])
	var anomaly: EnemyDef = _enemy([[{"type": "damage", "amount": 5}]], {"containment": 10,
		"ally": {"turns": 2, "effects": [
			{"type": "damage", "amount": 7, "target": "random_opponent"},
			{"type": "block", "amount": 3}]}})
	var combat: Combat = _combat([net], [anomaly, _enemy([[{"type": "damage", "amount": 5}]])])
	combat.play_card(net, combat.enemies[0])
	check_eq(combat.enemies[0].containment, 4, "Containment drops")
	check_eq(combat.enemies[0].hp, 50, "without dealing damage")
	combat.end_turn()
	check_eq(combat.player.hp, 60, "still attacks")
	combat.play_card(net, combat.enemies[0])
	check_eq(combat.contained.size(), 1, "contenida")
	check_eq(combat.living_enemies().size(), 1, "no longer an enemy")
	check_eq(combat.phase, Combat.Phase.PLAYER_TURN, "the combat goes on")
	combat.end_turn()
	check_eq(combat.enemies[1].hp, 43, "attacks your enemy")
	check_eq(combat.player.hp, 58, "and protects you: 5 - 3")
	combat.end_turn()
	check_eq(combat.allies.size(), 0, "leaves when its turns are over")
	combat.end_turn()
	check_eq(combat.enemies[1].hp, 36, "and stops helping")


func test_containing_the_last_enemy_wins() -> void:
	var net: CardInstance = _card([{"type": "contain", "amount": 10}])
	var anomaly: EnemyDef = _enemy([WAIT], {"containment": 10,
		"ally": {"turns": 1, "effects": [{"type": "block", "amount": 1}]}})
	var combat: Combat = _combat([net], [anomaly])
	combat.play_card(net, combat.enemies[0])
	check_eq(combat.phase, Combat.Phase.WON, "victory without killing")


func test_uncontainable_enemy_ignores_it() -> void:
	var net: CardInstance = _card([{"type": "contain", "amount": 10}])
	var combat: Combat = _combat([net], [_enemy([WAIT])])
	combat.play_card(net, combat.enemies[0])
	check_eq(combat.phase, Combat.Phase.PLAYER_TURN, "no effect")


func test_invalid_anomaly_data_is_reported() -> void:
	var base: Dictionary = {"id": "x", "type": "skill", "rarity": "common", "cost": 1, "effects": []}
	var bad_cards: Array[Dictionary] = [
		{"insane": {"level": 5, "effects": []}},
		{"insane": {"level": 1}},
		{"type": "madness"},
		{"hand_effects": [{"type": "damage", "amount": 1}]},
		{"effects": [{"type": "lose_sanity", "amount": 1, "target": "opponent"}]},
	]
	for extra: Dictionary in bad_cards:
		var errors: Array[String] = []
		check(CardDef.from_dict(base.merged(extra, true), errors) == null, "rejects %s" % extra)
	var enemy: Dictionary = {"id": "x", "hp": [1, 1], "moves": {"a": []}, "containment": 5,
		"pattern": {"type": "sequence", "moves": ["a"]}}
	var enemy_errors: Array[String] = []
	check(EnemyDef.from_dict(enemy, enemy_errors) == null, "Containment without ally")
