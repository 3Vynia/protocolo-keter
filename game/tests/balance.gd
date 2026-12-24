extends SceneTree
## Balance report: plays many runs without UI and summarises them by zone
## and by encounter. Run it with tools/balance.sh [runs] [character].


class Tally extends RefCounted:
	var fights: int = 0
	var losses: int = 0
	var turns: int = 0
	var hp_lost: int = 0


func _initialize() -> void:
	var errors: Array[String] = []
	var data: GameData = GameData.load_all(errors)
	if not errors.is_empty():
		printerr("\n".join(errors))
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var total: int = int(args[0]) if args.size() > 0 else 400
	var character_id: String = args[1] if args.size() > 1 else "field_agent"
	var threat: int = int(args[2]) if args.size() > 2 else 0
	var tallies: Dictionary[String, Tally] = {}
	var reached: Dictionary[int, int] = {1: 0, 2: 0, 3: 0}
	var bosses: Dictionary[int, int] = {1: 0, 2: 0, 3: 0}
	var sanity: int = 0
	var deck: int = 0
	var won: int = 0
	for i: int in total:
		var run: Run = Run.new(data, character_id, "BAL-%d" % i, [], threat)
		var rng: SeededRng = run.rng.stream("auto_runner")
		while run.phase != Run.Phase.WON and run.phase != Run.Phase.LOST:
			if run.phase == Run.Phase.COMBAT:
				_fight(run, tallies)
			else:
				AutoRunner.step(run, rng)
		for zone: int in range(1, run.zone + 1):
			reached[zone] += 1
		if run.room != null and run.room.type == "boss":
			bosses[run.zone] += 1
		for zone: int in range(1, run.zone):
			bosses[zone] += 1
		sanity += run.player.sanity
		deck += run.deck.size()
		if run.phase == Run.Phase.WON:
			won += 1
	print("%d runs, %d won (%.1f %%)" % [total, won, 100.0 * won / total])
	for zone: int in reached:
		print("  zone %d: %d reach it, %d reach the boss" % [zone, reached[zone], bosses[zone]])
	print("  at the end: average Sanity %d, average deck %d" % [sanity / total, deck / total])
	print("\n%-20s %6s %8s %7s %9s" % ["encounter", "times", "deaths", "turns", "hp/combat"])
	for encounter: EncounterDef in data.encounters.values():
		if tallies.has(encounter.id):
			var tally: Tally = tallies[encounter.id]
			print("%d %-18s %6d %7.1f%% %7.1f %9.1f" % [encounter.zone, encounter.id, tally.fights,
				100.0 * tally.losses / tally.fights, float(tally.turns) / tally.fights,
				float(tally.hp_lost) / tally.fights])
	quit()


func _fight(run: Run, tallies: Dictionary[String, Tally]) -> void:
	var id: String = run.encounter.id
	if not tallies.has(id):
		tallies[id] = Tally.new()
	var combat: Combat = run.make_combat()
	AutoPlayer.play(combat, run.data)
	var tally: Tally = tallies[id]
	tally.fights += 1
	tally.losses += int(combat.phase == Combat.Phase.LOST)
	tally.turns += combat.turn
	tally.hp_lost += run.player.hp - combat.player.hp
	run.finish_combat(combat)
	if not combat.is_over():
		printerr("endless combat: %s" % id)
		run.phase = Run.Phase.LOST
