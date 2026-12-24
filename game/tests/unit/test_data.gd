extends TestCase


func _valid_card() -> Dictionary:
	return {"id": "x", "type": "attack", "rarity": "common", "cost": 1,
		"effects": [{"type": "damage", "amount": 6}]}


func test_game_data_loads_without_errors() -> void:
	var errors: Array[String] = []
	var data: GameData = GameData.load_all(errors)
	check_eq(errors, [] as Array[String], "errores")
	check_eq(data.cards["baton_strike"].cost, 1, "coste")
	check_eq(data.cards["baton_strike"].effects[0]["amount"], 6, "integer damage")
	check_eq(data.make_deck(data.characters["field_agent"].starter_deck).size(), 10, "starting deck")


func test_missing_file_is_reported() -> void:
	var errors: Array[String] = []
	check_eq(JsonData.read("res://data/does_not_exist.json", errors), null, "no content")
	check_eq(errors.size(), 1, "one error")


func test_broken_json_is_reported() -> void:
	var path: String = "user://test_broken.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[{ \"id\": ")
	file.close()
	var errors: Array[String] = []
	check_eq(JsonData.read(path, errors), null, "no content")
	check_eq(errors.size(), 1, "one error")
	DirAccess.remove_absolute(path)


func test_valid_card() -> void:
	var errors: Array[String] = []
	check(CardDef.from_dict(_valid_card(), errors) != null, "is created")
	check_eq(errors.size(), 0, "no errors")


func test_invalid_fields_are_reported() -> void:
	var bad_values: Dictionary = {"id": "", "type": "magic", "rarity": "unique",
		"cost": -1, "effects": "ninguno", "keywords": ["vuela"]}
	for field: String in bad_values:
		var data: Dictionary = _valid_card()
		data[field] = bad_values[field]
		var errors: Array[String] = []
		check(CardDef.from_dict(data, errors) == null, "rejects %s" % field)
		check_eq(errors.size(), 1, "one error in %s" % field)
	for cost: Variant in [null, "1", 1.5]:
		var data: Dictionary = _valid_card()
		data["cost"] = cost
		var errors: Array[String] = []
		check(CardDef.from_dict(data, errors) == null, "rejects cost %s" % cost)


func test_invalid_effects_are_reported() -> void:
	var bad_effects: Array[Dictionary] = [
		{},
		{"type": "explode", "amount": 1},
		{"type": "damage"},
		{"type": "damage", "amount": 0},
		{"type": "damage", "amount": 1.5},
		{"type": "damage", "amount": 1, "times": 0},
		{"type": "block", "amount": 1, "times": 2},
		{"type": "damage", "amount": 1, "target": "everyone"},
		{"type": "apply_status", "amount": 1},
		{"type": "apply_status", "amount": 1, "status": "fear"},
		{"type": "damage", "amount": 1, "status": "poison"},
		{"type": "draw", "amount": 1, "target": "opponent"},
	]
	for effect: Dictionary in bad_effects:
		var errors: Array[String] = []
		EffectSpec.parse_list([effect], "x", true, errors)
		check_eq(errors.size(), 1, "rejects %s" % effect)
	var enemy_errors: Array[String] = []
	EffectSpec.parse_list([{"type": "draw", "amount": 1}], "x", false, enemy_errors)
	check_eq(enemy_errors.size(), 1, "an enemy does not draw cards")


func test_invalid_enemies_are_reported() -> void:
	var valid: Dictionary = {"id": "x", "hp": [5, 6],
		"moves": {"a": [{"type": "damage", "amount": 1}]},
		"pattern": {"type": "sequence", "moves": ["a"]}}
	var ok_errors: Array[String] = []
	check(EnemyDef.from_dict(valid, ok_errors) != null, "valid enemy")
	var bad_values: Array[Array] = [
		["id", ""], ["hp", [6, 5]], ["hp", 5], ["pattern", {"type": "sequence", "moves": ["b"]}],
		["pattern", {"type": "sequence", "moves": []}], ["pattern", {"type": "otro"}],
		["pattern", {"type": "random", "weights": {"a": 0}}],
		["pattern", {"type": "random", "weights": {"a": 1}, "max_repeat": 1}],
	]
	for bad: Array in bad_values:
		var data: Dictionary = valid.duplicate(true)
		data[bad[0]] = bad[1]
		var errors: Array[String] = []
		check(EnemyDef.from_dict(data, errors) == null, "rejects %s" % [bad])
		check(not errors.is_empty(), "explains %s" % [bad])
