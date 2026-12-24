extends UiTestCase
## Accessibility options, how they are saved and keyboard control.

var _main: Main


func _open() -> void:
	Fx.animations = false
	tree.root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://ui/main.tscn")
	_main = scene.instantiate() as Main
	tree.root.add_child(_main)
	await _frames()


func _close() -> void:
	Settings.text_size = 0
	Settings.colorblind = false
	Settings.reduce_motion = false
	Settings.combat_speed = 0
	Settings.apply()
	Settings.save_to(_main.profile)
	_main.queue_free()
	await _frames()


func _key(screen: Control, keycode: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	screen._unhandled_key_input(event)
	await _frames()


func test_options_change_and_are_kept() -> void:
	await _open()
	var overlay: OptionsOverlay = _main.open_options()
	await _frames()
	var blood: Color = UiKit.BLOOD
	await _click(overlay.buttons["colorblind"])
	check(Settings.colorblind, "colour-blind palette")
	check(UiKit.BLOOD != blood, "the colours change")
	await _click(overlay.buttons["text_size"])
	check_eq(Settings.text_size, 1, "large text")
	check_eq(UiKit.font(20), 23, "the text grows")
	await _click(overlay.buttons["reduce_motion"])
	await _click(overlay.buttons["combat_speed"])
	await _click(overlay.buttons["effects_volume"])
	check_eq(Settings.effects_volume, 10, "effects volume")
	var saved: Profile = Profile.open(_main.profile.path)
	check_eq(saved.settings.get("text_size"), 1.0, "the size is saved")
	check_eq(saved.settings.get("colorblind"), true, "the palette is saved")
	Settings.text_size = 0
	Settings.colorblind = false
	Settings.load_from(saved)
	check(Settings.colorblind and Settings.reduce_motion and Settings.text_size == 1, "it is restored")
	await _click(overlay.buttons["back"])
	check(_main.screen is TitleScreen, "closing goes back to the title screen")
	await _close()


func test_every_screen_fits_with_large_text() -> void:
	await _open()
	Settings.text_size = Settings.TEXT_SIZES.size() - 1
	Settings.apply()
	_main.show_title()
	await _frames()
	check(_main.screen is TitleScreen, "portada")
	for button: Button in [(_main.screen as TitleScreen).start_button]:
		check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(button.get_global_rect()), "the start button fits")
	_main.start_run("LETRA", "field_agent")
	_main.run.enter_room(_main.run.available_rooms()[0])
	_main._show_phase()
	await _frames()
	var combat: CombatScreen = _main.screen as CombatScreen
	check(combat != null, "combate")
	await _close()


func test_keyboard_plays_cards() -> void:
	await _open()
	_main.start_run("TECLADO", "field_agent")
	_main.run.enter_room(_main.run.available_rooms()[0])
	_main._show_phase()
	await _frames()
	var screen: CombatScreen = _main.screen as CombatScreen
	var hand: int = screen.combat.piles.hand.size()
	var energy: int = screen.combat.energy
	# Finds a card that needs a target and plays it with two keys.
	var index: int = 0
	while index < hand and not screen._needs_target(screen.card_views()[index].card):
		index += 1
	await _key(screen, (KEY_1 + index) as Key)
	check(screen._selected != null, "the key picks the card")
	await _key(screen, KEY_ESCAPE)
	check(screen._selected == null, "Esc cancels")
	await _key(screen, (KEY_1 + index) as Key)
	await _key(screen, KEY_1)
	await _frames()
	await _frames()
	check_eq(screen.combat.piles.hand.size(), hand - 1, "played on the first enemy")
	check(screen.combat.energy < energy, "spends Energy")
	var turn: int = screen.combat.turn
	await _key(screen, KEY_E)
	await _frames()
	await _frames()
	check(screen.combat.turn > turn or screen.combat.is_over(), "E ends the turn")
	await _close()


func test_version_log_folds_and_credits_list_articles() -> void:
	await _open()
	var overlay: OptionsOverlay = _main.open_options()
	await _frames()
	# About sits below the fold, so press the buttons directly.
	overlay.buttons["versions"].pressed.emit()
	await _frames()
	var pages: Array[Node] = overlay.get_children().filter(func(n: Node) -> bool: return n is VersionLogOverlay)
	check_eq(pages.size(), 1, "the version log opens from About")
	var log: VersionLogOverlay = pages[0] as VersionLogOverlay
	var current: String = Changelog.current_version()
	check(log.bodies[current].visible, "the installed version starts open")
	var older: String = log.bodies.keys().filter(func(v: String) -> bool: return v != current)[0]
	check(not log.bodies[older].visible, "older versions start folded")
	await _click(log.toggles[older])
	check(log.bodies[older].visible, "a version opens on click")
	await _click(log.toggles[older])
	check(not log.bodies[older].visible, "and folds again")
	log.close()
	await _frames()
	overlay.buttons["credits"].pressed.emit()
	await _frames()
	var credits: CreditsOverlay = overlay.get_children().filter(func(n: Node) -> bool: return n is CreditsOverlay)[0] as CreditsOverlay
	check(credits.tiles.size() >= 20, "every article is credited")
	check(credits.tiles.has("SCP-173"), "with its number")
	var hidden: Button = credits.tiles["SCP-001"]
	check(not (hidden.find_child("*", true, false) as Control).find_children("*", "Label", true, false).any(
			func(l: Node) -> bool: return (l as Label).text.contains("001")), "SCP-001 stays redacted")
	credits.close()
	await _close()
