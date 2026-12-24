extends TestCase
## Saving the run, profile, unlocks and characters.

const DIR: String = "user://tests/progress"

var _data: GameData


func _init() -> void:
	var errors: Array[String] = []
	_data = GameData.load_all(errors)
	check_eq(errors, [] as Array[String], "datos")
	DirAccess.make_dir_recursive_absolute(DIR)


## What would be saved, as it comes out after going through JSON.
func _snapshot(run: Run) -> Variant:
	return JSON.parse_string(JSON.stringify(RunSave.to_dict(run)))


func _reload(run: Run) -> Run:
	var raw: Dictionary = _snapshot(run)
	var errors: Array[String] = []
	var copy: Run = RunSave.from_dict(_data, raw, errors)
	check_eq(errors, [] as Array[String], "can be loaded")
	return copy


func test_saved_run_continues_exactly_the_same() -> void:
	for seed_text: String in ["GUARDA-1", "GUARDA-2"]:
		var run: Run = Run.new(_data, "field_agent", seed_text)
		var steps: int = 0
		while run.phase != Run.Phase.WON and run.phase != Run.Phase.LOST and steps < AutoRunner.MAX_STEPS:
			var copy: Run = _reload(run)
			check_eq(_snapshot(copy), _snapshot(run), "same after loading (step %d)" % steps)
			AutoRunner.step(run, SeededRng.new("decide/%d" % steps))
			AutoRunner.step(copy, SeededRng.new("decide/%d" % steps))
			check_eq(_snapshot(copy), _snapshot(run), "still the same (step %d)" % steps)
			if not failures.is_empty():
				return
			steps += 1
		check(steps > 20, "the run has progressed")


func test_save_file_round_trip_and_bad_files() -> void:
	var path: String = DIR.path_join("run.json")
	var run: Run = Run.new(_data, "field_agent", "ARCHIVO")
	run.enter_room(run.available_rooms()[0])
	RunSave.write(run, path)
	var loaded: Run = RunSave.read(_data, path)
	check(loaded != null, "is read")
	check_eq(_snapshot(loaded), _snapshot(run), "igual")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	check(RunSave.read(_data, path) == null, "a damaged file is not loaded")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": RunSave.VERSION, "character": "field_agent",
		"seed": "X", "phase": "MAP", "deck": ["does_not_exist"]}))
	file.close()
	check(RunSave.read(_data, path) == null, "an unknown card invalidates the run")
	RunSave.delete(path)
	check(not RunSave.exists(path), "is deleted")


