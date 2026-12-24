extends TestCase
## Every piece of content has its illustration.


func test_all_content_has_art() -> void:
	var errors: Array[String] = []
	var data: GameData = GameData.load_all(errors)
	for card: CardDef in data.cards.values():
		check(UiKit.texture("cards", card.id) != null, "card %s" % card.id)
	for enemy: EnemyDef in data.enemies.values():
		check(UiKit.texture("enemies", enemy.id) != null, "enemy %s" % enemy.id)
	for character: CharacterDef in data.characters.values():
		check(UiKit.texture("characters", character.id) != null, "character %s" % character.id)
	for event: EventDef in data.events.values():
		check(UiKit.texture("events", event.id) != null, "event %s" % event.id)
	for relic: RelicDef in data.relics.values():
		check(UiKit.texture("icons", relic.id) != null, "relic %s" % relic.id)
	for status: String in EffectSpec.STATUSES:
		check(UiKit.texture("icons", status) != null, "status %s" % status)
	for kind: String in CombatantView.INTENT_KINDS:
		check(UiKit.texture("icons", kind) != null, "intent %s" % kind)
	for zone: int in [1, 2, 3]:
		check(UiKit.texture("scenes", "zone_%d" % zone) != null, "zone %d" % zone)
