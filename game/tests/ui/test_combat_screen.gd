extends UiTestCase
## Plays on the real screen with mouse events, as a person would.

var _screen: CombatScreen


func _open(seed_text: String, encounter_id: String, hp: int = 75) -> void:
	var errors: Array[String] = []
	Localization.setup(errors, "es")
	Fx.animations = false
	var data: GameData = GameData.load_all(errors)
	var agent: CharacterDef = data.characters["field_agent"]
	var deck_ids: Array[String] = agent.starter_deck.duplicate()
	deck_ids.append_array(data.cards.keys())
	var combat: Combat = Combat.new(SeededRng.new(seed_text), Player.new(hp),
		data.make_deck(deck_ids), data.make_enemies(data.encounters[encounter_id]), agent.energy)
	tree.root.size = Vector2i(1280, 720)
	_screen = CombatScreen.new()
	tree.root.add_child(_screen)
	_screen.setup(combat, data, agent, "")
	await _frames()


func _close() -> void:
	_screen.queue_free()
	await _frames()


func _view_of(card: CardInstance) -> CardView:
	for view: CardView in _screen.card_views():
		if view.card == card:
			return view
	return null


func _enemy_view(enemy: Enemy) -> CombatantView:
	return _screen.enemy_views[_screen.combat.enemies.find(enemy)]


func _find_in_hand(needs_target: bool) -> CardInstance:
	for card: CardInstance in _screen.combat.piles.hand:
		if card.def.needs_target(0) == needs_target and card.cost() <= _screen.combat.energy:
			return card
	return null


func test_full_combat_by_dragging() -> void:
	for encounter: String in ["guard_and_subject", "lone_amalgam"]:
		await _open("ARRASTRE", encounter)
		var combat: Combat = _screen.combat
		var dragged: int = 0
		while not combat.is_over() and combat.turn < 50:
			var card: CardInstance = AutoPlayer.pick(combat)
			if card == null:
				var turn: int = combat.turn
				await _click(_screen.end_turn_button)
				check(combat.is_over() or combat.turn == turn + 1, "the button ends the turn")
				continue
			await _drag(_view_of(card), _center(_enemy_view(AutoPlayer.target_for(combat))))
			if combat.piles.hand.has(card):
				check(false, "dragging did not play %s" % card.def.id)
				break
			dragged += 1
		check(dragged > 5, "cards dragged: %d" % dragged)
		check_eq(combat.phase, Combat.Phase.WON, "victory in %s" % encounter)
		check(_screen.is_overlay_visible(), "shows the result")
		var results: Array[bool] = []
		_screen.finished.connect(func(won: bool) -> void: results.append(won))
		await _click(_screen.continue_button)
		check_eq(results, [true] as Array[bool], "the final button reports back")
		await _close()


func test_defeat_is_shown() -> void:
	await _open("DERROTA", "lone_guard", 1)
	for i: int in 20:
		if not _screen.combat.is_over():
			await _click(_screen.end_turn_button)
	check_eq(_screen.combat.phase, Combat.Phase.LOST, "derrota")
	check(_screen.is_overlay_visible(), "shows the result")
	await _close()


func test_click_card_then_target() -> void:
	# The deck holds every card, so look for a seed whose hand has a targeted one.
	var card: CardInstance = null
	for attempt: int in 20:
		await _open("CLIC-%d" % attempt, "guard_and_subject")
		card = _find_in_hand(true)
		if card != null:
			break
		await _close()
	check(card != null, "some seed deals a card that needs a target")
	await _click(_view_of(card))
	check(_screen.combat.piles.hand.has(card), "selecting does not play it")
	await _click(_enemy_view(_screen.combat.enemies[1]))
	check(not _screen.combat.piles.hand.has(card), "clicking the target plays it")
	await _close()


func test_invalid_drops_return_the_card() -> void:
	await _open("SOLTAR", "guard_and_subject")
	var card: CardInstance = _find_in_hand(true)
	await _drag(_view_of(card), Vector2(640, 20))
	check(_screen.combat.piles.hand.has(card), "with two enemies you have to aim")
	await _drag(_view_of(card), _center(_screen.card_views()[4]))
	check(_screen.combat.piles.hand.has(card), "dropping it on the hand returns it")
	_screen.combat.energy = 0
	await _drag(_view_of(card), _center(_screen.enemy_views[0]))
	check(_screen.combat.piles.hand.has(card), "cannot be played without Energy")
	await _close()


func test_layout_fills_the_window() -> void:
	for encounter: String in ["guard_and_subject", "deranged_pair"]:
		await _open("DISTRIBUCIÓN", encounter)
		while _screen.combat.piles.hand.size() < CardPiles.MAX_HAND:
			if _screen.combat.piles.draw() == null:
				break
		_screen._refresh()
		await _frames()
		check_eq(_screen.card_views().size(), CardPiles.MAX_HAND, "full hand")
		var window: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
		check_eq(_screen.get_global_rect(), window, "fills the window")
		var controls: Array[Control] = [_screen.end_turn_button]
		controls.append_array(_screen.card_views())
		controls.append_array(_screen.enemy_views)
		for control: Control in controls:
			check(window.encloses(control.get_global_rect()),
				"%s outside the window: %s" % [control, control.get_global_rect()])
		check(_screen.end_turn_button.get_global_rect().end.x > 1200, "button on the right")
		check(_screen.card_views()[0].get_global_rect().end.y > 680, "hand at the bottom")
		await _close()


func test_breach_reinforcements_and_ally_fit_on_screen() -> void:
	await _open("REFUERZOS", "lone_amalgam", 9999)
	var combat: Combat = _screen.combat
	combat.player.sanity = 30
	for i: int in Combat.BREACH_MAX * 3:
		await _click(_screen.end_turn_button)
	check_eq(combat.living_enemies().size(), Combat.MAX_ENEMIES, "full room")
	var net: CardInstance = CardInstance.new(_card_def("containment_net"))
	for i: int in 2:
		combat.energy = 3
		combat.piles.hand[0] = net
		_screen._refresh()
		await _frames()
		await _drag(_view_of(net), _center(_enemy_view(combat.enemies[0])))
		combat.piles.discard_pile.erase(net)
	check_eq(combat.allies.size(), 1, "contained by dragging the net")
	check(not _enemy_view(combat.enemies[0]).visible, "leaves its place")
	var window: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
	for view: CombatantView in _screen.enemy_views:
		if view.visible:
			check(window.encloses(view.get_global_rect()), "enemy outside the window")
	check(_screen.end_turn_button.get_global_rect().end.y <= 720, "the button stays visible")
	await _close()


func _card_def(id: String) -> CardDef:
	var errors: Array[String] = []
	return GameData.load_all(errors).cards[id]
