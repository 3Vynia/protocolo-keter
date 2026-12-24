extends TestCase
## Complete combats with the real content and fixed seeds.

const GROUPS: Array[Array] = [
	["infected_guard"],
	["flesh_amalgam"],
	["deranged_subject", "deranged_subject"],
	["infected_guard", "deranged_subject"],
]

var _data: GameData


func _init() -> void:
	var errors: Array[String] = []
	_data = GameData.load_all(errors)


func _make(seed_text: String, group: Array, all_cards: bool = false) -> Combat:
	var agent: CharacterDef = _data.characters["field_agent"]
	var deck_ids: Array[String] = agent.starter_deck.duplicate()
	if all_cards:
		deck_ids.append_array(_data.cards.keys())
	var defs: Array[EnemyDef] = []
	for enemy_id: String in group:
		defs.append(_data.enemies[enemy_id])
	return Combat.new(SeededRng.new(seed_text), Player.new(agent.max_hp),
		_data.make_deck(deck_ids), defs, agent.energy)


func _record(combat: Combat) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	combat.event_emitted.connect(func(event: Dictionary) -> void: events.append(event))
	AutoPlayer.play(combat, _data)
	return events


func test_same_seed_gives_identical_combat() -> void:
	for group: Array in GROUPS:
		var first: Array[Dictionary] = _record(_make("SITIO-19", group, true))
		check(first.size() > 10, "there are events")
		check_eq(_record(_make("SITIO-19", group, true)), first, "repeat with %s" % [group])
	check(_record(_make("A", GROUPS[0])) != _record(_make("B", GROUPS[0])), "another seed, another combat")


## Pinned result: warns if a change alters the rules by accident.
func test_golden_combat() -> void:
	var combat: Combat = _make("KETER", GROUPS[3])
	AutoPlayer.play(combat, _data)
	check_eq(combat.phase, Combat.Phase.WON, "victoria")
	check_eq(combat.turn, 3, "turnos")
	check_eq(combat.player.hp, 66, "health left")


func test_many_combats_keep_invariants() -> void:
	var wins: int = 0
	var total: int = 0
	for group: Array in GROUPS:
		for i: int in 100:
			var all_cards: bool = i % 2 == 0
			var combat: Combat = _make("INV-%d" % i, group, all_cards)
			var cards: int = combat.piles.total()
			AutoPlayer.play(combat, _data)
			var label: String = "%s with seed INV-%d" % [group, i]
			check(combat.is_over(), "termina: " + label)
			check_eq(combat.piles.total(), cards + combat.madness_gained.size() + combat.cards_created, "keeps the cards: " + label)
			check(combat.energy >= 0, "valid Energy: " + label)
			var won: bool = combat.phase == Combat.Phase.WON
			check_eq(combat.player.is_alive(), won, "consistent result: " + label)
			check_eq(combat.living_enemies().is_empty(), won, "consistent enemies: " + label)
			total += 1
			wins += int(won)
	print("       simulated %d combats, %d victories" % [total, wins])
	check(wins > 0, "can be won")
