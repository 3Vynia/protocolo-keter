extends TestCase
## Map, rooms, economy and complete runs.

var _data: GameData


func _init() -> void:
	var errors: Array[String] = []
	_data = GameData.load_all(errors)
	check_eq(errors, [] as Array[String], "datos")


func _run(seed_text: String = "T") -> Run:
	return Run.new(_data, "field_agent", seed_text)


## Puts the player in a room of the requested kind.
func _run_in(type: String, seed_text: String = "T") -> Run:
	var run: Run = _run(seed_text)
	var entrance: ZoneMap.Room = run.available_rooms()[0]
	entrance.type = type
	check(run.enter_room(entrance), "enters %s" % type)
	return run


func _map_text(map: ZoneMap) -> String:
	var text: String = ""
	for row: int in map.rows.size():
		for room: ZoneMap.Room in map.rooms_in(row):
			text += "%d,%d %s %s\n" % [row, room.column, room.type, room.next]
	return text


func test_maps_are_valid() -> void:
	check_eq(_map_text(_run("A").map), _map_text(_run("A").map), "same seed, same map")
	check(_map_text(_run("A").map) != _map_text(_run("B").map), "another seed, another map")
	for i: int in 300:
		var map: ZoneMap = ZoneMap.generate(SeededRng.new("MAPA-%d" % i))
		var counts: Dictionary[String, int] = {}
		var reachable: Dictionary[ZoneMap.Room, bool] = {}
		for room: ZoneMap.Room in map.rooms_in(0):
			reachable[room] = true
		check(reachable.size() >= 2, "several entrances")
		for row: int in ZoneMap.ROWS:
			for room: ZoneMap.Room in map.rooms_in(row):
				counts[room.type] = counts.get(room.type, 0) + 1
				check(reachable.has(room), "reachable room")
				check(not room.next.is_empty(), "room with an exit")
				for column: int in room.next:
					var next_room: ZoneMap.Room = map.room(row + 1, column)
					check(next_room != null, "the exit exists")
					reachable[next_room] = true
					if ZoneMap.NO_REPEAT.has(room.type):
						check(next_room.type != room.type, "no %s in a row" % room.type)
					for other: ZoneMap.Room in map.rooms_in(row):
						if row < ZoneMap.ROWS - 1 and other.column > room.column:
							for other_column: int in other.next:
								check(other_column >= column, "paths without crossings")
		check(counts.has("shop") and counts.has("elite"), "shop and elite")
		check_eq(map.rooms_in(ZoneMap.ROWS)[0].type, "boss", "boss at the end")


func test_only_connected_rooms_can_be_entered() -> void:
	var run: Run = _run()
	check(not run.enter_room(run.map.rooms_in(1)[0]), "rows cannot be skipped")
	check(run.enter_room(run.available_rooms()[0]), "valid entrance")
	check_eq(run.available_rooms().size(), 0, "the room must be finished")


func test_combat_result_carries_over() -> void:
	var run: Run = _run_in("combat")
	var combat: Combat = run.make_combat()
	combat.start(_data)
	run.finish_combat(combat)
	check_eq(run.phase, Run.Phase.COMBAT, "no reward without finishing")
	combat.player.hp = 33
	combat._change_sanity(-30)
	for enemy: Enemy in combat.enemies:
		combat._hit(999, combat.player, enemy)
	var supplies: int = run.supplies
	run.finish_combat(combat)
	check_eq(run.player.hp, 33 + 4, "health, plus what the starting rations heal")
	check_eq(run.player.sanity, 70, "cordura")
	check_eq(run.deck.size(), 11, "Madness stays in the deck")
	check_eq(run.phase, Run.Phase.REWARD, "recompensa")
	check_eq(run.supplies, supplies + run.reward.supplies, "suministros")
	check_eq(run.reward.cards.size(), 3, "three cards")
	check(run.reward.cards[0] != run.reward.cards[1], "distintas")
	run.take_reward_card(run.reward.cards[1])
	check_eq(run.deck.size(), 12, "picks one")
	check_eq(run.phase, Run.Phase.MAP, "back to the map")


func test_losing_ends_the_run() -> void:
	var run: Run = _run_in("combat")
	var combat: Combat = run.make_combat()
	combat.start(_data)
	combat._hit(999, combat.enemies[0], combat.player)
	run.finish_combat(combat)
	check_eq(run.phase, Run.Phase.LOST, "derrota")


func test_elite_gives_relic() -> void:
	var run: Run = _run_in("elite")
	check_eq(run.encounter.kind, "elite", "elite encounter")
	var combat: Combat = run.make_combat()
	combat.start(_data)
	combat._hit(999, combat.player, combat.enemies[0])
	run.finish_combat(combat)
	check_eq(run.relics.size(), 2, "the starting one and another")
	check(run.relics.has(run.reward.relic), "the reward's")


func test_shop() -> void:
	var run: Run = _run_in("shop")
	check_eq(run.shop_items.size(), Run.SHOP_CARDS + Run.SHOP_RELICS, "items")
	var item: Run.ShopItem = run.shop_items[0]
	run.supplies = item.price - 1
	check(not run.buy(item), "no supplies")
	run.supplies = item.price + Run.PURGE_PRICE
	check(run.buy(item), "compra")
	check(not run.buy(item), "not sold twice")
	check_eq(run.deck.size(), 11, "card added")
	check(run.buy_purge(run.deck[0]), "purga")
	check_eq([run.deck.size(), run.supplies], [10, 0], "removes the card and charges")
	run.supplies = 500
	check(not run.buy_purge(run.deck[0]), "one purge per shop")
	run.leave_shop()
	check_eq(run.phase, Run.Phase.MAP, "sale")