func test_profile_records_runs_and_unlocks() -> void:
	var path: String = DIR.path_join("profile.json")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var profile: Profile = Profile.open(path)
	check_eq(profile.points, 0, "starts with no points")
	check(not profile.is_character_available(_data, "investigator"), "investigator locked")
	check(profile.is_character_available(_data, "field_agent"), "the agent is always there")
	var run: Run = Run.new(_data, "field_agent", "PERFIL")
	AutoRunner.play(run)
	var earned: int = profile.record(run)
	check(earned > 0 and earned == run.score(), "gives points")
	check_eq(profile.history.size(), 1, "historial")
	check(not profile.seen_enemies.is_empty(), "records the enemies seen")
	var unlock: UnlockDef = _data.unlocks["investigator"]
	profile.points = unlock.cost - 1
	check(not profile.unlock(unlock), "no alcanza")
	profile.points = unlock.cost + 5
	check(profile.unlock(unlock), "is unlocked")
	check_eq(profile.points, 5, "costs what it says")
	check(profile.is_character_available(_data, "investigator"), "now available")
	var again: Profile = Profile.open(path)
	check_eq([again.points, again.unlocked, again.runs], [5, ["investigator"], 1], "is kept")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[basura")
	file.close()
	check_eq(Profile.open(path).points, 0, "a damaged profile does not stop play")


func test_locked_content_is_never_offered() -> void:
	var locked: Array[String] = Profile.new("").locked_ids(_data)
	check(locked.has("last_magazine") and locked.has("saints_finger"), "some cards and relics are locked")
	for i: int in 30:
		var run: Run = Run.new(_data, "field_agent", "BLOQUEO-%d" % i, locked)
		AutoRunner.play(run)
		for card: CardInstance in run.deck:
			check(not locked.has(card.def.id), "locked card %s" % card.def.id)
		for relic: RelicDef in run.relics:
			check(not locked.has(relic.id), "locked relic %s" % relic.id)
		if not failures.is_empty():
			return


func test_each_character_gets_only_their_cards() -> void:
	for character: CharacterDef in _data.characters.values():
		check(_data.relics.has(character.starter_relic), "starting relic of %s" % character.id)
		var won: int = 0
		for i: int in 40:
			var run: Run = Run.new(_data, character.id, "%s-%d" % [character.id, i])
			AutoRunner.play(run)
			check(run.phase in [Run.Phase.WON, Run.Phase.LOST], "%s finishes" % character.id)
			won += int(run.phase == Run.Phase.WON)
			for card: CardInstance in run.deck:
				var def: CardDef = card.def
				check(def.character.is_empty() or def.character == character.id or def.shared,
						"%s should not have %s" % [character.id, def.id])
			if not failures.is_empty():
				return
		print("       %s: won %d of 40 runs" % [character.id, won])


func test_new_mechanics() -> void:
	var errors: Array[String] = []
	var player: Player = Player.new(60)
	player.hp = 30
	var deck: Array[CardInstance] = [CardInstance.new(_data.cards["scrap_fight"]),
		CardInstance.new(_data.cards["whispered_name"]), CardInstance.new(_data.cards["sentry_gun"]),
		CardInstance.new(_data.cards["shiv"])]
	var enemies: Array[EnemyDef] = [_data.enemies["scp_682"]]
	var combat: Combat = Combat.new(SeededRng.new("MECÁNICAS"), player, deck, enemies)
	combat.relics = [_data.relics["prison_tattoo"]] as Array[RelicDef]
	combat.start(_data)
	var target: Enemy = combat.enemies[0]
	var by_id: Dictionary[String, CardInstance] = {}
	for card: CardInstance in combat.piles.hand:
		by_id[card.def.id] = card
	var hp: int = target.hp
	combat.play_card(by_id["scrap_fight"], target)
	check_eq(hp - target.hp, 4 + 2 * 3, "scrap fight: +2 per 10 health lost")
	var sanity: int = combat.player.sanity
	combat.play_card(by_id["whispered_name"], target)
	check_eq(combat.player.sanity, sanity - 5, "costs Sanity")
	combat.play_card(by_id["shiv"], target)
	check_eq(combat.player.status("strength"), 1, "the tattoo gives Strength when hurt")
	check_eq(errors, [] as Array[String], "no errors")
	var turret_deck: Array[CardInstance] = [CardInstance.new(_data.cards["sentry_gun"])]
	var turret_fight: Combat = Combat.new(SeededRng.new("TORRETA"), Player.new(60), turret_deck,
			[_data.enemies["deranged_subject"]] as Array[EnemyDef])
	turret_fight.start(_data)
	turret_fight.play_card(turret_fight.piles.hand[0])
	var before: int = turret_fight.enemies[0].hp
	turret_fight.end_turn()
	check_eq(before - turret_fight.enemies[0].hp, 4, "the turret fires at the end of the turn")


func test_threat_levels() -> void:
	var calm: Run = Run.new(_data, "field_agent", "AMENAZA")
	var harsh: Run = Run.new(_data, "field_agent", "AMENAZA", [], Run.MAX_THREAT)
	check(harsh.deck.any(func(card: CardInstance) -> bool: return card.def.id == "guilt"), "level 4: starts with Guilt")
	check(harsh.rest_heal_amount() < calm.rest_heal_amount(), "level 3: resting heals less")
	# The same elite, with and without threat.
	var hp: Array[int] = []
	for run: Run in [calm, harsh]:
		run.encounter = _data.encounters_for(1, "elite")[0]
		run._room_rng = run.rng.stream("elite")
		var combat: Combat = run.make_combat()
		combat.start(_data)
		hp.append(combat.enemies[0].max_hp)
		if run == harsh:
			check_eq(combat.enemies[0].status("strength"), 1, "level 5: enemies have Strength")
	check(hp[1] > hp[0], "level 1: elites have more HP (%d > %d)" % [hp[1], hp[0]])
	# The level survives saving, and winning opens the next one.
	var copy: Run = RunSave.from_dict(_data, RunSave.to_dict(harsh), [] as Array[String])
	check_eq(copy.threat, Run.MAX_THREAT, "the threat level is saved")
	var path: String = DIR.path_join("threat.json")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var profile: Profile = Profile.open(path)
	var won: Run = Run.new(_data, "field_agent", "AMENAZA")
	won.phase = Run.Phase.WON
	profile.record(won)
	check_eq(profile.threat_unlocked, 1, "a win opens threat 1")
	profile.record(won)
	check_eq(profile.threat_unlocked, 1, "winning below the top level opens nothing more")
	check_eq(Profile.open(path).threat_unlocked, 1, "is kept")
