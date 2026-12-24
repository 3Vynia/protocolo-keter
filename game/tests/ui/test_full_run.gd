extends UiTestCase
## Whole runs from the title screen, pressing the buttons with the mouse.

const MAX_STEPS: int = 1500

var _main: Main


func _open() -> void:
	Fx.animations = false
	tree.root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://ui/main.tscn")
	_main = scene.instantiate() as Main
	tree.root.add_child(_main)
	await _frames()


func _close() -> void:
	_main.queue_free()
	await _frames()


## Checks that the button fits in the window and presses it.
func _press(button: Control) -> void:
	var window: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
	check(window.encloses(button.get_global_rect()),
		"outside the window on %s: %s" % [_main.screen, button.get_global_rect()])
	await _click(button)


## One step of a person playing fast.
func _step(rng: SeededRng, seen: Dictionary[String, bool]) -> void:
	var screen: Control = _main.screen
	var script: Script = screen.get_script()
	seen[script.get_global_name()] = true
	if screen is TitleScreen:
		await _press((screen as TitleScreen).start_button)
	elif screen is StoryScreen:
		await _press((screen as StoryScreen).next_button)
	elif screen is MapScreen:
		var rooms: Array[ZoneMap.Room] = _main.run.available_rooms()
		await _press((screen as MapScreen).buttons[rooms[rng.range_int(0, rooms.size() - 1)]])
	elif screen is CombatScreen:
		await _fight(screen as CombatScreen)
	elif screen is RewardScreen:
		await _press((screen as RewardScreen).card_views[0])
	elif screen is EventScreen:
		var enabled: Array[Button] = (screen as EventScreen).buttons.filter(
			func(button: Button) -> bool: return not button.disabled)
		await _press(enabled[rng.range_int(0, enabled.size() - 1)])
		# Some choices first ask for a card from the deck.
		# If the choice has already changed the screen, there is nothing else to pick.
		var picker: CardPicker = _picker(screen) if is_instance_valid(screen) else null
		if picker != null:
			await _click(picker.views[0])
	elif screen is ShopScreen:
		await _shop(screen as ShopScreen)
	elif screen is RestScreen:
		await _rest(screen as RestScreen)


func _fight(screen: CombatScreen) -> void:
	var combat: Combat = screen.combat
	if screen.is_overlay_visible():
		await _press(screen.continue_button)
		return
	var card: CardInstance = AutoPlayer.pick(combat)
	if card == null:
		await _press(screen.end_turn_button)
		return
	var target: Enemy = AutoPlayer.target_for(combat)
	for view: CardView in screen.card_views():
		if view.card == card:
			await _drag(view, _center(screen.enemy_views[combat.enemies.find(target)]))
			check(not combat.piles.hand.has(card), "plays %s" % card.def.id)
			return


func _shop(screen: ShopScreen) -> void:
	var run: Run = _main.run
	var size_before: int = run.deck.size()
	if run.supplies >= Run.PURGE_PRICE:
		await _press(screen.purge_button)
		await _click(_picker(screen).views[0])
		check_eq(run.deck.size(), size_before - 1, "purge bought")
	for button: Button in screen.buy_buttons:
		if not button.disabled:
			await _press(button)
			check(button.disabled, "comprado")
			break
	await _press(screen.leave_button)


func _rest(screen: RestScreen) -> void:
	if _main.run.player.hp < _main.run.player.max_hp * 0.7 or screen.upgrade_button.disabled:
		await _press(screen.heal_button)
		return
	await _press(screen.upgrade_button)
	await _click(_picker(screen).views[0])
	check_eq(_main.run.phase, Run.Phase.MAP, "upgrading ends the rest")


func _picker(screen: Control) -> CardPicker:
	for child: Node in screen.get_children():
		if child is CardPicker:
			return child as CardPicker
	return null


func test_complete_runs_with_the_mouse() -> void:
	var seen: Dictionary[String, bool] = {}
	var won: int = 0
	for i: int in 6:
		await _open()
		var rng: SeededRng = SeededRng.new("RATÓN-%d" % i)
		# The seed is picked when pressing Start; it is fixed so the run can be repeated.
		_main.start_run("RATÓN-%d" % i)
		await _frames()
		var steps: int = 0
		while not _main.screen is EndScreen and steps < MAX_STEPS:
			await _step(rng, seen)
			steps += 1
		check(_main.screen is EndScreen, "run %d reaches the end" % i)
		won += int(_main.run != null and _main.run.phase == Run.Phase.WON)
		await _press((_main.screen as EndScreen).again_button)
		check(_main.screen is TitleScreen, "back to the title screen")
		await _close()
	for screen: String in ["StoryScreen", "MapScreen", "CombatScreen", "RewardScreen",
			"EventScreen", "ShopScreen", "RestScreen"]:
		check(seen.has(screen), "visited %s" % screen)
	print("       runs with the mouse: 6, wins: %d" % won)


