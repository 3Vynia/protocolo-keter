extends TestCase


func _placeholders(text: String) -> Array[String]:
	var found: Array[String] = []
	for result: RegExMatch in RegEx.create_from_string("\\{\\w+\\}").search_all(text):
		found.append(result.get_string())
	found.sort()
	return found


func test_english_and_spanish_are_available() -> void:
	check(Localization.available().has("en"), "English")
	check(Localization.available().has("es"), "Spanish")


func test_language_metadata() -> void:
	check_eq(Localization.native_name("es"), "Español", "native name")
	check(not Localization.is_rtl("es"), "Spanish is left to right")


## The game font needs a fallback for every script of every language.
func test_every_character_has_a_font() -> void:
	var errors: Array[String] = []
	Localization.setup(errors, "en")
	var font: Font = ThemeDB.fallback_font
	for code: String in Localization.available():
		var missing: Array[String] = []
		for text: String in Localization.read_texts(code, errors).values():
			for i: int in text.length():
				var c: int = text.unicode_at(i)
				if c < 0x20 or c in [0x200E, 0x200F]:
					continue
				var found: bool = font.has_char(c)
				for fallback: Font in font.fallbacks:
					found = found or fallback.has_char(c)
				var glyph: String = String.chr(c)
				if not found and not missing.has(glyph):
					missing.append(glyph)
		check(missing.is_empty(), "%s: no font for %s" % [code, "".join(missing.slice(0, 20))])


func test_language_choice() -> void:
	check_eq(Localization.choose("es_MX"), "es", "regional variant")
	check_eq(Localization.choose("en-GB"), "en", "with a hyphen")
	check_eq(Localization.choose("fr_FR"), "en", "language not available")


func test_texts_load_and_fill_values() -> void:
	var errors: Array[String] = []
	Localization.setup(errors, "es")
	check_eq(errors.size(), 0, "no errors")
	check_eq(Localization.text("card.baton_strike.text", {"damage": 6}),
		"Inflige 6 de daño.", "Spanish")
	Localization.setup(errors, "en")
	check_eq(Localization.text("card.baton_strike.text", {"damage": 6}),
		"Deal 6 damage.", "English")


## Also holds for any language added later.
func test_all_languages_have_the_same_keys_and_values() -> void:
	var errors: Array[String] = []
	var reference: Dictionary[String, String] = Localization.read_texts("en", errors)
	for code: String in Localization.available():
		var texts: Dictionary[String, String] = Localization.read_texts(code, errors)
		for key: String in reference:
			var text: String = texts.get(key, "")
			check(not text.is_empty(), "%s: missing '%s'" % [code, key])
			check_eq(_placeholders(text), _placeholders(reference[key]),
				"%s: numbers of '%s'" % [code, key])
		for key: String in texts:
			check(reference.has(key), "%s: extra '%s'" % [code, key])
	check_eq(errors.size(), 0, "no errors")


func test_all_content_has_texts() -> void:
	var errors: Array[String] = []
	var texts: Dictionary[String, String] = Localization.read_texts("en", errors)
	var data: GameData = GameData.load_all(errors)
	var keys: Array[String] = []
	for card: CardDef in data.cards.values():
		keys.append(card.name_key())
		for madness: int in range(Player.SANITY_THRESHOLDS.size() + 1):
			var key: String = card.text_key_at(madness)
			keys.append(key)
			var body: String = texts.get(key, "")
			body = body.format(card.text_values_at(madness))
			check(not body.contains("{"), "unfilled number in %s" % key)
	for relic: RelicDef in data.relics.values():
		keys.append(relic.name_key())
		keys.append(relic.text_key())
		var relic_text: String = texts.get(relic.text_key(), "")
		check(not relic_text.format(relic.text_values()).contains("{"), "number of %s" % relic.id)
	for event: EventDef in data.events.values():
		keys.append(event.title_key())
		keys.append(event.text_key())
		for choice: EventDef.Choice in event.choices:
			keys.append(event.choice_key(choice))
			var label: String = texts.get(event.choice_key(choice), "")
			check(not label.format(choice.text_values()).contains("{"),
				"number of %s" % event.choice_key(choice))
			for outcome: EventDef.Outcome in choice.outcomes:
				keys.append(event.outcome_key(choice, outcome))
	for breach: BreachDef in data.breaches.values():
		keys.append(breach.name_key())
	for type: String in CardDef.TYPES:
		keys.append("card_type." + type)
	for status: String in EffectSpec.STATUSES:
		keys.append("status." + status)
		keys.append("status.%s.desc" % status)
	for enemy: EnemyDef in data.enemies.values():
		keys.append(enemy.name_key())
		keys.append("enemy.%s.lore" % enemy.id)
	for character: CharacterDef in data.characters.values():
		keys.append(character.name_key())
	for trait_id: String in EnemyDef.TRAITS:
		keys.append("trait." + trait_id)
	for kind: String in CombatantView.INTENT_KINDS:
		for prefix: String in ["intent.", "intent.mad."]:
			keys.append(prefix + kind)
	for keyword: String in CardDef.KEYWORDS:
		keys.append("keyword.%s" % keyword)
		keys.append("keyword.%s.desc" % keyword)
	for encounter: EncounterDef in data.encounters.values():
		if encounter.kind == "boss":
			keys.append("story.boss_%s.1" % encounter.id)
			keys.append("zone.%d.name" % encounter.zone)
			keys.append("story.zone_%d.1" % encounter.zone)
	for key: String in keys:
		check(texts.has(key), "missing '%s'" % key)