func test_rest_allows_one_action() -> void:
	var healing: Run = _run_in("rest")
	healing.player.hp = 10
	healing.player.sanity = 60
	healing.rest_heal()
	check_eq([healing.player.hp, healing.player.sanity], [33, 70], "heals 30 % and 10 Sanity")
	healing.rest_heal()
	check_eq(healing.player.hp, 33, "only once")
	var upgrading: Run = _run_in("rest")
	var card: CardInstance = upgrading.deck[0]
	check(upgrading.rest_upgrade(card), "mejora")
	check(card.def.is_upgraded, "upgraded card")
	check_eq(card.def.effects[0]["amount"], 9, "more damage")
	check(not card.can_upgrade(), "only once")
	var purging: Run = _run_in("rest")
	check(purging.rest_purge(purging.deck[0]), "purga")
	check_eq(purging.deck.size(), 9, "one card fewer")


func test_event_effects_and_requirements() -> void:
	var run: Run = _run_in("event")
	run.event = _data.events["amnestic_clinic"]
	var remove: EventDef.Choice = run.event.choices[0]
	check(not run.can_choose(remove), "needs a Madness card")
	run._change_sanity(-30)
	check(run.can_choose(remove), "now has one")
	check_eq(run.deck.size(), 11, "losing Sanity outside combat also adds it")
	check(run.choose(remove), "elige")
	check_eq([run.deck.size(), run.player.hp], [10, 69], "consecuencias")
	run.leave_event()
	check_eq(run.phase, Run.Phase.MAP, "back to the map")


func test_event_can_start_a_fight_or_kill() -> void:
	var fighting: Run = _run_in("event")
	fighting.event = _data.events["wounded_guard"]
	fighting.choose(fighting.event.choices[1])
	fighting.leave_event()
	check_eq(fighting.phase, Run.Phase.COMBAT, "combate")
	check_eq(fighting.encounter.id, "lone_guard", "the given one")
	var dying: Run = _run_in("event")
	dying.event = _data.events["feeding_time"]
	dying.player.hp = 5
	dying.choose(dying.event.choices[0])
	dying.leave_event()
	check_eq(dying.phase, Run.Phase.LOST, "an event can kill")


func test_relics_trigger() -> void:
	var run: Run = _run_in("combat")
	run._gain_relic(_data.relics["dead_mans_tags"])
	check_eq(run.player.max_hp, 83, "when obtained")
	for id: String in ["riot_plate", "adrenal_pump", "interview_tape"]:
		run._gain_relic(_data.relics[id])
	run.player.hp = 50
	var combat: Combat = run.make_combat()
	combat.start(_data)
	check_eq([combat.player.block, combat.energy, combat.piles.hand.size()], [8, 4, 6],
		"when the combat starts")
	for enemy: Enemy in combat.enemies:
		combat._hit(999, combat.player, enemy)
	run.finish_combat(combat)
	check_eq(run.player.hp, 54, "after the victory")


func test_scp_173_cannot_move_while_watched() -> void:
	var run: Run = _run_in("boss")
	var combat: Combat = run.make_combat()
	combat.start(_data)
	var statue: Enemy = combat.enemies[0]
	for cost: int in [1, 2, 3]:
		check_eq(statue.watch_cost, cost, "watching costs %d" % cost)
		combat.energy = cost
		combat.end_turn()
		check_eq([combat.player.hp, combat.player.sanity], [75, 100], "does not move")
	combat.end_turn()
	check_eq(combat.player.sanity, 92, "with 3 Energy you have to blink")
	check_eq(statue.watch_cost, 1, "and it starts over")
	combat.energy = 0
	combat.end_turn()
	check_eq(combat.player.hp, 75 - 23, "unwatched, it attacks with its Strength: 21 + 2")


func test_scp_131_helps_watch_scp_173() -> void:
	var run: Run = _run_in("boss")
	run._gain_relic(_data.relics["scp_131"])
	var combat: Combat = run.make_combat()
	combat.start(_data)
	var statue: Enemy = combat.enemies[0]
	check_eq(combat.energy_to_watch(statue), 0, "the Eye Pods pay the first point")
	combat.energy = 0
	combat.end_turn()
	check_eq([combat.player.hp, combat.player.sanity], [75, 100], "watched with no Energy left")
	check_eq(combat.energy_to_watch(statue), 1, "the next turn costs one less than 2")


func test_same_seed_gives_identical_run() -> void:
	for i: int in 5:
		var results: Array[Array] = []
		for repeat: int in 2:
			var run: Run = _run("IGUAL-%d" % i)
			AutoRunner.play(run)
			var ids: Array[String] = []
			for card: CardInstance in run.deck:
				ids.append(card.def.id)
			results.append([run.phase, run.player.hp, run.player.sanity, run.supplies, ids])
		check_eq(results[0], results[1], "seed %d" % i)


func test_complete_runs() -> void:
	var won: int = 0
	var boss_reached: int = 0
	var total: int = 300
	for i: int in total:
		var run: Run = _run("RUN-%d" % i)
		AutoRunner.play(run)
		check(run.phase in [Run.Phase.WON, Run.Phase.LOST], "run %d ends" % i)
		check_eq(run.player.is_alive(), run.phase == Run.Phase.WON, "consistent result")
		won += int(run.phase == Run.Phase.WON)
		boss_reached += int(run.room.type == "boss")
	print("       %d runs: %d end at a boss, %d win" % [total, boss_reached, won])
	check(won > 0, "can be won")