func test_title_menu() -> void:
	await _open()
	for code: String in ["en", "es"]:
		TranslationServer.set_locale(code)
		_main.show_title()
		await _frames()
		await _press((_main.screen as TitleScreen).start_button)
		check(_main.screen is CharacterScreen, "character select in %s" % code)
		await _press((_main.screen as CharacterScreen).start_buttons["field_agent"])
		check(_main.screen is StoryScreen, "starts in %s" % code)
	# Daily descent: the button turns it on and the run uses today's seed.
	_main.show_title()
	await _frames()
	await _press((_main.screen as TitleScreen).start_button)
	var select: CharacterScreen = _main.screen as CharacterScreen
	await _press(select.daily_button)
	check(select.daily, "the daily descent is on")
	await _press(select.start_buttons["field_agent"])
	check_eq(_main.run.rng.seed_text, Main.daily_seed(), "the run uses the day's seed")
	await _close()


func test_animated_combat_finishes() -> void:
	await _open()
	_main.start_run("ANIMADO")
	_main.run.enter_room(_main.run.available_rooms()[0])
	_main._show_phase()
	Fx.animations = true
	Engine.time_scale = 12.0
	var screen: CombatScreen = _main.screen as CombatScreen
	var steps: int = 0
	while not screen.is_overlay_visible() and steps < 4000:
		if not screen.is_busy() and not screen.combat.is_over():
			var card: CardInstance = AutoPlayer.pick(screen.combat)
			if card == null:
				screen._on_end_turn_pressed()
			else:
				screen._play(card, AutoPlayer.target_for(screen.combat))
		await tree.process_frame
		steps += 1
	check(screen.is_overlay_visible(), "finishes with animations on")
	Engine.time_scale = 1.0
	Fx.animations = false
	await _close()


## The map and the menu fit whole in wide, tall and nearly square windows.
func test_screens_fit_any_window() -> void:
	await _open()
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(900, 1000), Vector2i(1707, 720), Vector2i(1280, 1800)]:
		tree.root.size = window
		await _frames()
		var view: Rect2 = Rect2(Vector2.ZERO, tree.root.get_visible_rect().size)
		_main.show_title()
		await _frames()
		var title: TitleScreen = _main.screen as TitleScreen
		check(view.encloses(title.start_button.get_global_rect()), "title screen at %s" % window)
		_main.start_run("VENTANA")
		_main.run.phase = Run.Phase.MAP
		_main._show_phase()
		await _frames()
		var map: MapScreen = _main.screen as MapScreen
		for button: Button in map.buttons.values():
			check(view.encloses(button.get_global_rect()), "room inside at %s: %s" % [window, button.get_global_rect()])
	tree.root.size = Vector2i(1280, 720)
	await _close()


func test_card_library() -> void:
	await _open()
	_main._show_archive()
	await _frames()
	await _press((_main.screen as ArchiveScreen).find_child("Cards", true, false) as Button)
	var library: CardLibraryScreen = _main.screen as CardLibraryScreen
	check(library != null, "the archive opens the card library")
	check_eq(library.views.size(), _main._data.cards.size(), "all cards are shown")
	await _press(library.filters["curse"])
	check(not library.views.is_empty(), "there are curses")
	check(library.views.all(func(view: CardView) -> bool: return view.def.type == "curse"), "the filter shows only curses")
	await _press(library.upgraded_button)
	await _press(library.filters["field_agent"])
	check(library.views.any(func(view: CardView) -> bool: return view.def.is_upgraded), "upgraded versions are shown")
	await _close()


func test_relic_library() -> void:
	await _open()
	_main._show_archive()
	await _frames()
	await _press((_main.screen as ArchiveScreen).find_child("Relics", true, false) as Button)
	var relics: RelicLibraryScreen = _main.screen as RelicLibraryScreen
	check(relics != null, "the archive opens the relic library")
	check_eq(relics.shown.size(), _main._data.relics.size(), "all relics are shown")
	await _press(relics.filters["rare"])
	check(not relics.shown.is_empty(), "there are rare relics")
	check(relics.shown.all(func(id: String) -> bool: return _main._data.relics[id].rarity == "rare"), "the filter shows only rare relics")
	await _press(relics.find_child("Cards", true, false) as Button)
	check(_main.screen is CardLibraryScreen, "the relic library opens the card library")
	await _close()
